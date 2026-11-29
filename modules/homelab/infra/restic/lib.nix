{
  self,
  lib,
  ...
}: let
  inherit (lib) getExe';
  inherit (self.lib.podman) asUser;
in {
  flake.modules.nixos.restic-commands = {
    config,
    pkgs,
    ...
  }: {
    lib.restic = {
      podmanExec = asUser pkgs "${getExe' pkgs.podman "podman"} exec";
      systemctl = asUser pkgs "${getExe' config.systemd.package "systemctl"} --user";
    };
  };
}
