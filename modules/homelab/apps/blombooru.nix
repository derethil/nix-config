{
  self,
  lib,
  ...
}: let
  inherit (lib) mkMerge;

  subdomain = "stash";
  hostPort = 20020;
  containerPort = 8000;

  appImage = "ghcr.io/mrblomblo/blombooru";
  appVersion = "2.1.0";
  appDigest = "sha256:21593df1f45859aefbeb7d02eda23e96f3577c3c74e74d20fb47aa2f51cf0e65";

  postgresImage = "docker.io/library/postgres";
  postgresVersion = "19.0-alpine";
  postgresDigest = "sha256:6b82e2d3451fb17269ec8993e3aaad8e02f8d729c8c207a0a3cb83a3e938b6b8";

  redisImage = "docker.io/library/redis";
  redisVersion = "8.12.2-alpine";
  redisDigest = "sha256:7c001f908c1ff6b7cb87fabf75dce17abea4de0f4a4a1e26d94a43a7c2a4ddb2";

  inherit (self.lib.podman) svc user volume;
in {
  flake.modules = self.factory.container-app {
    name = "blombooru";

    nixos = {config, ...}: {
      imports = [
        self.modules.nixos.monitoring-options
        self.modules.nixos.ingress
        self.modules.nixos.quadlet
        self.modules.nixos.restic
        self.modules.nixos.secrets
      ];

      internal.homelab = {
        backups.blombooru = {
          databases.postgres = [
            {
              container = "blombooru-db";
              database = "blombooru";
              user = "blombooru";
            }
          ];

          files = {
            exclude = ["${volume "blombooru-data"}/huggingface"];
            paths = map volume ["blombooru-data" "blombooru-media"];
          };

          restore = {
            # REDIS_PASSWORD is expanded by the shell inside the container, which
            # inherits it from the container's env-file -- not by this script.
            hooks.afterRestore = ''
              echo "==> Flushing Redis cache..."
              ${config.lib.restic.podmanExec} blombooru-redis sh -c 'redis-cli -a "$REDIS_PASSWORD" FLUSHALL'
            '';

            services = {
              afterRestore = map svc ["blombooru-redis" "blombooru-web"];
              afterSync = map svc ["blombooru-pod" "blombooru-db"];
              stop = map svc ["blombooru-web" "blombooru-redis" "blombooru-db" "blombooru-pod"];
            };
          };
        };

        ingress.services.blombooru = {
          inherit hostPort subdomain;
        };

        monitoring.probes.blombooru = {};
      };

      sops = {
        secrets = {
          "serve/blombooru/postgres_password" = {};
          "serve/blombooru/redis_password" = {};
        };

        templates."blombooru-env" = {
          mode = "0400";
          content = ''
            POSTGRES_DB=blombooru
            POSTGRES_USER=blombooru
            POSTGRES_PASSWORD=${config.sops.placeholder."serve/blombooru/postgres_password"}
            REDIS_PASSWORD=${config.sops.placeholder."serve/blombooru/redis_password"}
          '';
          owner = user;
        };
      };
    };

    quadlet = {
      config,
      osConfig,
      ...
    }: let
      inherit (config.virtualisation.quadlet) pods;

      envFile = osConfig.sops.templates."blombooru-env".path;
    in {
      containers = {
        blombooru-db = config.lib.quadlet.mkQuadletPostgresPod "blombooru" {
          containerConfig = {
            environmentFiles = [envFile];
            image = "${postgresImage}:${postgresVersion}@${postgresDigest}";
          };
        };

        blombooru-redis = {
          containerConfig = mkMerge [
            (self.lib.quadlet.mkHealthCheck ''redis-cli -a "$REDIS_PASSWORD" ping | grep -q PONG'' {})

            {
              dropCapabilities = ["ALL"];
              environmentFiles = [envFile];
              exec = ["sh" "-c" ''exec redis-server --save 60 1 --loglevel warning --requirepass "$REDIS_PASSWORD"''];
              image = "${redisImage}:${redisVersion}@${redisDigest}";
              noNewPrivileges = true;
              pod = pods.blombooru.ref;
              pull = "newer";
              user = "redis";
              volumes = ["blombooru-redis:/data"];
            }
          ];

          serviceConfig.Restart = "always";
          unitConfig.Description = "Blombooru Redis Cache";
        };

        blombooru-web = {
          containerConfig = {
            addCapabilities = [
              "CHOWN"
              "SETGID"
              "SETUID"
            ];

            dropCapabilities = ["ALL"];
            environmentFiles = [envFile];

            environments = {
              APP_NAME = "Blombooru";
              APP_PORT = toString containerPort;
              # cache WD tagger models in the persisted data volume so they
              # survive container recreation instead of re-downloading
              HF_HOME = "/app/data/huggingface";
              POSTGRES_HOST = "localhost";
              POSTGRES_PORT = "5432";
              REDIS_DB = "0";
              REDIS_ENABLED = "true";
              REDIS_HOST = "localhost";
              REDIS_PORT = "6379";
              UVICORN_PORT = toString containerPort;
            };

            image = "${appImage}:${appVersion}@${appDigest}";
            noNewPrivileges = true;
            pod = pods.blombooru.ref;
            pull = "newer";

            volumes = [
              "blombooru-data:/app/data"
              "blombooru-media:/app/media"
            ];
          };

          serviceConfig.Restart = "always";

          unitConfig = {
            After = map svc ["blombooru-db" "blombooru-redis"];
            Description = "Blombooru Media Tagging";
            Wants = map svc ["blombooru-db" "blombooru-redis"];
          };
        };
      };

      pods.blombooru = config.lib.quadlet.publishedPod {
        inherit containerPort hostPort;
      };

      volumes = {
        blombooru-data = {};
        blombooru-db = {};
        blombooru-media = {};
        blombooru-redis = {};
      };
    };
  };
}
