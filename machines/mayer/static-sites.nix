{ config, lib, pkgs, ... }:
{
  # "randomly" define a usr here mostly for some static sites and such
  users.users.www = {
    isSystemUser = true;
    group = "www";
    shell = pkgs.bash;
    openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDp4YWwlGrXbHau6Jwgt9o5Erj04HD5z7kU7Txvttfck"
    ];
  };
  users.groups.www = { };
  systemd.tmpfiles.rules = [ "d /var/www/vis.alexanderwallau.de 0755 www nginx" ];

  services.nginx = {
    recommendedOptimisation = true;
    recommendedTlsSettings = true;
    recommendedProxySettings = true;
    virtualHosts = {
      # Uses h5ai for a nice frontend 
      # h5ai not nixed yet need to manually config php
      # More or less a giant Fileserver
      # TODO move that to copy party
      "pdok.alexanderwallau.de" = {
        addSSL = false;
        enableACME = false;
        root = "/var/www/pdok.alexanderwallau.de";
        locations."/" = {
          tryFiles = "$uri $uri/ index.php";
          index = "index.php index.html index.htm";
        };
      };
      # alexanderwallau.de a staticly generated site with hugo auto refreshed with deploy-hugo
      "alexanderwallau.de" = {
        addSSL = true;
        enableACME = true;
        root = "/var/www/alexanderwallau.de";
      };
      # statics pushed from some gtlab ci
      "vis.alexanderwallau.de" = {
        addSSL = true;
        enableACME = true;
        root = "/var/www/vis.alexanderwallau.de";
      };
      # Small "selector" for the openmensa parsers
      "om.alexanderwallau.de" = {
        addSSL = true;
        enableACME = true;
        root = "/var/www/om.alexanderwallau.de";
      };
    };
  };
}
