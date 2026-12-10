{
  self,
  lib,
  ...
}: let
  inherit (lib) mkMerge;

  subdomain = "keep";
  hostPort = 20120;
  containerPort = 3000;

  appImage = "ghcr.io/karakeep-app/karakeep";
  appVersion = "0.36.0";
  appDigest = "sha256:b6edd18580d4db13093fcddc6cd1fafc9787524a265c4060352f34c91ca8c9d2";

  chromeImage = "ghcr.io/karakeep-app/karakeep-chrome";
  chromeVersion = "release";
  chromeDigest = "sha256:c3c6c4c0ec25cc0a843bbf3bc92f51f6c4ba0bbf2bbcbef97854fc83cf88196d";

  meiliImage = "docker.io/getmeili/meilisearch";
  meiliVersion = "v1.55.0";
  meiliDigest = "sha256:ff546679970126f8822e15d1b6a06bfbff1f2ce2e43f810cfb5258012f92de5c";

  inherit (self.lib.podman) svc user volume;
in {
  flake.modules = self.factory.container-app {
    name = "karakeep";

    nixos = {config, ...}: {
      imports = [
        self.modules.nixos.monitoring-options
        self.modules.nixos.ingress
        self.modules.nixos.oidc-options
        self.modules.nixos.quadlet
        self.modules.nixos.restic
        self.modules.nixos.secrets
      ];

      internal.homelab = {
        backups.karakeep = {
          databases.sqlite = [
            {
              name = "karakeep";
              path = "${volume "karakeep-data"}/db.db";
            }
          ];

          files = {
            exclude = map (f: "${volume "karakeep-data"}/${f}") [
              "db.db"
              "db.db-shm"
              "db.db-wal"
            ];

            paths = map volume ["karakeep-data"];
          };

          restore.services = {
            afterRestore = map svc ["karakeep-web"];
            afterSync = map svc ["karakeep-pod" "karakeep-meilisearch" "karakeep-chrome"];
            stop = map svc ["karakeep-web" "karakeep-meilisearch" "karakeep-chrome" "karakeep-pod"];
          };
        };

        ingress.services.karakeep = {
          inherit hostPort subdomain;
        };

        monitoring.probes.karakeep = {};
      };

      sops = {
        secrets = {
          "serve/karakeep/meili_master_key" = {};
          "serve/karakeep/nextauth_secret" = {};
          "serve/karakeep/oidc/client_id" = {};
          "serve/karakeep/oidc/client_secret" = {};
        };

        templates."karakeep-env" = {
          mode = "0400";
          content = ''
            MEILI_MASTER_KEY=${config.sops.placeholder."serve/karakeep/meili_master_key"}
            NEXTAUTH_SECRET=${config.sops.placeholder."serve/karakeep/nextauth_secret"}
            OAUTH_CLIENT_ID=${config.sops.placeholder."serve/karakeep/oidc/client_id"}
            OAUTH_CLIENT_SECRET=${config.sops.placeholder."serve/karakeep/oidc/client_secret"}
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
      inherit (osConfig.internal.homelab) oidc;

      url = "https://${subdomain}.${self.homelab.domain}";
      envFile = osConfig.sops.templates."karakeep-env".path;
    in {
      containers = {
        karakeep-chrome = {
          containerConfig = {
            dropCapabilities = ["ALL"];

            exec = [
              "--disable-gpu"
              "--disable-dev-shm-usage"
              "--hide-scrollbars"
              "--disable-blink-features=AutomationControlled"
              "--window-size=1440,900"
            ];

            image = "${chromeImage}:${chromeVersion}@${chromeDigest}";
            noNewPrivileges = true;
            pod = pods.karakeep.ref;
            pull = "newer";
            runInit = true;
          };

          serviceConfig.Restart = "always";
          unitConfig.Description = "Karakeep Headless Chrome";
        };

        karakeep-meilisearch = {
          containerConfig = {
            dropCapabilities = ["ALL"];
            environmentFiles = [envFile];

            environments = {
              MEILI_NO_ANALYTICS = "true";
              MEILI_UPGRADE_DB = "true";
            };

            image = "${meiliImage}:${meiliVersion}@${meiliDigest}";
            noNewPrivileges = true;
            pod = pods.karakeep.ref;
            pull = "newer";
            volumes = ["karakeep-meilisearch:/meili_data"];
          };

          serviceConfig.Restart = "always";
          unitConfig.Description = "Karakeep Meilisearch";
        };

        karakeep-web = {
          containerConfig = mkMerge [
            (self.lib.quadlet.mkHealthCheck ''wget --spider -q "http://$(hostname):${toString containerPort}/api/health"'' {})

            {
              addCapabilities = [
                "CHOWN"
                "DAC_OVERRIDE"
                "FOWNER"
                "SETGID"
                "SETPCAP"
                "SETUID"
              ];

              dropCapabilities = ["ALL"];
              environmentFiles = [envFile];

              environments = {
                BROWSER_WEB_URL = "http://localhost:9222";
                DATA_DIR = "/data";
                DISABLE_NEW_RELEASE_CHECK = "true";
                DISABLE_PASSWORD_AUTH = "true";
                DISABLE_SIGNUPS = "false";
                MEILI_ADDR = "http://localhost:7700";
                NEXTAUTH_URL = url;
                OAUTH_PROVIDER_NAME = oidc.name;
                OAUTH_WELLKNOWN_URL = oidc.discoveryUrl;
              };

              image = "${appImage}:${appVersion}@${appDigest}";
              noNewPrivileges = true;
              pod = pods.karakeep.ref;
              pull = "newer";
              volumes = ["karakeep-data:/data"];
            }
          ];

          serviceConfig.Restart = "always";

          unitConfig = {
            After = map svc ["karakeep-chrome" "karakeep-meilisearch"];
            Description = "Karakeep Bookmark Manager";
            Wants = map svc ["karakeep-chrome" "karakeep-meilisearch"];
          };
        };
      };

      pods.karakeep = config.lib.quadlet.publishedPod {
        inherit containerPort hostPort;
      };

      volumes = {
        karakeep-data = {};
        karakeep-meilisearch = {};
      };
    };
  };
}
