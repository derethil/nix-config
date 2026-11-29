{
  self,
  lib,
  inputs,
  ...
}: let
  inherit (lib) mkMerge mkOption recursiveUpdate types;
  inherit (self.lib.podman) user;

  localtime = ["/etc/localtime:/etc/localtime:ro"];

  containers = timeZone:
    mkOption {
      type = types.attrsOf (types.submodule {
        config.containerConfig = {
          environments.TZ = timeZone;
          volumes = localtime;
        };
      });
    };
in {
  flake-file.inputs.quadlet-nix.url = "github:SEIAROTg/quadlet-nix";

  flake = {
    modules = {
      nixos.quadlet = {config, ...}: {
        key = "quadlet";

        imports = [
          inputs.quadlet-nix.nixosModules.quadlet
          self.modules.nixos.podman
          self.modules.nixos.time
        ];

        options = {
          internal.homelab.containers.bindAddresses = mkOption {
            default = ["127.0.0.1"];
            description = "Host addresses for published container ports.";
            type = types.listOf types.str;
          };

          virtualisation.quadlet.containers = containers config.time.timeZone;
        };

        config = {
          home-manager.users.${user} = {
            imports = [self.modules.homeManager.quadlet];
            home.stateVersion = "25.05";
          };

          virtualisation.quadlet.enable = true;
        };
      };

      homeManager.quadlet = {
        config,
        osConfig,
        ...
      }: {
        imports = [inputs.quadlet-nix.homeManagerModules.quadlet];
        options.virtualisation.quadlet.containers = containers osConfig.time.timeZone;

        config.lib.quadlet = {
          mkQuadletPostgresPod = podName: options: let
            inherit (config.virtualisation.quadlet) pods;
          in
            recursiveUpdate
            {
              containerConfig = mkMerge [
                (self.lib.quadlet.mkHealthCheck ''pg_isready -U "$POSTGRES_USER"'' {
                  healthStartupCmd = ''pg_isready -U "$POSTGRES_USER"'';
                  healthStartupInterval = "5s";
                  healthStartupRetries = 60;
                })

                {
                  addCapabilities = [
                    "CHOWN"
                    "DAC_OVERRIDE"
                    "DAC_READ_SEARCH"
                    "FOWNER"
                    "SETGID"
                    "SETUID"
                  ];

                  dropCapabilities = ["ALL"];
                  noNewPrivileges = true;
                  pod = pods.${podName}.ref;
                  pull = "newer";
                  volumes = ["${podName}-db:/var/lib/postgresql"];
                }

                (options.containerConfig or {})
              ];

              serviceConfig.Restart = "always";
              unitConfig.Description = "${podName} postgreSQL database";
            }
            (removeAttrs options ["containerConfig"]);

          publishedPod = {
            containerPort,
            hostPort,
          }: let
            portBinding = address: let
              host =
                if lib.hasInfix ":" address
                then "[${address}]"
                else address;
            in "${host}:${toString hostPort}:${toString containerPort}";
          in {
            autoStart = true;

            podConfig = {
              exitPolicy = "continue";
              publishPorts = map portBinding osConfig.internal.homelab.containers.bindAddresses;
            };
          };
        };
      };
    };

    lib.quadlet.mkHealthCheck = cmd: overrides:
      mkMerge [
        {
          healthCmd = cmd;
          healthInterval = "10s";
          healthRetries = 3;
          healthTimeout = "5s";
          notify = "healthy";
        }
        overrides
      ];
  };
}
