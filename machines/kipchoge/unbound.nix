{ config, lib, pkgs, adblock-unbound, ... }:
with lib;
let
  adlist = adblock-unbound.packages.${pkgs.stdenv.hostPlatform.system};

  A-records = {
    "pass.telekom.de" = "109.237.176.33";
    "fritz.box" = "192.168.178.1";
    "nas.wallau" = "192.168.178.5";
    "iceportal.de" = "172.18.1.110";
    "status.alexanderwallau.de" = "192.168.69.1";
    "onlyoffice.alexanderwallau.de" = "192.168.69.2";

    "x1-yoga" = "192.168.69.100";
    "mayer" = "192.168.69.2";
    "phelps" = "192.168.69.3";

    "kipchoge.aw" = "192.168.69.1";
    "x1-yoga.aw" = "192.168.69.100";

  };

  # DoT for the wg peers reuses this cert, may or may not be smart, who knows
  certDir = config.security.acme.certs."sso.alexanderwallau.de".directory;

  dns-overwrites-config = builtins.toFile "dns-overwrites.conf" (''
    # DNS overwrites
  '' + concatStringsSep "\n"
    (mapAttrsToList (n: v: "local-data: \"${n} A ${toString v}\"") A-records));

in
{
  config = {

    networking.firewall.interfaces = {
      "wg0" = {
        allowedTCPPorts = [ 53 853 ];
        allowedUDPPorts = [ 53 ];
      };
      "wg1" = {
        allowedTCPPorts = [ 53 853 ];
        allowedUDPPorts = [ 53 ];
      };
    };

    # acme certs are group nginx
    systemd.services.unbound.serviceConfig.SupplementaryGroups = [ "nginx" ];
    # unbound reads its TLS cert only at start, a HUP reload keeps the old one
    security.acme.certs."sso.alexanderwallau.de".postRun = "systemctl --no-block restart unbound.service";

    services.unbound = {
      enable = true;
      resolveLocalQueries = false;
      settings = {

        server = {
          include = [
            "\"${dns-overwrites-config}\""
            "\"${adlist.unbound-adblockStevenBlack}\""
          ];
          interface = [
            "127.0.0.1"
            "192.168.69.1"
            "192.168.178.201"
            "192.168.69.1@853"
            "192.168.178.201@853"
            "::1"
          ];
          tls-port = 853;
          tls-service-key = "${certDir}/key.pem";
          tls-service-pem = "${certDir}/fullchain.pem";
          access-control = [
            "127.0.0.0/8 allow"
            "192.168.0.0/16 allow"
            "127.0.0.0/8 allow"
            "::1 allow"
          ];
        };

        forward-zone = [
          {
            name = "fritz.box.";
            forward-addr = [
              "192.168.178.1"
            ];
            forward-tls-upstream = "no";
          }
          {
            name = "google.*.";
            forward-addr = [
              "8.8.8.8@853#dns.google"
              "8.8.8.4@853#dns.google"
            ];
            forward-tls-upstream = "yes";
          }
          {
            name = ".";
            forward-addr = [
              "9.9.9.9@853#dns.quad9.net"
              "149.112.112.112@853#dns.quad9.net"
              "2620:fe::fe@853#dns.quad9.net"
              "2620:fe::9@853#dns.quad9.net"
            ];
            forward-tls-upstream = "yes";
          }
        ];

      };
    };
  };

}
