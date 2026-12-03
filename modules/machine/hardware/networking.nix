{
  self,
  lib,
  ...
}: {
  flake.modules.nixos.networking = {config, ...}: let
    inherit (lib) mkIf mkMerge mkOption optionals types;
    cfg = config.internal.hardware.networking;
    iwdEnabled = config.networking.networkmanager.wifi.backend == "iwd";
  in {
    imports = [self.modules.nixos.normal-users];

    options.internal.hardware.networking = {
      avahi.enable = mkOption {
        default = false;
        description = "Enable Avahi for mDNS host resolution on the local network.";
        type = types.bool;
      };

      hosts = mkOption {
        default = {};
        description = "Extra entries merged into networking.hosts.";
        type = types.attrs;
      };
    };

    config = {
      internal.boot.impermanence.extraDirectories = mkMerge [
        [
          "/etc/NetworkManager/system-connections"
          "/var/lib/NetworkManager"
        ]
        (optionals iwdEnabled [
          "/var/lib/iwd"
        ])
      ];

      networking = {
        inherit (cfg) hosts;

        networkmanager = {
          enable = true;
          dhcp = "internal";
          wifi.backend = "iwd";
        };
      };

      services.avahi = mkIf cfg.avahi.enable {
        enable = true;
        nssmdns4 = true;
        nssmdns6 = true;

        settings.publish = {
          "disable-publishing" = false;
          "publish-addresses" = true;
          "publish-domain" = true;
          "publish-workstation" = true;
        };
      };

      users.users = config.lib.users.forEachNormalUser {
        extraGroups = ["networkmanager"];
      };
    };
  };
}
