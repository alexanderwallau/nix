{ lib, pkgs, config, ... }:
with lib;
let cfg = config.awallau.monitoring.grafana;
in
{

  options.awallau.monitoring.grafana = {

    enable = mkEnableOption "Grafana dashboard";

    nginx = mkEnableOption "enable nginx for grafana";

    domain = mkOption {
      type = types.str;
      default = "status.alexanderwallau.de";
      example = "dashboards.myhost.com";
      description = "Domain for grafana";
    };

  };

  config = mkIf cfg.enable {

    # No need to support plain HTTP, forcing TLS for all vhosts. Certificates
    # provided by Let's Encrypt via ACME. Generation and renewal is automatic
    # if DNS is set up correctly for the (sub-)domains.
    services.nginx.virtualHosts = mkIf cfg.nginx {

      # Graphana
      "${cfg.domain}" = {
        forceSSL = true;
        enableACME = true;
        extraConfig = ''
          allow 192.168.69.0/24;
          deny all;
        '';
        locations."/" = { proxyPass = "http://127.0.0.1:9005"; };
      };

    };

    sops.secrets = genAttrs [ "grafana-oidc-secret" "grafana-secret-key" ] (_: {
      owner = "grafana";
      restartUnits = [ "grafana.service" ];
    });

    services.postgresql = {
      enable = true;
      ensureDatabases = [ "grafana" ];
      ensureUsers = [{ name = "grafana"; ensureDBOwnership = true; }];
    };

    systemd.services.grafana.requires = [ "postgresql.target" ];

    # Graphana fronend
    services.grafana = {
      enable = true;

      settings = {
        server = {
          http_port = 9005;
          http_addr = "127.0.0.1";
          domain = cfg.domain;
          root_url = "https://${cfg.domain}";
        };
        # encrypts datasource passwords etc.
        security.secret_key = "$__file{${config.sops.secrets."grafana-secret-key".path}}";

        database = {
          type = "postgres";
          host = "/run/postgresql";
          name = "grafana";
          user = "grafana";
        };

        "auth.generic_oauth" = let
          realm = "https://sso.alexanderwallau.de/realms/alexanderwallau/protocol/openid-connect";
        in {
          enabled = true;
          name = "Keycloak";
          allow_sign_up = true;
          client_id = "grafana";
          client_secret = "$__file{${config.sops.secrets."grafana-oidc-secret".path}}";
          scopes = "openid email profile";
          auth_url = "${realm}/auth";
          token_url = "${realm}/token";
          api_url = "${realm}/userinfo";
          use_pkce = true;
          use_refresh_token = true;
          email_attribute_path = "email";
          login_attribute_path = "preferred_username";
          name_attribute_path = "name";
          # client roles "admin"/"editor" on the grafana client, mapped into a flat "roles" claim
          role_attribute_path = "contains(roles[*], 'admin') && 'GrafanaAdmin' || contains(roles[*], 'editor') && 'Editor' || 'Viewer'";
          allow_assign_grafana_admin = true;
          signout_redirect_url = "${realm}/logout?client_id=grafana&post_logout_redirect_uri=https%3A%2F%2F${cfg.domain}%2Flogin";
        };
      };

      # Provisioning dashboards and datasources declaratively by
      # setting `dashboards` or `datasources` to a list is not supported
      # anymore. Use `services.grafana.provision.datasources.settings.datasources`
      # (or `services.grafana.provision.dashboards.settings.providers`) instead.
      provision.datasources = {
        settings.datasources =
          [
            {
              name = "Prometheus localhost";
              url = "http://localhost:9090";
              type = "prometheus";
              isDefault = true;
            }
          ];
      };
    };

  };
}
