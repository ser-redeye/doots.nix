{ lib, pkgs, ... }:

let
  catppuccinTheme = builtins.fetchGit {
    url = "https://github.com/catppuccin/zsh-syntax-highlighting.git";
    ref = "refs/heads/main";
    rev = "7926c3d3e17d26b3779851a2255b95ee650bd928";
  };
in

{
  home.packages = [ pkgs.zsh-syntax-highlighting ];

  programs.zsh.initContent = lib.mkOrder 1200 ''
    # Catppuccin theme must be loaded before zsh-syntax-highlighting.
    source ${catppuccinTheme}/themes/catppuccin_macchiato-zsh-syntax-highlighting.zsh
    source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  '';
}
