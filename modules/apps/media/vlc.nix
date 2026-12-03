{
  flake.modules.homeManager.vlc = {
    lib,
    pkgs,
    ...
  }:
    lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      home.packages = [pkgs.vlc];
    };
}
