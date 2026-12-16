# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{
  imports =
    [
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./static-sites.nix
      ./wg0.nix
    ];

  services.qemuGuest.enable = true;
  # top level option name
  # by using awallau.* for all our modules, we won't have any conflicts with other modules
  awallau = {
    anki-sync = {
      enable = true;
      User = "awallau";
      passwordFile = "/var/src/secret/anki-sync";
      domain = "anki-sync.alexanderwallau.de";
    };
    audiobookshelf = {
      enable = true;
      port = 13378;
      domain = "audiobookshelf.alexanderwallau.de";
    };
    calibre = {
      enable = true;
      port = 13379;
      domain = "ebooks.alexanderwallau.de";
    };
    containers =
      {
        bento-pdf = {
          enable = true;
          # default port suffices
          domain = "pdf.alexanderwallau.de";
        };
        bichon = {
          enable = true;
          domain = "bichon.alexanderwallau.de";
          
        };

        rss-bridge = {
          enable = true;
          domain = "rss-bridge.alexanderwallau.de";
          port = "3134";
        };
        solidtime = {
          enable = true;
          domain = "solidtime.alexanderwallau.de";
          dataDir = "/var/lib/solidtime";
          secretFile = "/var/src/secret/solidtime";
        };
      };
      cryptpad = {
        enable = true;
        domain = "cryptpad.alexanderwallau.de";
        httpSafeOrigin = "cryptpad-sb.alexanderwallau.de";
        port = 3002;
        websocketPort = 3003;
        #adminKeys = [ "[
      };
      davis = {
        enable = true;
        domain = "calender.alexanderwallau.de";
      };
    docker.enable = true;
    # enable freshrss
    freshrss = {
      enable = true;
      defaultUser = "awallau";
      passwordFile = "/var/src/secret/freshrss";
      passwordFilePostgres = "/var/src/secret/freshrss-postgres";
      domain = "rss.alexanderwallau.de";
    };
    #enable gitea
    gitea.enable = true;
    # also run
    gitea-runner = {
      enable = true;
    instances.alexanderwallau = {
      url = "https://git.alexanderwallau.de";
      name = "mayer-1";  
    };
    };
    gitlab-runner = {
      enable = true;
      runners.gitcs = { };
    };
    # enable hedgedoc
    hedgedoc = {
      enable = true;
      domain = "md.alexanderwallau.de";
    };
    # enable home-manager profile
    home-manager = {
      enable = true;
      profile = "server";
    };
    # set up language and timezone
    locales.enable = true;
    
    mealie = {
      enable = true;
      domain = "mealie.alexanderwallau.de";
      port = 13380;
    };
    metrics = { node = { enable = true; flake = true; }; };
    nginx.enable = true;
    # set up general nix stuff
    nix-common.enable = true;
    onlyoffice = {
      enable = false;
      domain = "onlyoffice.alexanderwallau.de";
    };

    # set up paperless
    paperless = {
      enable = true;
      domain = "archive.alexanderwallau.de";
    };
    # set up pokecardmaker
    pokecardmaker = {
      enable = false;
      domain = "pcm.alexanderwallau.de";
    };

    # set up ssh server
    openssh.enable = true;
    
    postgres = {
      enable = true;
      port = 5432;
    };
    stwb-openmensa = {
      enable = true;
      domain = "openmensa.alexanderwallau.de";
      port = 3571;
      # The default is set exactly how I want it so no point in changing 
      # refreshTimes = ...
    };
    # enables users which got moved into a seperate file
    user = {
      awallau.enable = true;
      root.enable = true;
    };
    # zsh as default shell for all users
    zsh.enable = true;
  };

  # Build arm images
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # lol

  networking = {
    enableIPv6 = true;
    dhcpcd.IPv6rs = true;
    interfaces.ens3 = {
      ipv6.addresses = [{ address = "2a0a:4cc0:c0:d895::"; prefixLength = 64; }];
    };

    defaultGateway6 = {
      address = "fe80::1";
      interface = "ens3";
    };

    firewall = { 
      allowedTCPPorts = [ 80 443 ]; 
      # Means wg0 is completly open which in this case is fine 
      trustedInterfaces = ["wg0" "docker0" ];
      };
    nameservers = [ "192.168.69.1" "1.1.1.1" ];

    # Fallback ntp service, this one being T-Online
    timeServers = [
      "ptbtime1.ptb.de"
      "ptbtime2.ptb.de"
      "ptbtime3.ptb.de"
    ];
    
    hostName = "mayer";
  };




}
