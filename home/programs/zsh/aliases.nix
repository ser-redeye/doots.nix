{ pkgs, ... }:

{
  programs.zsh.shellAliases = {
    # Enable color support for grep tools.
    egrep = "egrep --color=auto";
    fgrep = "fgrep --color=auto";
    grep = "grep --color=auto";

    # Let sudo pass aliases.
    sudo = "sudo ";
    # Use my lsblk column format.
    lsblk = "lsblk -o NAME,UUID,OWNER,FSTYPE,SIZE";

    # Eza listings.
    # Classic listing using grid format.
    ls = "eza -xF always";
    # Long listing without hidden files.
    ll = "eza -lhF always --smart-group";
    # Long listing including hidden files.
    la = "eza -alhF always --smart-group";
    # Tree listing.
    lt = "eza -aThF always";
  };
}
