# Adds "DFN" as a pseudo country matching the DFN (German research network) ranges in ./dfn_cidrs.txt
{ config
, lib
, pkgs
, ...
}:
let
  cfg = config.awallau.geo-ip;
  enabledVhosts = builtins.filter (vhost: vhost.value.enableGeoIP) (
    lib.attrsToList config.services.nginx.virtualHosts
  );
  enabledLocations = builtins.concatMap
    (
      vhost: builtins.filter (loc: loc.value.enableGeoIP) (lib.attrsToList vhost.value.locations)
    )
    (lib.attrsToList config.services.nginx.virtualHosts);
  enable =
    (!cfg.forceDisable)
    # auto-enable when at least one vhost or location has the option set
    && ((builtins.length enabledVhosts) != 0 || (builtins.length enabledLocations) != 0);

  mkAclName = countries: lib.toLower (lib.concatStringsSep "_" countries);

  acls = map
    (countries: {
      name = mkAclName countries;
      inherit countries;
    })
    (lib.unique (
      (map (vhost: vhost.value.geoIpCountries) enabledVhosts)
      ++ (map (loc: loc.value.geoIpCountries) enabledLocations)
    ));

  # "<acl>:<country> 0;" for every allowed country of every acl
  aclEntries = lib.concatMapStrings
    (acl: ''
      # Profile: ${acl.name}
      ${lib.concatMapStrings (country: "${acl.name}:${country} 0;\n") acl.countries}
    '')
    acls;

  defaultCountries = [
    "AT"
    "AU"
    "BE"
    "DE"
    "DK"
    "ES"
    "GB"
    "IT"
    "LU"
    "NL"
  ];

  # shared between vhosts and locations
  geoOptions = {
    enableGeoIP = lib.mkEnableOption "geo-ip blocking";
    geoIpCountries = lib.mkOption {
      description = "ISO country codes (or the pseudo country DFN) to allow requests from";
      type = lib.types.listOf lib.types.str;
      default = defaultCountries;
      apply = it: lib.naturalSort (lib.unique it);
    };
  };
  geoBlock = c: ''
    set $geo_acl ${mkAclName c.geoIpCountries};

    if ($geo_blocked) {
      return 452;
    }
  '';
in
{
  options.awallau.geo-ip = {
    forceDisable = lib.mkEnableOption "force disable geo-ip systemwide";

    dfnCidrs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      readOnly = true;
      default = lib.splitString "\n" (lib.fileContents ./dfn_cidrs.txt);
      description = ''
        IPv4 ranges of the DFN (German research network). Used for the DFN pseudo country
      '';
    };
  };

  options.services.nginx.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule (
        { config, ... }:
        {
          options = geoOptions // {
            locations = lib.mkOption {
              type = lib.types.attrsOf (
                lib.types.submodule (
                  { config, ... }:
                  {
                    options = geoOptions;
                    config = lib.mkIf (config.enableGeoIP && !cfg.forceDisable) {
                      extraConfig = geoBlock config;
                    };
                  }
                )
              );
            };
          };

          config = lib.mkMerge [
            # we cannot use `lib.mkIf enable` here because of infinite recursion,
            # so every vhost gets the error page, regardless of enableGeoIP
            (lib.mkIf (!cfg.forceDisable) {
              extraConfig = ''
                error_page 452 =403 @geoblocked;
              '';
              locations."@geoblocked" = {
                root = ./static;
                tryFiles = "/geoblocked.html =404";
                extraConfig = ''
                  internal;
                  default_type text/html;
                '';
              };
            })
            (lib.mkIf (config.enableGeoIP && !cfg.forceDisable) {
              extraConfig = geoBlock config;
            })
          ];
        }
      )
    );
  };

  config = lib.mkMerge [
    (lib.mkIf enable {
      sops.secrets."maxmind-licence-key" = { };

      services.geoipupdate = {
        enable = true;
        interval = "weekly";
        settings = {
          AccountID = 1042214;
          EditionIDs = [ "GeoLite2-Country" ];
          LicenseKey = config.sops.secrets."maxmind-licence-key".path;
        };
      };

      services.nginx = {
        additionalModules = [ pkgs.nginxModules.geoip2 ];
        appendHttpConfig = ''
          geoip2 ${config.services.geoipupdate.settings.DatabaseDirectory}/GeoLite2-Country.mmdb {
            auto_reload 60m;
            $geoip2_data_country_iso_code country iso_code;
          }

          geo $geo_dfn {
            default 0;
          ${lib.concatMapStrings (cidr: "  ${cidr} DFN;\n") cfg.dfnCidrs}
          }

          map "$geo_acl:$geoip2_data_country_iso_code" $geo_blocked_country {
            default 1;

            # Disable GeoIP blocking for this location/profile
            ~^off: 0;

          ${aclEntries}
          }

          # DFN is checked by IP range on top of the GeoIP country:
          # only "<acl>:DFN" entries can match here, everything else falls back to the country result
          map "$geo_acl:$geo_dfn" $geo_blocked {
            default $geo_blocked_country;

          ${aclEntries}
          }
        '';
      };
    })

    (lib.mkIf cfg.forceDisable {
      warnings = [ "`awallau.geo-ip.forceDisable` is only meant to temporarily disable the module." ];
    })
  ];
}
