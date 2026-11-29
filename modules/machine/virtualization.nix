{self, ...}: {
  flake.modules.nixos.virtualization = {config, ...}: {
    imports = [self.modules.nixos.normal-users];
    programs.virt-manager.enable = true;

    users.users = config.lib.users.forEachNormalUser {
      extraGroups = ["libvirt"];
    };

    virtualisation.libvirtd.enable = true;
  };
}
