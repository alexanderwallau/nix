{ lib, pkgs, config, ... }:
with lib;
let cfg = config.awallau.programs.ai.codex;
in
{
  options.awallau.programs.ai.codex.enable = mkEnableOption "Codex CLI and VS Code extension";

  config = mkIf cfg.enable {
    programs.codex.enable = true;
    programs.vscode.profiles.default.extensions = [
      (pkgs.vscode-utils.extensionFromVscodeMarketplace {
        publisher = "openai";
        name = "chatgpt";
        version = "26.51215.41732";
        arch = "linux-x64";
        hash = "sha256-dqTAuVXlYPV9xTxnkqzY/zgXZkdnA8o2tNvcC/UgcVE=";
      })
    ];
  };
}
