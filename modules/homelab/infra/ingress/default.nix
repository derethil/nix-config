{
  self,
  lib,
  ...
}: {
  flake.modules.nixos.ingress = {config, ...}: let
    inherit (lib) concatMapStringsSep concatStringsSep count filter hasInfix mkMerge optionalString replaceStrings unique;

    cfg = config.internal.homelab;

    routesFor = address: services:
      map (service: service // {inherit address;}) (lib.attrValues services);

    remoteSources = lib.attrValues cfg.ingress.proxy.remoteSources;

    routes =
      # Local services on this host
      routesFor "127.0.0.1" cfg.ingress.services
      # Remote services
      ++ lib.concatMap (source: routesFor source.upstreamAddress source.services) remoteSources;

    anyProtected = lib.any (service: service.auth.forwardAuth.enable) routes;
    auth = cfg.ingress.auth.forwardAuth;

    usedHostnames = map (service: service.fqdn) routes;
    duplicateHostnames = unique (filter (host: count (other: other == host) usedHostnames > 1) usedHostnames);

    jwtBearerServices = filter (service: service.auth.jwtBearer.enable) routes;
    jwtBearerWithoutForwardAuth = filter (service: !service.auth.forwardAuth.enable) jwtBearerServices;
    jwtBearerMissingAudience = filter (service: service.auth.jwtBearer.audience == null) jwtBearerServices;
  in {
    key = "ingress";

    imports = [
      self.modules.nixos.blocky
      self.modules.nixos.caddy
      self.modules.nixos.ingress-options
      self.modules.nixos.oauth2-proxy
    ];

    config = let
      publishService = service: let
        host = service.fqdn;
        jwtBearer = service.auth.jwtBearer;
        forwardAuth = service.auth.forwardAuth;
        proxyAddress =
          if hasInfix ":" service.address
          then "[${service.address}]"
          else service.address;

        upstream = "${proxyAddress}:${toString service.hostPort}";

        defaultProxy = ''
          reverse_proxy ${upstream} {
            header_up X-Real-IP {remote_host}
          }
        '';

        jwtBearerBlock = optionalString jwtBearer.enable ''
          @jwtBearer header ${jwtBearer.header} *
          route @jwtBearer {
            jwtauth {
              jwk_url ${cfg.oidc.issuerUrl}/.well-known/jwks.json
              issuer_whitelist ${cfg.oidc.issuerUrl}
              audience_whitelist ${jwtBearer.audience}
              from_header ${jwtBearer.header}
            }

            ${defaultProxy}
          }
        '';

        forwardAuthBlock = optionalString (forwardAuth.enable && auth != null) ''
          forward_auth ${auth.endpoint} {
            uri ${auth.uri}
            header_up X-Real-IP {remote_host}
            ${optionalString (auth.copyHeaders != []) "copy_headers ${concatStringsSep " " auth.copyHeaders}"}

            @unauthenticated status 401
            handle_response @unauthenticated {
              redir * ${auth.signInUrl}?rd={scheme}://{host}{uri}
            }
          }
        '';
      in {
        blocky.settings = {
          customDNS.mapping.${host} = concatStringsSep "," cfg.ingress.proxy.dnsRecordAddresses;
        };

        # Wrap in route to preserve order of the blocks
        caddy.virtualHosts.${host}.extraConfig = ''
          route {
            ${jwtBearerBlock}
            ${forwardAuthBlock}
            ${defaultProxy}
          }

          ${replaceStrings ["@upstream@"] [upstream] service.caddy.extraConfig}
        '';
      };
    in
      lib.mkIf cfg.ingress.proxy.enable {
        services = mkMerge ([{oauth2-proxy.enable = lib.mkIf anyProtected true;}] ++ map publishService routes);

        assertions = [
          {
            assertion = duplicateHostnames == [];
            message = "internal.homelab.ingress: public hostnames must be unique across hosts and services; reused: ${concatStringsSep ", " duplicateHostnames}";
          }
          {
            assertion = lib.allUnique (map (route: {inherit (route) address hostPort;}) routes);
            message = "Each ingress service on the same upstream address must use a distinct hostPort.";
          }
          {
            assertion = anyProtected -> (auth != null);
            message = "internal.homelab.ingress: a service sets auth.forwardAuth.enable but no ingress.auth.forwardAuth provider is configured; import an auth provider (e.g. self.modules.nixos.oauth2-proxy).";
          }
          {
            assertion = (jwtBearerServices != []) -> (cfg.oidc != null);
            message = "internal.homelab.ingress: a service sets auth.jwtBearer.enable but no OIDC provider is configured; import an identity provider (e.g. self.modules.nixos.pocket-id).";
          }
          {
            assertion = jwtBearerWithoutForwardAuth == [];
            message = "internal.homelab.ingress: auth.jwtBearer.enable requires auth.forwardAuth.enable to also be set, otherwise requests without a bearer token bypass authentication entirely; affected: ${concatMapStringsSep ", " (service: service.subdomain) jwtBearerWithoutForwardAuth}";
          }
          {
            assertion = jwtBearerMissingAudience == [];
            message = "internal.homelab.ingress: auth.jwtBearer.enable requires auth.jwtBearer.audience to be set; affected: ${concatMapStringsSep ", " (service: service.subdomain) jwtBearerMissingAudience}";
          }
        ];
      };
  };
}
