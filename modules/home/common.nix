# Home config shared by Linux and macOS: CLI tools, nvim, shell.
#
# App configs are NOT written in Nix: they stay plain files in this repo and get
# symlinked with mkOutOfStoreSymlink, so editing them takes effect immediately
# (no rebuild). Requires the repo to be cloned at ~/.config/dotfiles.
{ config, lib, pkgs, user, ... }:
let
  dotfiles = "${config.home.homeDirectory}/.config/dotfiles";
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";
in
{
  # Exposed to linux.nix / darwin.nix.
  _module.args.link = link;

  home.username = user;
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    # CLI
    neovim
    bat
    eza
    fd
    ripgrep
    fzf
    jq
    yq-go
    btop
    tldr
    rip2
    gh
    glab
    lazygit
    starship
    zoxide

    # nvim: treesitter (main branch) and telescope-fzf-native compile at runtime
    gcc
    gnumake
    tree-sitter

    # Language servers and formatters (nvim/lua/config/lsp.lua, conform)
    lua-language-server
    basedpyright
    rust-analyzer
    typescript
    # TypeScript 7 is the Go port; its `tsc --lsp` is the server nvim starts as `tsgo`.
    (writeShellScriptBin "tsgo" ''exec ${typescript}/bin/tsc "$@"'')
    # JetBrains' kotlin-lsp isn't in nixpkgs; add it with the Android/Kotlin step.
    stylua
    prettierd
    rustfmt

    # AI agents
    claude-code
    codex
    opencode
  ];

  # Neovim as a plain package: programs.neovim writes its own nvim/init.lua,
  # which clashes with the nvim folder linked from the repo below.
  home.sessionVariables.EDITOR = "nvim";
  home.shellAliases = {
    vi = "nvim";
    vim = "nvim";
  };

  programs.bash = {
    enable = true;
    # The repo's bashrc stays the source of truth.
    initExtra = ''
      source ${dotfiles}/bash/bashrc
    '';
  };
  # bashrc runs `starship init` and `zoxide init` itself, so they're only installed.
  programs.fzf.enable = true;

  # Per-project dev environments: a flake.nix + `.envrc` with `use flake`.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  xdg.configFile = {
    "nvim".source = link "nvim";
    "lazygit/config.yml".source = link "lazygit/config.yml";
    "opencode/opencode.json".source = link "opencode/opencode.json";
    "ghostty/config".source = link "ghostty/config";
  };
  home.file = {
    ".claude/settings.json".source = link "claude/settings.json";
    ".claude/keybindings.json".source = link "claude/keybindings.json";
  };
}
