{self, ...}: {
  flake.modules.nixos.docker = {
    config,
    pkgs,
    ...
  }: {
    imports = [self.modules.nixos.normal-users];
    environment.systemPackages = [pkgs.lazydocker];

    internal.boot.impermanence.extraDirectories = [
      "/var/lib/docker"
    ];

    users.users = config.lib.users.forEachNormalUser {
      extraGroups = ["docker"];
    };

    virtualisation.docker = {
      enable = true;
      autoPrune.enable = true;
      enableOnBoot = true;
    };
  };
}
