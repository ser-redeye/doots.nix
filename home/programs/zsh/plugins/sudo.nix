{ lib, ... }:

let
  ohMyZsh = builtins.fetchGit {
    url = "https://github.com/ohmyzsh/ohmyzsh.git";
    ref = "refs/heads/master";
    rev = "f8bf8f0029a475831ebfba0799975ede20e08742";
  };
in
{
  programs.zsh.initContent = lib.mkOrder 1050 ''
    ## Sudo Plugin - Esc+Esc to trigger
    source ${ohMyZsh}/plugins/sudo/sudo.plugin.zsh
  '';
}
