{
  self,
  lib,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkMerge;
  hostPort = 11987;
in {
  flake.modules.nixos.coolercontrol = {
    config,
    pkgs,
    ...
  }: let
    webCfg = config.internal.services.coolercontrol.web;
  in {
    key = "coolercontrol";

    imports = [
      self.modules.nixos.ingress
    ];

    options.internal.services.coolercontrol.web.enable = mkEnableOption "private-network access and homelab ingress for the CoolerControl web UI";

    config = mkMerge [
      {
        environment.systemPackages = [pkgs.lm_sensors];
        internal.boot.impermanence.extraDirectories = ["/etc/coolercontrol"];
        programs.coolercontrol.enable = true;
      }

      (mkIf webCfg.enable {
        internal.homelab.ingress.services.coolercontrol = {
          inherit hostPort;
          auth.forwardAuth.enable = true;
          subdomain = "cooling.${config.networking.hostName}";
        };

        networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [hostPort];

        systemd.services.coolercontrold.environment = {
          CC_HOST_IP4 = "0.0.0.0";
          CC_HOST_IP6 = "::";
          CC_PORT = toString hostPort;
          CC_TLS = "ON";
        };
      })
    ];
  };
}
