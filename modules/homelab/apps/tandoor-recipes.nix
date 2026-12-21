{
  self,
  lib,
  ...
}: let
  inherit (lib) mkMerge;

  subdomain = "recipes";
  hostPort = 20010;
  containerPort = 8080;

  appImage = "docker.io/vabene1111/recipes";
  appVersion = "2.7.10";
  appDigest = "sha256:474a7e8e8421f146b4041370ae848b203bbd652b7a238a876d7daee69a32477c";

  postgresImage = "docker.io/library/postgres";
  postgresVersion = "19.0-alpine";
  postgresDigest = "sha256:6b82e2d3451fb17269ec8993e3aaad8e02f8d729c8c207a0a3cb83a3e938b6b8";

  inherit (self.lib.podman) svc user volume;
in {
  flake.modules = self.factory.container-app {
    name = "tandoor-recipes";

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
        backups.tandoor = {
          databases.postgres = [
            {
              container = "tandoor-db";
              database = "djangodb";
              user = "djangodb";
            }
          ];

          files.paths = map volume ["tandoor-media"];

          restore.services = {
            afterRestore = map svc ["tandoor-web"];
            afterSync = map svc ["tandoor-pod" "tandoor-db"];
            stop = map svc ["tandoor-web" "tandoor-db" "tandoor-pod"];
          };
        };

        ingress.services.tandoor = {
          inherit hostPort subdomain;

          # HACK: Tandoor hardcodes its post-logout redirect, but logs out on GET. Hit both on the logout endpoint
          caddy.extraConfig = ''
            handle /accounts/logout* {
              forward_auth @upstream@ {
                uri /accounts/logout/
                @done status 2xx 3xx
                handle_response @done {
                  redir * ${config.internal.homelab.oidc.endSessionUrl}
                }
              }
            }
          '';
        };

        monitoring.probes.tandoor = {};
      };

      sops = {
        secrets = {
          "serve/tandoor/oidc/client_id" = {};
          "serve/tandoor/oidc/client_secret" = {};
          "serve/tandoor/postgres_password" = {};
          "serve/tandoor/secret_key" = {};
        };

        templates."tandoor-recipes-env" = {
          mode = "0400";
          content = ''
            POSTGRES_PASSWORD=${config.sops.placeholder."serve/tandoor/postgres_password"}
            POSTGRES_USER=djangodb
            POSTGRES_DB=djangodb

            SECRET_KEY=${config.sops.placeholder."serve/tandoor/secret_key"}

            SOCIALACCOUNT_PROVIDERS=${config.lib.oidc.allauthProvider {
              clientId = config.sops.placeholder."serve/tandoor/oidc/client_id";
              clientSecret = config.sops.placeholder."serve/tandoor/oidc/client_secret";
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
      envFile = osConfig.sops.templates."tandoor-recipes-env".path;
    in {
      containers = {
        tandoor-db = config.lib.quadlet.mkQuadletPostgresPod "tandoor" {
          containerConfig = {
            environmentFiles = [envFile];
            image = "${postgresImage}:${postgresVersion}@${postgresDigest}";
          };
        };

        tandoor-web = {
          containerConfig = mkMerge [
            (self.lib.quadlet.mkHealthCheck "wget --spider -q http://localhost:${toString containerPort}/" {})

            {
              addCapabilities = [
                "CHOWN"
                "SETGID"
                "SETUID"
              ];

              dropCapabilities = ["ALL"];
              environmentFiles = [envFile];

              environments = {
                ACCOUNT_EMAIL_VERIFICATION = "none";
                AI_ALLOWED_URLS = "https://openrouter.ai/api/v1";
                ALLOWED_HOSTS = "*";
                CSRF_TRUSTED_ORIGINS = "https://${host}";
                DB_ENGINE = "django.db.backends.postgresql";
                POSTGRES_HOST = "localhost";
                POSTGRES_PORT = "5432";
                SECURE_PROXY_SSL_HEADER = "HTTP_X_FORWARDED_PROTO,https";
                SOCIALACCOUNT_EMAIL_VERIFICATION = "none";
                SOCIALACCOUNT_ONLY = "1";
                SOCIAL_PROVIDERS = "allauth.socialaccount.providers.openid_connect";
                TANDOOR_PORT = toString containerPort;
              };

              image = "${appImage}:${appVersion}@${appDigest}";
              noNewPrivileges = true;
              pod = pods.tandoor.ref;
              pull = "newer";

              volumes = [
                "tandoor-media:/opt/recipes/mediafiles"
                "tandoor-static:/opt/recipes/staticfiles"
              ];
            }
          ];

          serviceConfig.Restart = "always";

          unitConfig = {
            After = map svc ["tandoor-db"];
            Description = "Tandoor Recipes Manager";
            Wants = map svc ["tandoor-db"];
          };
        };
      };

      pods.tandoor = config.lib.quadlet.publishedPod {
        inherit containerPort hostPort;
      };

      volumes = {
        tandoor-db = {};
        tandoor-media = {};
        tandoor-static = {};
      };
    };
  };
}
