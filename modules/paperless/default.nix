{ config, lib, ... }:
let
  cfg = config.awallau.paperless;

  oidcProvider = builtins.toJSON {
    openid_connect.APPS = [
      {
        provider_id = "keycloak";
        name = "AlexanderWallau.de";
        client_id = "paperless";
        # secret = config.sops.placeholder."paperless-oidc-client-secret";
        settings = {
          server_url = "https://sso.alexanderwallau.de/realms/alexanderwallau/.well-known/openid-configuration";
          token_auth_method = "client_secret_basic";
        };
      }
    ];
  };
in
{
  options.awallau.paperless = {
    enable = lib.mkEnableOption "Paperless-ngx document management";

    domain = lib.mkOption {
      type = lib.types.str;
      example = "paperless.example.com";
      description = "Domain under which Paperless-ngx is available";
    };

  };

  config = lib.mkIf cfg.enable {
    # Add this key to secrets/secrets.yaml. It must match the confidential
    # Keycloak client configured for the callback URL:
    # https://<domain>/accounts/oidc/<providerId>/login/callback/
    sops.secrets."paperless-oidc-client-secret" = { };

    # PAPERLESS_SOCIALACCOUNT_PROVIDERS contains the client secret, so render
    sops.templates."paperless.env" = {
      owner = config.services.paperless.user;
      content = ''
        PAPERLESS_SOCIALACCOUNT_PROVIDERS=${lib.escapeShellArg oidcProvider}
      '';
      restartUnits = [
        "paperless-consumer.service"
        "paperless-scheduler.service"
        "paperless-task-queue.service"
        "paperless-web.service"
      ];
    };

    services.paperless = {
      enable = true;
      dataDir = "/var/lib/paperless";
      passwordFile = "/var/src/secret/paperless";

      domain = cfg.domain;
      configureNginx = true;
      environmentFile = config.sops.templates."paperless.env".path;

      settings = {
        PAPERLESS_ADMIN_USER = "awallau";
        PAPERLESS_OCR_LANGUAGE = "deu+eng";
        PAPERLESS_OCR_USER_ARGS = {
          optimize = 1;
          pdfa_image_compression = "lossless";
        };

        PAPERLESS_APPS = "allauth.socialaccount.providers.openid_connect";
        PAPERLESS_ACCOUNT_ALLOW_SIGNUPS = false;
        PAPERLESS_SOCIALACCOUNT_ALLOW_SIGNUPS = true;
        PAPERLESS_SOCIAL_AUTO_SIGNUP = true;
        PAPERLESS_DISABLE_REGULAR_LOGIN = true;
        PAPERLESS_REDIRECT_LOGIN_TO_SSO = true;
      };
    };

    services.nginx = {
      enable = true;
      recommendedOptimisation = true;
      recommendedTlsSettings = true;
      recommendedProxySettings = true;
      virtualHosts.${cfg.domain} = {
        enableACME = true;
        # Allow uploads of any size.
        extraConfig = ''
          client_max_body_size 0;
        '';
      };
    };
  };
}
