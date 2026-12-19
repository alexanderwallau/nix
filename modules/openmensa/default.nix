{ lib, pkgs, config, self, ... }:
with lib;
let
  cfg = config.awallau.openmensa;

  # <name> -> port. Needs a flake input "<name>-openmensa",
  # served at <name>.om.alexanderwallau.de
  parsers = {
    stwb = 3571; # Bonn
    stwsg = 3572; # Siegen
    stwe = 3573; # Essen/Duisburg
    akafoe = 3574; # Bochum
    stwwtal = 3575; # Wuppertal
  };
in
{
  imports = mapAttrsToList (n: _: self.inputs."${n}-openmensa".nixosModules.default) parsers;

  options.awallau.openmensa.enable = mkEnableOption "all openmensa parsers";

  config = mkIf cfg.enable {
    services = mapAttrs'
      (n: port: nameValuePair "${n}-openmensa" {
        enable = true;
        package = self.inputs."${n}-openmensa".packages.${pkgs.stdenv.hostPlatform.system}.default;
        inherit port;
        refreshTimes = [ "07:00" "11:00" "11:30" "12:00" "12:30" "13:00" "13:30" ];
      })
      parsers // {
      nginx.virtualHosts = mapAttrs'
        (n: port: nameValuePair "${n}.om.alexanderwallau.de" {
          forceSSL = true;
          enableACME = true;
          locations."/" = {
            proxyPass = "http://127.0.0.1:${toString port}";
            recommendedProxySettings = true;
          };
        })
        parsers;
    };
  };
}
