{
  flake.modules = {
    nixos.devenv = {pkgs, ...}: {
      environment.systemPackages = [pkgs.devenv];
    };

    darwin.devenv = {pkgs, ...}: {
      environment.systemPackages = [pkgs.devenv];
    };

    homeManager.devenv = {pkgs, ...}: {
      home.packages = [pkgs.devenv];
    };
  };
}
