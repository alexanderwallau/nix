{ config, lib, pkgs, ... }:
let
  cfg = config.awallau.norish;
  backend = config.virtualisation.oci-containers.backend;
  bin = "${pkgs.${backend}}/bin/${backend}";
  containers = [ "norish" "norish-obscura" "norish-valkey" ];
  # The entrypoint drops to NORISH_UID, so postgres' peer auth over the mounted socket sees the norish user
  uid = 3478;
  ph = config.sops.placeholder;
in
{
  options.awallau.norish = {
    enable = lib.mkEnableOption "Norish recipe manager";

    domain = lib.mkOption {
      type = lib.types.str;
      default = "no.ri.sh";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 3478;
      description = "Loopback port nginx reaches Norish on";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.norish = { isSystemUser = true; group = "norish"; inherit uid; };
    users.groups.norish.gid = uid;

    services.postgresql = {
      enable = true;
      ensureDatabases = [ "norish" ];
      ensureUsers = [{ name = "norish"; ensureDBOwnership = true; }];
    };

    # norish-obscura-token: openssl rand -hex 32
    sops.secrets = { "norish-oidc-secret" = { }; "norish-obscura-token" = { }; };
    sops.templates = {
      "norish.env" = {
        content = ''
          OIDC_CLIENT_SECRET=${ph."norish-oidc-secret"}
          OBSCURA_CDP_TOKEN=${ph."norish-obscura-token"}
        '';
        restartUnits = [ "${backend}-norish.service" ];
      };
      # the browser fetches random recipe sites, it doesn't get the OIDC secret
      "norish-obscura.env" = {
        content = "OBSCURA_CDP_TOKEN=${ph."norish-obscura-token"}";
        restartUnits = [ "${backend}-norish-obscura.service" ];
      };
    };

    systemd.tmpfiles.rules = [ "d /var/lib/norish 0750 norish norish - -" ];

    # docker's default bridge has no DNS, on this one the containers find each other by name
    systemd.services = {
      norish-network.serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = pkgs.writeShellScript "norish-network" ''
          ${bin} network inspect norish >/dev/null 2>&1 || ${bin} network create norish
        '';
      };
    } // lib.genAttrs (map (n: "${backend}-${n}") containers) (n: rec {
      requires = [ "norish-network.service" ] ++ lib.optional (n == "${backend}-norish") "postgresql.target";
      after = requires;
    });

    virtualisation.oci-containers.containers = {
      norish = {
        # ponytail: pinned, bump by hand (DB migrations run on start, there is no way back)
        image = "docker.io/norishapp/norish:v0.28.0-beta";
        networks = [ "norish" ];
        ports = [ "127.0.0.1:${toString cfg.port}:3000" ];
        dependsOn = [ "norish-obscura" "norish-valkey" ];
        volumes = [
          # also holds the generated master key (.norish/master-key.json), back it up with the DB
          "/var/lib/norish:/app/uploads"
          "/run/postgresql:/run/postgresql"
        ];
        environmentFiles = [ config.sops.templates."norish.env".path ];
        environment = {
          NORISH_UID = toString uid;
          NORISH_GID = toString uid;
          TZ = "Europe/Berlin";
          AUTH_URL = "https://${cfg.domain}";
          DATABASE_URL = "postgresql://norish@localhost:${toString config.services.postgresql.settings.port}/norish?host=/run/postgresql";
          VALKEY_URL = "valkey://norish-valkey:6379";
          OBSCURA_ENDPOINT = "ws://norish-obscura:9222";
          # Synced into the DB on every start, unless overridden in the admin UI
          # With OIDC set, password login is off by default
          OIDC_NAME = "alexanderwallau.de";
          OIDC_ISSUER = "https://sso.alexanderwallau.de/realms/alexanderwallau";
          OIDC_CLIENT_ID = "norish";
          # Keycloak client roles in a flat `groups` claim: norish_admin, norish_household_<name>
          OIDC_CLAIM_MAPPING_ENABLED = "true";
          OIDC_SCOPES = "groups";
        };
      };

      norish-obscura = {
        image = "docker.io/norishapp/obscura:0.2.7-norish.1";
        networks = [ "norish" ];
        environmentFiles = [ config.sops.templates."norish-obscura.env".path ];
      };

      norish-valkey = {
        image = "docker.io/valkey/valkey:9";
        networks = [ "norish" ];
        volumes = [ "norish-valkey:/data" ];
      };
    };

    services.nginx.virtualHosts.${cfg.domain} = {
      enableACME = true;
      forceSSL = true;
      # Mealie / recipe archive imports can be large
      extraConfig = "client_max_body_size 0;";
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString cfg.port}";
        proxyWebsockets = true;
      };
    };
  };
}
