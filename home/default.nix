{ config, pkgs, ... }:

{
  home.username = "redeye";
  home.homeDirectory = "/home/redeye";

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
    ./programs/git.nix
    ./programs/delta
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
