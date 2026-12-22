{ lib, config, ... }:
let
  cfg = config.awallau.privatebin;
in
{
  options.awallau.privatebin = {
    enable = lib.mkEnableOption "PrivateBin pastebin";
    domain = lib.mkOption {
      type = lib.types.str;
      example = "bin.example.com";
      description = "Domain PrivateBin is served at.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.privatebin = {
      enable = true;
      enableNginx = true;
      virtualHost = cfg.domain;
    };

    services.nginx.virtualHosts.${cfg.domain} = {
      enableACME = true;
      forceSSL = true;
      locations."~ \\.php$".extraConfig = ''
        fastcgi_param HTTP_X_FORWARDED_FOR $remote_addr;
      '';
    };
  };
}
