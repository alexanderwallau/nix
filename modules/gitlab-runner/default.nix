{ config, lib, ... }:
with lib;
let
  cfg = config.awallau.gitlab-runner;
in
{
  options.awallau.gitlab-runner = {
    enable = mkEnableOption "activate gitlab-runner(s)";

    runners = mkOption {
      description = ''
        One entry per GitLab instance to register against. The attr name
        is the runner id; it also picks the sops secret
        `gitlab-runner-<name>-token`, whose content is:
          CI_SERVER_URL=<url>
          CI_SERVER_TOKEN=<glrt-... runner authentication token>
      '';
      default = { };
      type = types.attrsOf (types.submodule {
        options.dockerImage = mkOption {
          type = types.str;
          default = "ubuntu:latest";
          description = "Docker image to use for this gitlab-runner";
        };
      });
    };
  };

  config = mkIf cfg.enable {
    # sops-nix re-decrypts to /run/secrets on every boot, so the token file
    # survives reboots (a hand-placed file in /var/run tmpfs does not).
    sops.secrets = mapAttrs' (name: _:
      nameValuePair "gitlab-runner-${name}-token" { }
    ) cfg.runners;

    services.gitlab-runner = {
      enable = true;
      services = mapAttrs (name: runner: {
        dockerImage = runner.dockerImage;
        authenticationTokenConfigFile =
          config.sops.secrets."gitlab-runner-${name}-token".path;
      }) cfg.runners;
    };
  };
}
