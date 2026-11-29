{lib, ...}: let
  inherit (lib) assertMsg mkOption types;
in {
  flake.modules.nixos.monitoring-options = {config, ...}: let
    hostConfig = config;
  in {
    key = "monitoring-options";

    options.internal.homelab.monitoring = {
      heartbeats = mkOption {
        default = {};
        description = "Results jobs push to the monitoring provider, including success/failure and optional duration; missing heartbeats indicate a failed check.";

        type = types.attrsOf (types.submodule ({name, ...}: {
          options = {
            group = mkOption {
              default = "";
              description = "Dashboard group the endpoint is displayed under.";
              type = types.str;
            };

            heartbeatInterval = mkOption {
              description = "Marks the endpoint unhealthy if no push arrives within this interval.";
              type = types.str;
            };

            name = mkOption {
              default = name;
              description = "Endpoint name (defaults to the attribute name).";
              type = types.str;
            };
          };
        }));
      };

      probes = mkOption {
        default = {};
        description = "Checks the monitoring provider performs by querying services, such as HTTP, TCP, and DNS probes.";

        type = types.attrsOf (types.submodule ({
          config,
          name,
          ...
        }: {
          options = {
            conditions = mkOption {
              default = ["[STATUS] < 400" "[CERTIFICATE_EXPIRATION] > 168h"];
              description = "Gatus conditions the probe response must satisfy to be healthy.";
              type = types.listOf types.str;
            };

            dns = mkOption {
              default = null;
              description = "DNS query settings; when set, turns this into a DNS-type check (url becomes the resolver to query).";

              type = types.nullOr (types.submodule {
                options = {
                  query-name = mkOption {
                    description = "Name to resolve.";
                    type = types.str;
                  };

                  query-type = mkOption {
                    default = "A";
                    description = "DNS record type to query.";
                    type = types.str;
                  };
                };
              });
            };

            group = mkOption {
              default = "applications";
              description = "Dashboard group the endpoint is displayed under.";
              type = types.str;
            };

            interval = mkOption {
              default = "1m";
              description = "How often the provider probes the endpoint.";
              type = types.str;
            };

            name = mkOption {
              default = name;
              description = "Endpoint name (defaults to the attribute name).";
              type = types.str;
            };

            path = mkOption {
              default = "";
              description = "Path appended to the derived ingress URL. Ignored when url is set explicitly.";
              type = types.str;
            };

            url = mkOption {
              default = let
                services = hostConfig.internal.homelab.ingress.services or {};
              in
                assert assertMsg (services ? ${name})
                "monitoring: ${hostConfig.networking.hostName}.${name} needs a URL or matching ingress service"; "${services.${name}.url}${config.path}";

              description = "Full URL to probe. Defaults to the matching ingress service URL on this host, with path appended.";
              type = types.str;
            };
          };
        }));
      };

      pushUrl = mkOption {
        default = config.internal.homelab.monitoring.serviceUrl;
        description = "Base URL for heartbeat reporting. Defaults to the local monitoring service URL; set explicitly for a remote provider. Null disables heartbeat pushes.";
        type = types.nullOr types.str;
      };

      sendHeartbeat = mkOption {
        description = "Provider-supplied command for reporting a heartbeat result (group, name, success, and optional error).";
        type = types.functionTo types.str;
      };

      serviceUrl = mkOption {
        default = null;
        description = "URL published by this host when it runs the monitoring service.";
        type = types.nullOr types.str;
      };

      sources = mkOption {
        default = {};
        description = "Monitoring declarations keyed by source hostname. Add remote hosts explicitly; local declarations are included automatically.";

        type = types.attrsOf (types.submodule {
          options = {
            heartbeats = mkOption {
              default = {};
              description = "Resolved heartbeat declarations from the source host.";
              type = types.attrsOf types.anything;
            };

            probes = mkOption {
              default = {};
              description = "Resolved probe declarations from the source host.";
              type = types.attrsOf types.anything;
            };
          };
        });
      };
    };

    config.internal.homelab.monitoring.sources.${config.networking.hostName} = lib.mkDefault {
      inherit (config.internal.homelab.monitoring) heartbeats probes;
    };
  };
}
