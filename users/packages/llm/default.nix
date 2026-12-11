{ pkgs, ... }:
{
  imports = [
    ./agent-skills.nix
    ./antigravity.nix
    ./claude-code.nix
    ./codex.nix
    ./ix-toolkit.nix
    ./opencode.nix
  ];

  home.packages = [ pkgs.llm-agents.muse-code ];
}
