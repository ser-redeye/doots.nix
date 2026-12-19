{
  config,
  lib,
  pkgs,
  ...
}:

{
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
    options = [ "--cmd cd" ];
  };

  # NOTE: Zoxide's env var are to be set before `zoxide init`.
  # Home-manager's zsh integration put's it at priority *851*.
  programs.zsh.initContent = lib.mkOrder 850 "export _ZO_ECHO=1";
}
