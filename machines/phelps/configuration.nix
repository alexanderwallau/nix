# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{
  imports =
    [
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./wg0.nix
    ];

  # top level option name
  # by using awallau.* for all our modules, we won't have any conflicts with other modules
  awallau = {
    docker.enable = true;
    #gitlab runner 1
    gitlab-runner = {
      enable = false;
    };

    gitea-runner = {
      enable = true;
    instances.alexanderwallau = {
      url = "https://git.alexanderwallau.de";
      name = "phelps-1";  
    };
    };
    # enable home-manager profile
    home-manager = { enable = true; profile = "server"; };
    # set up language and timezone    
    locales.enable = true;
    # enable node exporter
    metrics = { node = { enable = true; flake = true; }; };
    # enable nginx
    nginx.enable = true;
    # set up general nix stuff
    nix-common.enable = true;
    # set up ssh server
    openssh.enable = true;
    # enables users which got moved into a seperate file
    user = {
      awallau.enable = true;
      root.enable = true;
    };
    uptime-kuma = {
      enable = true;
      domain = "status.ubo.awll.de";
    };
    # zsh as default shell for all users
    zsh.enable = true;
  };


  documentation = {
    enable = false;
    doc.enable = false;
    info.enable = false;
    man.enable = false;
  };

  services.resolved.settings.Resolve.DNSOverTLS = true;

  networking = {
    nameservers = [ "192.168.69.1#sso.alexanderwallau.de" "9.9.9.9#dns.quad9.net" "149.112.112.112#dns.quad9.net" ];
    firewall = {
      allowedTCPPorts = [ 443 80 ];
      trustedInterfaces = [ "wg0" ];
    };
    timeServers = [
      "ptbtime1.ptb.de"
      "ptbtime2.ptb.de"
      "ptbtime3.ptb.de"
    ];
    hostName = "phelps";
  };
}
