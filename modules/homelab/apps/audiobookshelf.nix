{self, ...}: let
  subdomain = "audio";
  hostPort = 20100;

  appImage = "ghcr.io/advplyr/audiobookshelf";
  appVersion = "2.38.0";
  appDigest = "sha256:60064c23f32fd9099fd39e82c5132c51701d1221135bbca04cd099b589e1edc3";

  inherit (self.lib.podman) svc volume;
in {
  flake.modules = self.factory.container-app {
    name = "audiobookshelf";

    nixos = {
      imports = [
        self.modules.nixos.monitoring-options
        self.modules.nixos.ingress
        self.modules.nixos.quadlet
        self.modules.nixos.restic
      ];

      internal.homelab = {
        backups.audiobookshelf = {
          databases.sqlite = [
            {
              name = "audiobookshelf";
              path = "${volume "audiobookshelf-config"}/absdatabase.sqlite";
            }
          ];

          files = {
            exclude = map (f: "${volume "audiobookshelf-config"}/${f}") [
              "absdatabase.sqlite"
              "absdatabase.sqlite-shm"
              "absdatabase.sqlite-wal"
            ];

            paths = map volume [
              "audiobookshelf-audiobooks"
              "audiobookshelf-config"
              "audiobookshelf-metadata"
              "audiobookshelf-podcasts"
            ];
          };

          restore.services = {
            afterRestore = map svc ["audiobookshelf-web"];
            afterSync = map svc ["audiobookshelf-pod"];
            stop = map svc ["audiobookshelf-web" "audiobookshelf-pod"];
          };
        };

        ingress.services.audiobookshelf = {
          inherit hostPort subdomain;
        };

        monitoring.probes.audiobookshelf = {};
      };
    };

    quadlet = {
      config,
      osConfig,
      ...
    }: let
      inherit (config.virtualisation.quadlet) pods;
    in {
      containers.audiobookshelf-web = {
        containerConfig = {
          addCapabilities = [
            "CHOWN"
            "DAC_OVERRIDE"
            "FOWNER"
            "NET_BIND_SERVICE"
            "SETGID"
            "SETUID"
          ];

          dropCapabilities = ["ALL"];
          image = "${appImage}:${appVersion}@${appDigest}";
          noNewPrivileges = true;
          pod = pods.audiobookshelf.ref;
          pull = "newer";

          volumes = [
            "audiobookshelf-audiobooks:/audiobooks"
            "audiobookshelf-podcasts:/podcasts"
            "audiobookshelf-config:/config"
            "audiobookshelf-metadata:/metadata"
          ];
        };

        serviceConfig.Restart = "always";
        unitConfig.Description = "Audiobookshelf Audiobook & Podcast Server";
      };

      pods.audiobookshelf = self.lib.quadlet.publishedPod {
        inherit hostPort;
        inherit (osConfig.internal.homelab.containers) bindAddresses;
        containerPort = 80;
      };

      volumes = {
        audiobookshelf-audiobooks = {};
        audiobookshelf-config = {};
        audiobookshelf-metadata = {};
        audiobookshelf-podcasts = {};
      };
    };
  };
}
