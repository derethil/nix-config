{self, ...}: {
  flake.modules.nixos.gatus-endpoints = {
    imports = [self.modules.nixos.monitoring-options];

    config.internal.homelab.monitoring.probes.domain-expiration = {
      conditions = ["[DOMAIN_EXPIRATION] > 720h"];
      group = "infrastructure";
      interval = "1h";
      url = "https://${self.homelab.domain}";
    };
  };
}
