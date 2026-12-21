{
  self,
  lib,
  ...
}: let
  subdomain = "auth";
  hostPort = 20060;

  appImage = "ghcr.io/pocket-id/pocket-id";
  appVersion = "v3.3.0";
  appDigest = "sha256:61e663242502fd0db1207219b3837ac08e6cfa3b82c5391b22852a5fd758aa75";

  postgresImage = "docker.io/library/postgres";
  postgresVersion = "19.0-alpine";
  postgresDigest = "sha256:6b82e2d3451fb17269ec8993e3aaad8e02f8d729c8c207a0a3cb83a3e938b6b8";

  inherit (self.lib.podman) svc user volume;
in {
  flake.modules = self.factory.container-app {
    name = "pocket-id";

    nixos = {config, ...}: let
      url = config.internal.homelab.ingress.services.pocket-id.url;
    in {
      imports = [
        self.modules.nixos.monitoring-options
        self.modules.nixos.ingress
        self.modules.nixos.oidc-options
        self.modules.nixos.quadlet
        self.modules.nixos.restic
        self.modules.nixos.secrets
      ];

      internal.homelab = {
        backups.pocket-id = {
          databases.postgres = [
            {
              container = "pocket-id-db";
              database = "pocketid";
              user = "pocketid";
            }
          ];

          files.paths = map volume ["pocket-id-data"];

          restore.services = {
            afterRestore = map svc ["pocket-id-web"];
            afterSync = map svc ["pocket-id-pod" "pocket-id-db"];
            stop = map svc ["pocket-id-web" "pocket-id-db" "pocket-id-pod"];
          };
        };

        ingress.services.pocket-id = {
          inherit hostPort subdomain;
        };

        monitoring.probes.pocket-id.group = "infrastructure";

        oidc = {
          discoveryUrl = "${url}/.well-known/openid-configuration";
          endSessionUrl = "${url}/api/oidc/end-session";
          issuerUrl = url;
          name = "Pocket ID";
          providerId = "pocket-id";
        };
      };

      sops = {
        secrets = {
          "serve/pocket_id/encryption_key" = {};
          "serve/pocket_id/maxmind_license_key" = {};
          "serve/pocket_id/postgres_password" = {};
        };

        templates."pocket-id-env" = {
          mode = "0400";
          content = ''
            MAXMIND_LICENSE_KEY=${config.sops.placeholder."serve/pocket_id/maxmind_license_key"}
            ENCRYPTION_KEY=${config.sops.placeholder."serve/pocket_id/encryption_key"}
            POSTGRES_DB=pocketid
            POSTGRES_USER=pocketid
            POSTGRES_PASSWORD=${config.sops.placeholder."serve/pocket_id/postgres_password"}
            DB_CONNECTION_STRING=postgres://pocketid:${config.sops.placeholder."serve/pocket_id/postgres_password"}@localhost:5432/pocketid
            SMTP_ENABLED=true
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

      url = osConfig.internal.homelab.ingress.services.pocket-id.url;
      envFile = osConfig.sops.templates."pocket-id-env".path;
    in {
      containers = {
        pocket-id-db = config.lib.quadlet.mkQuadletPostgresPod "pocket-id" {
          containerConfig = {
            environmentFiles = [envFile];

            environments = {
              POSTGRES_DB = "pocketid";
              POSTGRES_USER = "pocketid";
            };

            image = "${postgresImage}:${postgresVersion}@${postgresDigest}";
          };
        };

        pocket-id-web = {
          containerConfig = {
            dropCapabilities = ["ALL"];
            environmentFiles = [envFile];

            environments = {
              ALLOW_INSECURE_CALLBACK_URLS = "false";
              APP_URL = url;
              TRUST_PROXY = lib.mkDefault "127.0.0.1";
            };

            image = "${appImage}:${appVersion}@${appDigest}";
            noNewPrivileges = true;
            pod = pods.pocket-id.ref;
            pull = "newer";

            volumes = [
              "pocket-id-data:/app/data"
              "pocket-id-cache:/app/cache"
            ];
          };

          serviceConfig.Restart = "always";

          unitConfig = {
            After = map svc ["pocket-id-db"];
            Description = "Pocket ID OIDC Provider";
            Wants = map svc ["pocket-id-db"];
          };
        };
      };

      pods.pocket-id = config.lib.quadlet.publishedPod {
        inherit hostPort;
        containerPort = 1411;
      };

      volumes = {
        pocket-id-cache = {};
        pocket-id-data = {};
        pocket-id-db = {};
      };
    };
  };
}
