{self, ...}: {
  flake.modules.nixos.gatus-config-file = {
    config,
    lib,
    ...
  }: let
    inherit (lib) assertMsg attrValues concatMap filterAttrs mapAttrsToList mkOption types unique;

    ntfyAlert = [{type = "ntfy";}];

    collectChecks = hostname: monitoring: {
      inherit hostname;
      heartbeats = attrValues monitoring.heartbeats;
      probes = attrValues monitoring.probes;
    };

    hostChecks = mapAttrsToList collectChecks config.internal.homelab.monitoring.sources;

    renderProbe = hostname: endpoint:
      filterAttrs (_: value: value != null) {
        inherit (endpoint) conditions dns interval name url;
        alerts = ntfyAlert;
        group = self.lib.gatus.hostGroup hostname endpoint.group;
      };

    renderHeartbeat = hostname: endpoint: {
      inherit (endpoint) name;
      alerts = ntfyAlert;
      group = self.lib.gatus.hostGroup hostname endpoint.group;
      heartbeat.interval = endpoint.heartbeatInterval;
      token = "\${GATUS_TOKEN}";
    };

    probes = concatMap (host: map (renderProbe host.hostname) host.probes) hostChecks;
    heartbeats = concatMap (host: map (renderHeartbeat host.hostname) host.heartbeats) hostChecks;
    endpointKeys = map (endpoint: self.lib.gatus.endpointKey endpoint.group endpoint.name) (probes ++ heartbeats);
  in {
    options.internal.homelab.gatus = mkOption {
      description = "Gatus configuration rendered as YAML by its container module.";
      type = types.attrsOf types.anything;
    };

    config.internal.homelab.gatus = assert assertMsg (builtins.length endpointKeys == builtins.length (unique endpointKeys)) "gatus: endpoint groups and names must produce unique keys across all hosts"; {
      alerting.ntfy = {
        click = config.internal.homelab.ingress.services.gatus.url;

        default-alert = {
          failure-threshold = 3;
          send-on-resolved = true;
        };

        priority = 4;
        topic = "\${NTFY_TOPIC}";
      };

      connectivity.checker = {
        interval = "60s";
        target = "1.1.1.1:53";
      };

      endpoints = probes;
      external-endpoints = heartbeats;

      storage = {
        path = "postgres://gatus:\${POSTGRES_PASSWORD}@localhost:5432/gatus?sslmode=disable";
        type = "postgres";
      };

      ui.default-sort-by = "group";
      web.port = 8080;
    };
  };
}
