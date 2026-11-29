{self, ...}: let
  appImage = "lscr.io/linuxserver/sabnzbd";
  appVersion = "5.1.3";
  appDigest = "sha256:d225bbab93f54784c115a3b1d89711e469b1969c9f32aa6ebb11fb03b5804431";

  subdomain = "index.sabnzbd";
  port = "20090";
  internalPort = "8080";

  puid = "1000";
  pgid = "1000";

  inherit (self.lib.podman) svc volume;
in {
  flake.modules = self.factory.container-app {
    name = "sabnzbd";

    nixos = {
      imports = [
        self.modules.nixos.arr-network
        self.modules.nixos.monitoring-options
        self.modules.nixos.ingress
        self.modules.nixos.quadlet
        self.modules.nixos.restic
      ];

      internal.homelab = {
        backups.sabnzbd = {
          files.paths = map volume ["sabnzbd-config"];

          restore.services = {
            afterRestore = map svc ["sabnzbd-web"];
            afterSync = map svc ["sabnzbd-pod"];
            stop = map svc ["sabnzbd-web" "sabnzbd-pod"];
          };
        };

        ingress.sabnzbd = {
          inherit port subdomain;
          caddy.forwardAuth.enable = true;
        };

        monitoring.probes.sabnzbd = {};
      };
    };

    quadlet = {config, ...}: let
      inherit (config.virtualisation.quadlet) networks pods;
    in {
      containers.sabnzbd-web = {
        containerConfig = {
          addCapabilities = [
            "CHOWN"
            "DAC_OVERRIDE"
            "FOWNER"
            "SETGID"
            "SETUID"
          ];

          dropCapabilities = ["ALL"];

          environments = {
            PGID = pgid;
            PUID = puid;
          };

          image = "${appImage}:${appVersion}@${appDigest}";
          noNewPrivileges = true;
          pod = pods.sabnzbd.ref;
          pull = "newer";

          volumes = [
            "sabnzbd-config:/config"
            "sabnzbd-downloads:/downloads"
            "sabnzbd-incomplete:/incomplete-downloads"
          ];
        };

        serviceConfig.Restart = "always";
        unitConfig.Description = "SABnzbd Usenet Downloader";
      };

      pods.sabnzbd = self.lib.quadlet.mkQuadletPod' port internalPort {
        podConfig.networks = [networks.arr.ref];
      };

      volumes = {
        sabnzbd-config = {};
        sabnzbd-downloads = {};
        sabnzbd-incomplete = {};
      };
    };
  };
}
