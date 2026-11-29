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
    }: let
      inherit (config.internal.homelab.monitoring) pushUrl;
      inherit (self.lib.gatus) endpointKey hostGroup;
      inherit (lib) boolToString escapeShellArg getExe;
    in {
      imports = [self.modules.nixos.monitoring-options self.modules.nixos.secrets];

      internal.homelab.monitoring.sendHeartbeat = {
        group,
        name,
        success,
        error ? null,
      }: let
        tokenFile = config.sops.secrets."serve/gatus/token".path;
        args = lib.cli.toCommandLineShellGNU {} {
          inherit error;
          key = endpointKey (hostGroup config.networking.hostName group) name;
          success = boolToString success;
        };
      in "${getExe pkgs.gatus-cli} external-endpoint push --url ${escapeShellArg pushUrl} --token \"$(cat ${escapeShellArg tokenFile})\" ${args}";

      sops.secrets = lib.mkIf (pushUrl != null) {
        "serve/gatus/token" = {};
      };
    };

    lib.gatus = let
      # Mirror Gatus's own key normalization
      normalize = s: lib.toLower (lib.replaceStrings ["," "/" "_" " " "." "#"] ["-" "-" "-" "-" "-" "-"] s);
    in {
      endpointKey = group: name: "${normalize group}_${normalize name}";

      hostGroup = hostname: group:
        if group == ""
        then hostname
        else "${group}-${hostname}";
    };
  };
}
