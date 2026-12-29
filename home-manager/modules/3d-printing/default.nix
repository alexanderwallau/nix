{ lib, pkgs, config, ... }:
with lib;
let cfg = config.awallau.programs."3d-printing";
in
{
  # firewall and udev are not that hm specific and live for now in the machine config
  options.awallau.programs."3d-printing".enable = mkEnableOption "3d printing and electronics tooling";

  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      freecad
      kicad
      orca-slicer
     # platformio
      stlink
    ];
  };
}
