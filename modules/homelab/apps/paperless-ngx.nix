{
  self,
  lib,
  ...
}: let
  inherit (lib) mkMerge;

  subdomain = "documents";
  hostPort = 20050;
  containerPort = 8000;

  appImage = "ghcr.io/paperless-ngx/paperless-ngx";
  appVersion = "3.5.1";
  appDigest = "sha256:8508853b8a0f8394074260957d0be186c8c64f346973b24a7583de4580f306b9";

  postgresImage = "docker.io/library/postgres";
  postgresVersion = "19.0-alpine";
  postgresDigest = "sha256:cac45fb483caee3668946088a1c0532db89d5285c28dbfeac889b4068296e06f";

  valkeyImage = "docker.io/valkey/valkey";
  valkeyVersion = "9.2.0-alpine";
  valkeyDigest = "sha256:c8e2d17498838af5d91e12eb7c11220b3434a7b7131a333e3af52ad5e0b80882";

  inherit (self.lib.podman) svc user volume;
in {
  flake.modules = self.factory.container-app {
    name = "paperless-ngx";

    nixos = {config, ...}: {
      imports = [
        self.modules.nixos.monitoring-options
        self.modules.nixos.hydroxide
        self.modules.nixos.ingress
        self.modules.nixos.oidc-options
        self.modules.nixos.quadlet
        self.modules.nixos.restic
        self.modules.nixos.secrets
      ];

      internal.homelab = {
        backups.paperless = {
          databases.postgres = [
            {
              container = "paperless-db";
              database = "paperless";
              user = "paperless";
            }
          ];

          files.paths = map volume ["paperless-data" "paperless-media" "paperless-consume"];

          restore.services = {
            afterRestore = map svc ["paperless-broker" "paperless-web"];
            afterSync = map svc ["paperless-pod" "paperless-db"];
            stop = map svc ["paperless-web" "paperless-broker" "paperless-db" "paperless-pod"];
          };
        };

        ingress.services.paperless = {
          inherit hostPort subdomain;
        };

        monitoring.probes.paperless = {};
      };

      sops = {
        secrets = {
          "serve/paperless/oidc/client_id" = {};
          "serve/paperless/oidc/client_secret" = {};
          "serve/paperless/postgres_password" = {};
          "serve/paperless/secret_key" = {};
        };

        templates."paperless-ngx-env" = {
          mode = "0400";
          content = ''
            POSTGRES_DB=paperless
            POSTGRES_USER=paperless
            POSTGRES_PASSWORD=${config.sops.placeholder."serve/paperless/postgres_password"}
            PAPERLESS_DBPASS=${config.sops.placeholder."serve/paperless/postgres_password"}
            PAPERLESS_SECRET_KEY=${config.sops.placeholder."serve/paperless/secret_key"}
            PAPERLESS_SOCIALACCOUNT_PROVIDERS=${self.lib.oidc.allauthProvider {
              inherit (config.internal.homelab.oidc) discoveryUrl name providerId;
              clientId = config.sops.placeholder."serve/paperless/oidc/client_id";
              clientSecret = config.sops.placeholder."serve/paperless/oidc/client_secret";
            }}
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

      host = "${subdomain}.${self.homelab.domain}";
      envFile = osConfig.sops.templates."paperless-ngx-env".path;
    in {
      containers = {
        paperless-broker = {
          containerConfig = mkMerge [
            (self.lib.quadlet.mkHealthCheck "valkey-cli ping" {})
            {
              dropCapabilities = ["ALL"];
              image = "${valkeyImage}:${valkeyVersion}@${valkeyDigest}";
              noNewPrivileges = true;
              pod = pods.paperless.ref;
              pull = "newer";
              user = "valkey";
              volumes = ["paperless-broker:/data"];
            }
          ];

          serviceConfig.Restart = "always";
          unitConfig.Description = "Paperless-ngx Valkey Broker";
        };

        paperless-db = self.lib.quadlet.mkQuadletPostgresPod config "paperless" {
          containerConfig = {
            environmentFiles = [envFile];
            image = "${postgresImage}:${postgresVersion}@${postgresDigest}";
          };
        };

        paperless-web = {
          containerConfig = mkMerge [
            (self.lib.quadlet.mkHealthCheck "curl -f -s -o /dev/null http://localhost:${toString containerPort}/" {})

            {
              addCapabilities = [
                "CHOWN"
                "DAC_OVERRIDE"
                "FOWNER"
                "SETGID"
                "SETUID"
              ];

              dropCapabilities = ["ALL"];
              environmentFiles = [envFile];

              environments = {
                PAPERLESS_ACCOUNT_ALLOW_SIGNUPS = "false";
                PAPERLESS_APPS = "allauth.socialaccount.providers.openid_connect";
                PAPERLESS_DBENGINE = "postgresql";
                PAPERLESS_DBHOST = "localhost";
                PAPERLESS_DBNAME = "paperless";
                PAPERLESS_DBPORT = "5432";
                PAPERLESS_DBUSER = "paperless";
                PAPERLESS_DISABLE_REGULAR_LOGIN = "1";
                PAPERLESS_LOGOUT_REDIRECT_URL = osConfig.internal.homelab.oidc.endSessionUrl;
                PAPERLESS_REDIRECT_LOGIN_TO_SSO = "1";
                PAPERLESS_REDIS = "redis://localhost:6379";
                PAPERLESS_SOCIAL_AUTO_SIGNUP = "1";
                PAPERLESS_URL = "https://${host}";
              };

              image = "${appImage}:${appVersion}@${appDigest}";
              pod = pods.paperless.ref;
              pull = "newer";

              volumes = [
                "paperless-data:/usr/src/paperless/data"
                "paperless-media:/usr/src/paperless/media"
                "paperless-consume:/usr/src/paperless/consume"
                "paperless-export:/usr/src/paperless/export"
              ];
            }
          ];

          serviceConfig.Restart = "always";

          unitConfig = {
            After = map svc ["paperless-db" "paperless-broker"];
            Description = "Paperless-ngx Document Manager";
            Wants = map svc ["paperless-db" "paperless-broker"];
          };
        };
      };

      pods.paperless = self.lib.quadlet.publishedPod {
        inherit containerPort hostPort;
        inherit (osConfig.internal.homelab.containers) bindAddresses;
      };

      volumes = {
        paperless-broker = {};
        paperless-consume = {};
        paperless-data = {};
        paperless-db = {};
        paperless-export = {};
        paperless-media = {};
      };
    };
  };
}
