{ config, pkgs, ... }:

{
  home.username = "redeye";
  home.homeDirectory = "/home/redeye";
  # Enables home-manager modules to add Shell support for all supported shells.
  home.shell.enableShellIntegration = true;
  # Set global environment variables
  # NOTE: home-manager's `programs.<shell>.enable` to be `true` for this to work
  # automatically.
  # Refer to [HM FAQ 10.2 Session Variables](https://nix-community.github.io/home-manager/faq/session-variables.html#_why_are_the_session_variables_not_set)
  home.sessionVariables = {
    # editor
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  xdg = {
    # Let home-manager manage XDG
    enable = true;
    localBinInPath = true;
  };
  # Enables home-manager modules to prefer XDG dirs.
  home.preferXdgDirectories = true;

  # Packages that should be installed to the user profile.
  home.packages = with pkgs; [
    delta
    eza
    fd
    ripgrep
  ];

  imports = [
    ./programs/zsh.nix
    ./programs/git.nix
    ./programs/starship.nix
    ./programs/delta
    ./programs/zoxide.nix
    ./programs/yazi
    ./programs/fzf.nix
    ./programs/stylua.nix
  ];

  # This value determines the Home Manager release that your
  # configuration is compatible with. This helps avoid breakage
  # when a new Home Manager release introduces backwards
  # incompatible changes.
  #
  # You can update Home Manager without changing this value. See
  # the Home Manager release notes for a list of state version
  # changes in each release.
  home.stateVersion = "26.05";
}
