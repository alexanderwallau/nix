{ lib, pkgs, config, ... }:
with lib;
let cfg = config.awallau.programs.ai.claude;
in
{
  options.awallau.programs.ai.claude.enable = mkEnableOption "Claude Code CLI and VS Code extension";

  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      claude-code
      claude-agent-acp
    ];
    programs.vscode.profiles.default.extensions = [ pkgs.vscode-extensions.anthropic.claude-code ];
  };
}
