# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

# Since this is the only Hetzner-x86 machine a dedicated cloud module did not seem nessesary
{ config, pkgs, lib, ... }:

{
  imports =
    [
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./wg0.nix
      ./wg1.nix
    ];



  # top level option name
  # by using awallau.* for all our modules, we won't have any conflicts with other modules
  awallau = {
    docker.enable = true;
    gitea-runner = {
      enable = true;
      instances.alexanderwallau = {
        url = "https://git.alexanderwallau.de";
        name = "werth-1";  
      };
    };
    # enable home-manager profile
    home-manager = { enable = true; profile = "server"; };
    # set up language and timezone
    locales.enable = true;
    # enable note exporter
    metrics = { node = { enable = true; flake = true; }; };
    # enable nginx
    nginx.enable = true;
    # set up general nix stuff
    nix-common.enable = true;
    # set up ssh server
    openssh.enable = true;
    
    postgres = {
      enable = true;
      port = 5432;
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
  
  # Reduce Size
  documentation = {
    enable = false;
    doc.enable = false;
    info.enable = false;
    man.enable = false;
  };


  services.resolved.settings.Resolve.DNSOverTLS = true;

  networking = {
    nameservers = [ "192.168.69.1#sso.alexanderwallau.de" "9.9.9.9#dns.quad9.net" "149.112.112.112#dns.quad9.net" ];
    enableIPv6 = true;
    dhcpcd.IPv6rs = true;
    interfaces."enp1s0" = {
      ipv6.addresses = [ { address = "2a01:4ff:f0:99e::1"; prefixLength = 64; } ];
    };
      defaultGateway6 = {
        address = "fe80::1";
        interface = "enp1s0";
      };
    firewall = { 
      allowedTCPPorts = [ 80 443]; 
      trustedInterfaces = ["wg0" ];
      };
      # Nameserver across the atlantic may yield somewhat meh performance

    # Fallback ntp service, this one being not T-Online since us east coast xDD
    timeServers = [
      "0.us.pool.ntp.org"
      "1.us.pool.ntp.org"
      "2.us.pool.ntp.org"
    ];
    hostName = "werth";
  };
}
