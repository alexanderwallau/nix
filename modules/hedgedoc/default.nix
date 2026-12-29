{ config, system-config, pkgs, lib, ... }:
with lib;
let cfg = config.awallau.hedgedoc;
in {
  options.awallau.hedgedoc = {
    enable = mkEnableOption "activate hedgedoc";

    domain = mkOption {
      type = types.str;
      default = "hed.ge.doc";
      description = "Domain name for hedgedoc";
    };
  };
  config = mkIf cfg.enable {

    sops.secrets."hedgedoc-oidc-secret" = { };
    # the module envsubsts $OIDC_SECRET into the config from this file (read by systemd as root)
    sops.templates."hedgedoc.env" = {
      content = "OIDC_SECRET=${config.sops.placeholder."hedgedoc-oidc-secret"}";
      restartUnits = [ "hedgedoc.service" ];
    };
    
    services = {
      hedgedoc = {
        enable = true;
        environmentFile = config.sops.templates."hedgedoc.env".path;
        settings = {
          domain = "${cfg.domain}";
          host = "127.0.0.1";
          port = 3400;

          protocolUseSSL = true;
          useSSL = false;

          allowGravatar = false;
          allowAnonymous = false;
          allowAnonymousEdits = true;
          allowAnonymousUploads = true;
          allowFreeUrl = true;
          requireFreeURLAuthentication = true;
          allowPDFExport = true;
          defaultPermissions = "limited";
          sessionLife = 3 * 24 * 60 * 60 * 1000; # 3d

          externalLinkWarning = false; # WE trust our links
          

          db = {
          dialect = "postgres";
          host = "/run/postgresql/";
          };
        # Fun with Auth 
        email = false;
        oauth2 = {
          baseUrl = "https://sso.alexanderwallau.de";
          providerName = "alexanderwallau.de";
          clientID = "hedgedoc";
          # This gets replacesd at runtime or so
          clientSecret = "$OIDC_SECRET";
          scope = "openid email profile";
          # Or to be fail reading the keycloak docs and taking -2 intelligent guesses
          userProfileURL = "https://sso.alexanderwallau.de/realms/alexanderwallau/protocol/openid-connect/userinfo";
          tokenURL = "https://sso.alexanderwallau.de/realms/alexanderwallau/protocol/openid-connect/token";
          authorizationURL = "https://sso.alexanderwallau.de/realms/alexanderwallau/protocol/openid-connect/auth";
          userProfileUsernameAttr = "preferred_username";
          userProfileDisplayNameAttr = "name";
          userProfileEmailAttr = "email";
        };

        };
      };
      nginx.virtualHosts."${cfg.domain}" = {
        enableACME = true;
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:3400";
          proxyWebsockets = true;
        };
        locations."/robots.txt" = {
            extraConfig = ''
              add_header  Content-Type  text/plain;
              return 200 "User-agent: *\nDisallow: /\n";
            '';
          };

      };
      # Move to postgres
      postgresql = {
      ensureUsers = [
        {
          name = "hedgedoc";
          ensureDBOwnership = true;
        }
      ];
      ensureDatabases = [ "hedgedoc" ];
    };
  };
};
}