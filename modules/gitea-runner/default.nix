{ config, lib, pkgs, ... }:
let
  cfg = config.awallau.gitea-runner;
in
{
  options.awallau.gitea-runner = with lib; {
    enable = mkEnableOption "Gitea Actions runner(s)";

    instances = mkOption {
      default = { };
      description = ''
        One entry per Gitea instance to register against. The attr name is the
        default runner name; the sops secret is keyed to the runner name:
        create a secret `gitea-runner-<name>-token` in secrets/secrets.yaml
        whose content is a line `TOKEN=<registration-token>` (EnvironmentFile
        format).
      '';
      example = literalExpression ''
        {
          codeberg.url = "https://codeberg.org";
          internal = {
            url = "https://gitea.example.com";
            labels = [ "ubuntu-latest:docker://node:20-bookworm" ];
          };
        }
      '';
      type = types.attrsOf (types.submodule ({ name, ... }: {
        options = {
          name = mkOption {
            type = types.str;
            default = name;
            description = "Runner name shown in Gitea. Defaults to the attr key.";
          };
          url = mkOption {
            type = types.str;
            description = "URL of the Gitea instance to register against.";
          };
          labels = mkOption {
            type = types.listOf types.str;
            default = [ "ubuntu-latest:docker://ubuntu:resolute"  "debian-latest:docker://node:20-bookworm"  ];
            description = "Runner labels / executor mapping.";
          };
        };
      }));
    };
  };

  config = lib.mkIf cfg.enable {
    # docker executor for the `docker://` labels above; override per host if unused.
    virtualisation.docker.enable = lib.mkDefault true;

    # Trust docker bridge interface traffic
    # Needed for the docker runner to communicate with the act_runner cache
    networking.firewall.trustedInterfaces = [ "br-+" ];

    # Trickery so that the secret is tied to the display name
    sops.secrets = lib.mapAttrs'
      (_: inst: lib.nameValuePair "gitea-runner-${inst.name}-token" { })
      cfg.instances;

    services.gitea-actions-runner.instances = lib.mapAttrs
      (name: inst: {
        enable = true;
        inherit (inst) name url labels;
        tokenFile = config.sops.secrets."gitea-runner-${inst.name}-token".path;
        # Required to avoid docker-in-docker and still be able to build docker
        # images and for actions that use RUNNER_TOOL_CACHE
        settings.container = {
          docker_host = "unix:///var/run/docker.sock";
          options = "-v act-toolcache:/opt/hostedtoolcache";
          valid_volumes = [ "act-toolcache" ];
        };
      })
      cfg.instances;

    # Static user instead of DynamicUser so host-type runners can talk to the
    # nix daemon and docker socket
    users.users.gitea-runner = {
      home = "/var/lib/gitea-runner";
      useDefaultShell = true;
      group = "gitea-runner";
      # Required to interact with nix daemon
      extraGroups = [
        "wheel"
        "docker"
      ];
      isSystemUser = true;
    };

    users.groups.gitea-runner = { };

    systemd.tmpfiles.rules = [
      "d '/var/lib/gitea-runner' 0770 gitea-runner gitea-runner - -"
    ]
    ++ lib.mapAttrsToList (
      name: _: "d '/var/lib/gitea-runner/${name}' 0770 gitea-runner gitea-runner - -"
    ) cfg.instances;

    systemd.services = lib.concatMapAttrs (name: _: {
      "gitea-runner-${name}" = {
        serviceConfig.DynamicUser = lib.mkForce false;
        path = with pkgs; [
          coreutils
          openssh
          gnupg
          bash
          curl
          gawk
          gitMinimal
          gnused
          nodejs_22
          wget
          cachix
          jq
          nix
          docker_29
        ];
      };
    }) cfg.instances;
  };
}
