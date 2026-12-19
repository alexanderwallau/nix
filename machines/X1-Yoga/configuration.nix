# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{ config, pkgs, ... }:

{
  imports =
    [
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];


  # top level option name
  # by using awallau.* for all our modules, we won't have any conflicts with other modules
  awallau = {
    # enables the docker module
    docker.enable = true;
    # enable home-manager profile
    home-manager.enable = true;
    # enable kde & xserver
    kde.enable = true;
    metrics = { node = { enable = true; flake = true; }; };
    # set up general nix stuff
    nix-common.enable = true;
    # set up language and timezone    
    locales.enable = true;
    #logitech special functions for MX Master 3S
    #surrently broken
    #logiops.enable = true;
    # DNS server on localhost
    unbound.enable = true;
    # set up ssh server
    openssh.enable = true;
    # priniting
    printing.enable = true;
    # enables users which got moved into a seperate file
    user = {
      awallau.enable = true;
      root.enable = true;
    };
    yubikey.enable = true;
    # Need Bluetooth
    bluetooth.enable = true;
    # Sound maybe
    sound.enable = true;
    # zsh as default shell for all users
    zsh.enable = true;
  };

  # install packages system wide
  environment.systemPackages = with pkgs;
    [
      _1password-gui
      anki
      bolt
      fprintd
      musescore
      texlive.combined.scheme-full
      virt-manager
      zoom-us
#     zotero # The day this is not broken does not exist
    ];
  # Virtualisation
  virtualisation = {
    vmware.host = {
      enable = true;
    };
  };

  # 3d printing & electronics (packages via home-manager)
  home-manager.users.awallau.awallau.programs."3d-printing".enable = true;
  # stlink/openocd permissions for flashing (esp32-c3 etc.)
  services.udev.packages = [ pkgs.stlink pkgs.openocd ];

  # Onedrive
  services.onedrive.enable = true;

  # Steam
  programs.steam = { enable = true; };
  #build arm64 packages
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # Because Lenovo Thermal design choices
  # services.throttled.enable = true;

  # Define hostname.
  networking = {
    hostName = "X1-Yoga";
    # Monitoring
    firewall.interfaces."Kipchoge".allowedTCPPorts = [ 9100 ];
    # orca-slicer LAN printer discovery/connection
    firewall.allowedTCPPorts = [ 322 1880 2021 4711 6000 8883 ];
    firewall.allowedUDPPorts = [ 1880 2021 5353 6000 ];
    # Fallback ntp service, this one being T-Online
    timeServers = [
      "ptbtime1.ptb.de"
      "ptbtime2.ptb.de"
      "ptbtime3.ptb.de"
    ];

  };
}

