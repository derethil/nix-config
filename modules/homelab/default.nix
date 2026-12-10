{
  self,
  lib,
  ...
}: {
  flake.modules.nixos.homelab = {
    imports = [
      self.modules.nixos.audiobookshelf
      self.modules.nixos.blombooru
      self.modules.nixos.bookorbit
      self.modules.nixos.dozzle
      self.modules.nixos.gatus
      self.modules.nixos.ingress
      self.modules.nixos.karakeep
      self.modules.nixos.paperless-ngx
      self.modules.nixos.pocket-id
      self.modules.nixos.prowlarr
      self.modules.nixos.sabnzbd
      self.modules.nixos.tandoor-recipes
    ];

    internal.homelab.ingress.proxy.enable = lib.mkDefault true;
  };
}
