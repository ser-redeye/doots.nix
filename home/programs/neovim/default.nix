{ config, pkgs, ... }:

let
  nix-configs = "/etc/nixos";
in
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    vimdiffAlias = true;
    # home-manager always generates some init.lua, load it via the wrappers
    # instead of writing to nvim's init.lua, which wpuld collide with our
    # symlink below.
    sideloadInitLua = true;
    # The Lua config also runs on hosts without Nix, where mason installs
    # the Nix language tools. This tells it they come from extraPackages here,
    # so mason leaves them alone and nixd is used instead of nil
    initLua = "vim.g.nix_tools = true";
    # Only on nvim's PATH.
    extraPackages = with pkgs; [
      # treesitter parser builds, telescope-fzf-native `make`
      gcc
      gnumake
      tree-sitter
      # mason: markdownlint-cli2 (npm)
      nodejs
      # mason: mdformat (python venv + pip)
      python3
      # Nix LSP
      nixd
      # Nix Formatter
      nixfmt
      # Nix linter
      statix
    ];
  };

  # Out-of-store symlink so th dir stays writable: lazy.nvim rewrites
  # lazy-lock.json, and the config can be edited in place.
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${nix-configs}/home/programs/neovim/nvim";
}
