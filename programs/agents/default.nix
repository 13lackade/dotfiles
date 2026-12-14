{
  pkgs,
  symlink,
  dotfiles,
  inputs,
  ...
}:
{
  home.packages = with pkgs; [
    antigravity-cli
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.chatgpt
    github-copilot-cli

    fd
    jq
    yq-go
    ast-grep
    just
    rtk

    nixd
    statix
    deadnix
    shellcheck
    shfmt
    bubblewrap

    gh
    nh
    nix-output-monitor
    nix-index
  ];

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  home.file.".codex/AGENTS.md".source = symlink "${dotfiles}/programs/agents/AGENTS.md";
  home.file.".gemini/AGENTS.md".source = symlink "${dotfiles}/programs/agents/AGENTS.md";
}
