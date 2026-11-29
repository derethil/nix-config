{
  self,
  lib,
  ...
}: {
  flake.modules.nixos.blocky = {config, ...}: let
    inherit (lib) attrNames concatMapStringsSep concatStringsSep hasInfix head mkIf unique;
    inherit (config.internal.homelab.blocky) listenAddresses probeAddress;

    mappedHosts = attrNames (config.services.blocky.settings.customDNS.mapping or {});
  in {
    key = "blocky";

    imports = [
      self.modules.nixos.monitoring-options
      self.modules.nixos.ingress-options
    ];

    options.internal.homelab.blocky = {
      listenAddresses = lib.mkOption {
        default = config.internal.homelab.ingress.proxy.dnsRecordAddresses;
        description = "Addresses where Blocky accepts DNS queries in addition to loopback.";
        type = lib.types.nonEmptyListOf lib.types.str;
      };

      probeAddress = lib.mkOption {
        description = "Address where the monitoring service can reach Blocky for DNS queries.";
        type = lib.types.str;
      };
    };

    config = mkIf config.internal.homelab.ingress.proxy.enable {
      internal.homelab.monitoring.probes = mkIf (mappedHosts != []) {
        blocky = {
          conditions = [
            "[DNS_RCODE] == NOERROR"
            "[BODY] == any(${concatStringsSep ", " config.internal.homelab.ingress.proxy.dnsRecordAddresses})"
          ];

          dns = {
            query-name = "${head mappedHosts}.";
            query-type = "A";
          };

          group = "infrastructure";
          url = lib.mkDefault probeAddress;
        };
      };

      networking.firewall = {
        allowedTCPPorts = [53];
        allowedUDPPorts = [53];
      };

      services.blocky = {
        enable = true;

        settings = {
          # Do not map the apex (self.homelab.domain) here. It must stay
          # unmapped so blocky forwards its SOA to Cloudflare; otherwise
          # filterUnmappedTypes returns NODATA and Caddy's DNS-01 zone walk slides
          # up to the ".me" TLD and cert issuance fails. If we ever need per-host
          # tls config in Caddy, switch to a `resolvers 1.1.1.1 1.0.0.1` tls block
          # per the Caddy cloudflare plugin README instead and this constraint goes away.
          customDNS = {
            customTTL = "1h";
            filterUnmappedTypes = true;
          };

          ports.dns = concatMapStringsSep "," (
            address:
              if hasInfix ":" address
              then "[${address}]:53"
              else "${address}:53"
          ) (unique (["127.0.0.1"] ++ listenAddresses));

          upstreams.groups.default = [
            "1.0.0.1"
            "1.1.1.1"
          ];
        };
      };

      systemd.services.blocky = {
        serviceConfig.RestartSec = "2";
        startLimitIntervalSec = 0;
      };
    };
  };
}
