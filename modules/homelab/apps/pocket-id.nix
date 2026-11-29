{
  self,
  lib,
  ...
}: let
  subdomain = "auth";
  hostPort = 20060;

  appImage = "ghcr.io/pocket-id/pocket-id";
  appVersion = "v2.19.3";
  appDigest = "sha256:189e03bb73bb86d7108fe81cbe2237c408cff2176b14cd7a39cc12a2ee8b2762";

  postgresImage = "docker.io/library/postgres";
  postgresVersion = "19.0-alpine";
  postgresDigest = "sha256:cac45fb483caee3668946088a1c0532db89d5285c28dbfeac889b4068296e06f";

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
        pocket-id-db = self.lib.quadlet.mkQuadletPostgresPod config "pocket-id" {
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
            addCapabilities = ["CHOWN" "SETGID" "SETUID"];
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
            volumes = ["pocket-id-data:/app/data"];
          };

          serviceConfig.Restart = "always";

          unitConfig = {
            After = map svc ["pocket-id-db"];
            Description = "Pocket ID OIDC Provider";
            Wants = map svc ["pocket-id-db"];
          };
        };
      };

      pods.pocket-id = self.lib.quadlet.publishedPod {
        inherit hostPort;
        inherit (osConfig.internal.homelab.containers) bindAddresses;
        containerPort = 1411;
      };

      volumes = {
        pocket-id-data = {};
        pocket-id-db = {};
      };
    };
  };
}
