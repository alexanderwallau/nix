{ config
, lib
, pkgs
, ...
}:
let
  cfg = config.awallau.garage;
  settings = config.services.garage.settings;

  ports = {
    s3 = 3900;
    rpc = 3901;
    admin = 3903;
  };

  local = port: "127.0.0.1:${toString port}";
in
{
  options.awallau.garage = {
    enable = lib.mkEnableOption "Garage S3 storage (single node)";

    domain = lib.mkOption {
      type = lib.types.str;
      example = "s3.example.com";
      description = "Public domain of the S3 API (path-style buckets).";
    };

    adminDomain = lib.mkOption {
      type = lib.types.str;
      example = "garage.example.com";
      description = "Domain of the Garage Web Admin, with the admin API proxied under /v2/.";
    };
  };
  config = lib.mkIf cfg.enable {
    # sops secret must be an env-file with (each `openssl rand -hex 32`):
    #   GARAGE_RPC_SECRET=...
    #   GARAGE_ADMIN_TOKEN=...
    #   GARAGE_METRICS_TOKEN=...
    sops.secrets."garage".restartUnits = [ "garage.service" ];

    services.garage = {
      enable = true;
      # Since this is a new instance we can safely use the newest version
      package = pkgs.garage_3;

      environmentFile = config.sops.secrets."garage".path;

      settings = {
        replication_factor = 1;
        metadata_auto_snapshot_interval = "6h";

        rpc_bind_addr = local ports.rpc;
        rpc_public_addr = local ports.rpc;

        # Deliberately no s3_web section: only the S3 API is exposed.
        s3_api = {
          api_bind_addr = local ports.s3;
          s3_region = "eu-central-1";
        };

        admin = {
          api_bind_addr = local ports.admin;
          metrics_require_token = true;
        };
      };
    };

    # Static user instead of the default DynamicUser, so data dirs outside /var/lib work.
    users.users.garage = {
      isSystemUser = true;
      group = "garage";
    };
    users.groups.garage = { };

    systemd.tmpfiles.rules = map (dir: "d ${dir} 0750 garage garage - -") (
      [ settings.metadata_dir ] ++ map (d: d.path or d) (lib.toList settings.data_dir)
    );

    systemd.services.garage.serviceConfig = {
      DynamicUser = false;
      User = "garage";
      Group = "garage";
      UMask = "0077";
      ProtectSystem = "strict";
    };

    awallau.nginx.enable = lib.mkDefault true;

    services.nginx.virtualHosts = {
      ${cfg.domain} = {
        enableACME = true;
        forceSSL = true;
        extraConfig = ''
          client_max_body_size 0;
          ignore_invalid_headers off;
        '';
        locations."/" = {
          proxyPass = "http://${local ports.s3}";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Connection "";
            proxy_request_buffering off;
            proxy_buffering off;
            proxy_read_timeout 300s;
            proxy_send_timeout 300s;
            chunked_transfer_encoding off;
          '';
        };
      };

      ${cfg.adminDomain} = {
        enableACME = true;
        forceSSL = true;
        locations."/" = {
          root = pkgs.garage-webadmin;
          tryFiles = "$uri $uri/ /index.html";
        };
        # /metrics is not proxied.
        locations."/v2/".proxyPass = "http://${local ports.admin}";
      };
    };
  };
}
