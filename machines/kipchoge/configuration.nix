# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, lib, inputs, ... }:

{
  imports =
    [
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./disko.nix
      ./wg0.nix
      ./wg1.nix
      ./unbound.nix

      inputs.shelly-exporter.nixosModules.default
    ];



  # top level option name
  # by using awallau.* for all our modules, we won't have any conflicts with other modules
  awallau = {
    changedetection-io = {
      enable = true;
      domain = "change.alexanderwallau.de";
      port = 8567;
      chromePort = 8568;
      # This server has 12 Gigs of Ram and uses typically not that much
      maxMemory = "4G";
    };
    containers = {
      chartdb = {
        enable = true;
        domain = "db-manager.alexanderwallau.de";
      };
      librespeed = {
        enable = true;
        domain = "speedtest.alexanderwallau.de";
        title = "I am Speed";
      };
    };
    docker.enable = true;
    # garage for s3
    garage = {
      enable = true;
      domain = "s3.alexanderwallau.de";
      adminDomain = "garage.s3.alexanderwallau.de";
      };
    gotify = {
      enable = true;
      domain = "ntfy.alexanderwallau.de";
    };
    # enable home-manager profile
    home-manager = { enable = true; profile = "server"; };

    keycloak = {
      enable = true;
      domain = "sso.alexanderwallau.de";
    };
    # set up language and timezone
    locales.enable = true;
    metrics = {
      node = {
        enable = true;
        flake = true;
        configure-prometheus = true;
        targets = [
          "kipchoge:9100"
          "mayer:9100"
          "phelps:9100"
          "x1-yoga:9100"

         # "192.168.178.3:9100"
         # "192.168.178.4:9100"
          "192.168.178.9:9100"
        ];
      };
      blackbox = {
        enable = true;
        configure-prometheus = true;
        blackboxPingTargets = [
          "192.168.178.1"
        ];
        targets = [
          "https://cache.lounge.rocks/nix-cache/nix-cache-info"
          "https://build.lounge.rocks"
          "https://git.alexanderwallau.de"
          "https://alexanderwallau.de"
          "https://db.alexanderwallau.de"
          "https://mail.alexanderwallau.de"
          "https://s3.alexanderwallau.de"
          "https://archive.alexanderwallau.de"
          "https://git.alexanderwallau.de"
          "https://md.alexanderwallau.de"
          "https://minio.s3.alexanderwallau.de"
          "https://netbox.alexanderwallau.de"
          "https://pay.alexanderwallau.de"
          "https://speedtest.alexanderwallau.de"
          "https://status.alexanderwallau.de"
        ];
      };
      nginx = {
        enable = true;
        configure-prometheus = true;
      };

      wireguard = {
        enable = true;
        configure-prometheus = true;
        listenAddress = "192.168.69.1";
      };
    };
    monitoring = {
      grafana = {
        enable = true;
        nginx = true;
      };
      prometheus.enable = false;
    };
    nginx.enable = true;
    # set up general nix stuff
    nix-common.enable = true;
    # set up ssh server
    openssh.enable = true;
    # enables users which got moved into a seperate file
    podman.enable = true;
    postgres = {
      enable = true;
      port = 5432;
    };
    user = {
      awallau.enable = true;
      root.enable = true;
    };
    # zsh as default shell for all users
    zsh.enable = true;
  };

  services.shelly-exporter = {
    enable = true;
    port = "8080";
    listen = "localhost";
    user = "shelly-exporter";
    group = "shelly-exporter";

    configure-prometheus = true;

    targets = [
      "http://192.168.178.70"
      "http://192.168.178.71"
      "http://192.168.178.75"
      "http://192.168.178.76"
    ];
  };

  services.resolved.settings.Resolve.DNSOverTLS = true;

  networking = {
    nameservers = [ "192.168.69.1#sso.alexanderwallau.de" "9.9.9.9#dns.quad9.net" "149.112.112.112#dns.quad9.net" ];
    enableIPv6 = true;
    interfaces.ens3 = {
      ipv6.addresses = [{ address = "2a03:4000:5a:ae5:d4a1:17ff:fe77:68e3"; 
      prefixLength = 128; }];
    };

    defaultGateway6 = {
      address = "fe80::1";
      interface = "ens3";
    };

    firewall.trustedInterfaces = ["wg0" "wg1" ];
    # Fallback ntp service, this one being T-Online
    timeServers = [
      "ptbtime1.ptb.de"
      "ptbtime2.ptb.de"
      "ptbtime3.ptb.de"
    ];
    hostName = "kipchoge";
  };
}
