{
  self,
  lib,
  ...
}: let
  inherit (lib) mkEnableOption mkOption types;
in {
  flake.modules.nixos.ingress-options = {
    key = "ingress-options";

    options.internal.homelab.ingress = {
      auth.forwardAuth = mkOption {
        default = null;
        description = "Forward-auth middleware that forwardAuth.enable services are gated behind. Populated by an auth provider module (e.g. oauth2-proxy); null when no provider is present.";

        type = types.nullOr (types.submodule {
          options = {
            copyHeaders = mkOption {
              default = [];
              description = "Response headers copied from the auth subrequest onto the upstream request on success.";
              type = types.listOf types.str;
            };

            endpoint = mkOption {
              description = "host:port the proxy sends authentication subrequests to.";
              type = types.str;
            };

            signInUrl = mkOption {
              description = "URL unauthenticated requests are redirected to; the original request is appended as an rd query parameter.";
              type = types.str;
            };

            signOutUrl = mkOption {
              description = "URL that clears the middleware session; an rd query parameter may be appended to redirect afterwards.";
              type = types.str;
            };

            uri = mkOption {
              description = "Request URI the proxy queries on the endpoint to verify the session.";
              type = types.str;
            };
          };
        });
      };

      proxy = {
        enable = mkEnableOption "the ingress proxy on this host for local and explicitly imported HTTP services";

        dnsRecordAddresses = mkOption {
          description = "Proxy addresses returned for ingress DNS records.";
          type = types.nonEmptyListOf types.str;
        };

        remoteSources = mkOption {
          default = {};
          description = "Other hosts whose services this proxy publishes.";

          type = types.attrsOf (types.submodule {
            options = {
              services = mkOption {
                description = "Evaluated ingress.services from the remote host.";
                type = types.attrsOf types.raw;
              };

              upstreamAddress = mkOption {
                description = "Address the proxy uses to reach this host.";
                type = types.str;
              };
            };
          });
        };
      };

      services = mkOption {
        default = {};
        description = "Services published by this host. Declaring a service does not enable a proxy.";

        type = types.attrsOf (types.submodule ({
          config,
          name,
          ...
        }: {
          options = {
            auth = {
              forwardAuth.enable = mkOption {
                default = false;
                description = "Gate this service behind the configured ingress.auth.forwardAuth provider via forward_auth.";
                type = types.bool;
              };

              jwtBearer = {
                enable = mkOption {
                  default = false;
                  description = "Also accept a self-verified JWT bearer token (via caddy-jwt, checked against internal.homelab.oidc's issuer/JWKS) as an alternative to the forward_auth session, for non-interactive/machine clients that can't complete a browser SSO login.";
                  type = types.bool;
                };

                audience = mkOption {
                  default = null;
                  description = "OIDC client_id trusted as the JWT audience. Required when jwtBearer.enable is set.";
                  type = types.nullOr types.str;
                };

                header = mkOption {
                  default = "X-Bearer-Token";
                  description = "Request header carrying the bearer JWT that caddy-jwt checks when jwtBearer.enable is set.";
                  type = types.str;
                };
              };
            };

            caddy.extraConfig = mkOption {
              default = "";
              description = "Extra Caddyfile directives appended inside the generated vhost (e.g. basic_auth, forward_auth, headers). @upstream@ expands to this route's resolved host:port.";
              type = types.lines;
            };

            fqdn = mkOption {
              default = "${config.subdomain}.${self.homelab.domain}";
              description = "Fully-qualified hostname (subdomain.domain). Derived; do not set.";
              readOnly = true;
              type = types.str;
            };

            hostPort = mkOption {
              description = "Port on the service host that the proxy connects to.";
              type = types.port;
            };

            subdomain = mkOption {
              default = name;
              description = "Subdomain under the shared homelab domain (defaults to the attribute name).";
              type = types.str;
            };

            url = mkOption {
              default = "https://${config.fqdn}";
              description = "Public https URL for the service. Derived; do not set.";
              readOnly = true;
              type = types.str;
            };
          };
        }));
      };
    };
  };
}
