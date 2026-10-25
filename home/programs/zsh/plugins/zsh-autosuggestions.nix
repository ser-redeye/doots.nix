{ lib, pkgs, ... }:

{
  home.packages = [ pkgs.zsh-autosuggestions ];

  programs.zsh.initContent = lib.mkOrder 700 ''
    # Auto suggestions - unobtrusive and ghostly.
    ZSH_AUTOSUGGEST_STRATEGY=(history completion)
    source ${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh
  '';
}
