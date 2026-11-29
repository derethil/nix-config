{
  self,
  inputs,
  withSystem,
  ...
}: let
  inherit (self.lib) mergeModules;
  inherit (self.hosts.feldspar) ip;

  flakeRoot = "/home/derethil/.config/nix-config";

  displays = [
    {
      framerate = 160;
      name = "Ultrawide";
      port = "DP-2";
      primary = true;

      resolution = {
        height = 1440;
        width = 3440;
      };

      vrr = true;
      wallpaper = "fuji-bird.jpeg";
    }
  ];
in {
  flake = {
    # HOST CONFIGURATION
    modules = {
      nixos.feldspar = {pkgs, ...}: {
        imports = with (mergeModules self.modules.generic self.modules.nixos); [
          # hosts/feldspar
          ./_disko.nix
          ./_hardware.nix
          feldspar-ath12k-fixes

          # apps
          development
          devices
          gaming
          productivity
          qbittorrent
          sunshine

          # foundation
          foundation
          user-derethil

          # homelab
          homelab

          # machine
          audio
          bluetooth
          boot
          coolercontrol-it87
          self.modules.nixos.displays
          impermanence
          logitech
          mic-denoise
          networking
          openrgb
          plymouth
          radeon
          removable-media
          virtualization

          # services
          docker
          gnome-keyring
          ntfy-subscribe
          tailscale

          # surfaces
          niri
        ];

        internal = {
          inherit displays flakeRoot;

          boot = {
            impermanence = {
              blankSnapshot = "root-blank";
              luksDevice = "enc";
            };

            kernel.cachyos.enable = true;
          };

          hardware = {
            micDenoise.inputDevice = "alsa_input.usb-046d_081b_5AAF2850-02.mono-fallback";
            networking.avahi.enable = true;

            radeon = {
              mesa = let
                backport = base: newer: let
                  byName = name: builtins.head (builtins.filter (p: (p.pname or p.name or "") == name) newer.buildInputs);
                in
                  base.overrideAttrs (old: {
                    inherit (newer) src version;

                    buildInputs =
                      builtins.filter (p: (p.pname or p.name or "") != "wayland-protocols") old.buildInputs
                      ++ [(byName "wayland-protocols")];

                    mesonFlags = map (pkgs.lib.replaceStrings [",virtio"] [""]) newer.mesonFlags;
                  });
              in {
                package = backport pkgs.mesa pkgs.unstable.mesa;
                package32 = backport pkgs.pkgsi686Linux.mesa pkgs.unstable.pkgsi686Linux.mesa;
                useUnstable = false;
              };

              ppfeaturemask = "0xfff7ffff";
            };
          };

          homelab = {
            blocky.probeAddress = ip.tailscale;
            hydroxide.probeAddress = ip.tailscale;
            ingress.proxy.dnsRecordAddresses = [ip.lan ip.tailscale];
          };

          services = {
            coolercontrol = {
              it87.mmio = true;
              web.enable = true;
            };

            openrgb.startupProfile = "Minimal";
          };
        };

        networking.hostName = "feldspar";
        programs.wayland-bongocat.inputDevices = ["/dev/input/event4"];
        system.stateVersion = "25.11";
      };

      # HOME MANAGER CONFIGURATION

      homeManager.feldspar-derethil = {
        imports = with self.modules.homeManager; [
          # apps
          ai
          chromium
          development
          firefox
          gaming
          media
          melonloader
          productivity
          social-work

          # foundation
          foundation

          # homelab
          dozzle-mcp

          # services
          remote-pull

          # surfaces
          easyeffects
          foot
          niri
        ];

        home.stateVersion = "25.05";

        internal = {
          inherit displays flakeRoot;

          gaming.mangohud = {
            coolantSensor = "/sys/class/hwmon/hwmon6/temp2_input";
            pciDevice = "0000:03:00.0";
          };

          services.remote-pull.targets = [
            {
              delete = true;
              destination = "/home/derethil/backups/monifactory";
              name = "monifactory";
              schedule = "daily";
              source = "ubuntu@129.146.48.13:/home/ubuntu/monifactory/backups/*";
            }
          ];
        };

        services.easyeffects = {
          extraPresets = {
            EdEQ = builtins.fromJSON (builtins.readFile ./easyeffects-presets/Edifier-Speakers.json);
            Pass = builtins.fromJSON (builtins.readFile ./easyeffects-presets/Passthrough.json);
          };

          preset = "EdEQ";
        };
      };
    };

    # HOST DEFINITION
    nixosConfigurations.feldspar = inputs.nixpkgs.lib.nixosSystem rec {
      modules = [
        inputs.disko.nixosModules.disko
        inputs.home-manager.nixosModules.home-manager
        self.modules.nixos.feldspar
        self.modules.nixos.home-manager
        {home-manager.users.derethil = self.modules.homeManager.feldspar-derethil;}
      ];

      pkgs = withSystem system ({pkgs, ...}: pkgs);
      system = "x86_64-linux";
    };

    # HOME MANAGER DEFINITION
    homeConfigurations."derethil@feldspar" = withSystem "x86_64-linux" ({pkgs, ...}:
      inputs.home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = {inherit inputs self;};

        modules = [
          self.modules.homeManager.feldspar-derethil
          self.modules.homeManager.home-manager
          self.modules.homeManager.user-derethil
        ];
      });
  };
}
