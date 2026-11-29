{
  self,
  lib,
  ...
}: {
  flake.modules.nixos.hydroxide = {
    config,
    pkgs,
    ...
  }: let
    imapPort = "11143";
    smtpPort = "11025";

    stateDir = "/var/lib/hydroxide";
    authFile = "${stateDir}/hydroxide/auth.json";
    inherit (config.internal.homelab.hydroxide) probeAddress;
    probeHost =
      if lib.hasInfix ":" probeAddress
      then "[${probeAddress}]"
      else probeAddress;
  in {
    imports = [
      self.modules.nixos.monitoring-options
      self.modules.nixos.impermanence-options
      self.modules.nixos.secrets
    ];

    options.internal.homelab.hydroxide.probeAddress = lib.mkOption {
      default = "host.containers.internal";
      description = "Address at which the monitoring service can reach Hydroxide's IMAP listener.";
      type = lib.types.str;
    };

    config = {
      internal = {
        boot.impermanence.extraDirectories = [
          {
            directory = stateDir;
            group = "hydroxide";
            mode = "0700";
            user = "hydroxide";
          }
        ];

        homelab.monitoring.probes.hydroxide = {
          conditions = ["[CONNECTED] == true"];
          group = "infrastructure";
          url = "tcp://${probeHost}:${imapPort}";
        };
      };

      networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [(lib.toInt imapPort)];

      sops.secrets."services/hydroxide/auth_json" = {
        group = "hydroxide";
        owner = "hydroxide";
      };

      systemd.services.hydroxide = {
        after = ["network-online.target"];
        description = "Hydroxide ProtonMail Bridge";
        environment.XDG_CONFIG_HOME = stateDir;

        preStart = ''
          if [ ! -e ${authFile} ]; then
            install -D -m 0600 ${config.sops.secrets."services/hydroxide/auth_json".path} ${authFile}
          fi
        '';

        serviceConfig = {
          ExecStart = "${pkgs.hydroxide}/bin/hydroxide -imap-host 0.0.0.0 -imap-port ${imapPort} -smtp-host 0.0.0.0 -smtp-port ${smtpPort} -disable-carddav serve";
          Group = "hydroxide";
          Restart = "always";
          User = "hydroxide";
        };

        wantedBy = ["multi-user.target"];
        wants = ["network-online.target"];
      };

      users = {
        groups.hydroxide = {};

        users.hydroxide = {
          group = "hydroxide";
          home = stateDir;
          isSystemUser = true;
        };
      };
    };
  };
}
