{
  self,
  lib,
  ...
}: {
  flake = {
    modules.nixos.monitoring-client = {
      config,
      pkgs,
      ...
    }: {
      imports = [self.modules.nixos.monitoring-options self.modules.nixos.secrets];

      internal.homelab.monitoring.sendHeartbeat = args:
        self.lib.gatus.mkPush (args
          // {
            inherit pkgs;
            hostname = config.networking.hostName;
            tokenFile = config.sops.secrets."serve/gatus/token".path;
            url = config.internal.homelab.monitoring.pushUrl;
          });

      sops.secrets = lib.mkIf (config.internal.homelab.monitoring.pushUrl != null) {
        "serve/gatus/token" = {};
      };
    };

    lib.gatus = let
      # Mirror Gatus's own key normalization
      normalize = s: lib.toLower (lib.replaceStrings ["," "/" "_" " " "." "#"] ["-" "-" "-" "-" "-" "-"] s);
      endpointKey = group: name: "${normalize group}_${normalize name}";

      hostGroup = hostname: group:
        if group == ""
        then hostname
        else "${group}-${hostname}";

      inherit (lib) boolToString escapeShellArg getExe;
      inherit (lib.cli) toCommandLineShellGNU;
    in {
      inherit endpointKey hostGroup;

      mkPush = {
        pkgs,
        group,
        hostname,
        name,
        success,
        tokenFile,
        url,
        error ? null,
      }: let
        gatus = "${getExe pkgs.gatus-cli}";

        args = toCommandLineShellGNU {} {
          inherit error;
          key = endpointKey (hostGroup hostname group) name;
          success = boolToString success;
        };
      in "${gatus} external-endpoint push --url ${escapeShellArg url} --token \"$(cat ${escapeShellArg tokenFile})\" ${args}";
    };
  };
}
