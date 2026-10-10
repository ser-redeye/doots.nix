{ config, lib, pkgs, ... }:

{
  # ZDOTDIR defaults to `${config.xdg.configHome}/zsh` if `xdg.enable` is `true`
  # TODO: Complete ZShell porting from github:ser-redeye/doots.git
  programs.zsh = {
    enable = true;
    # Vi Mode
    defaultKeymap = "viins";
    localVariables = {
      # max wait time (in hundredths of a second) for a subsequent keypress when
      # reading bound multi-character sequences.
      # TODO: DO i need this? I think i initially had this because i faced too
      # much lag while entering and exiting vim normal mode.
      # KEYTIMEOUT = 1; # 10 ms
    };

    # Aliases
    shellAliases = {
      # Add color support
      egrep = "egrep --color=auto";
      fgrep = "fgrep --color=auto";
      grep = "grep --color=auto";
      # Let sudo pass aliases
      sudo = "sudo ";
      # My custom lsblk column format
      lsblk = "lsblk -o NAME,UUID,OWNER,FSTYPE,SIZE";

      ## Eza
      # Classic Listing using Grid format
      la = "eza -alhF always --smart-group";
      # List in Long List format (Does'nt Include Hidden)
      ll = "eza -lhF always --smart-group";
      # List in Long List format (Include Hidden)
      ls = "eza -xF always";
      # List in Tree format
      lt = "eza -aThF always";
    };

    initContent = lib.mkMerge [
      (lib.mkOrder 10000 ''

autoload -Uz edit-command-line
zle -N edit-command-line

## Key Binds
# Move to the previous event in the history list
bindkey '^P' up-history
# Move to the new event in the history list
bindkey '^N' down-history
# Remove clear-screen binding (ctrl+l) cuz used by tmux (switch pane)
bindkey -r '^l'
# when in NORMAL mode, "v" to directly edit the command in an editor
bindkey -M vicmd v edit-command-line
# NOTE: In Ghostty, ctrl+[ sends CSI sequence `^[[91;5u` isof `^[`
#       Refer to ghostty-org/ghostty#5071 for more info.
bindkey -M viins '^[[91;5u' vi-cmd-mode
bindkey -M vicmd '^[[91;5u' vi-cmd-mode
      '')
      (lib.mkOrder 550 ''
      '')
    ];

    # INFO: Use `set -o` to list all the options that are on/off.
    setOptions = [
      # TODO: History config via home-manager is trash. Need to rework on my design.
      # # == HISTORY ==
      # # INFO: Both `HISTSIZE` & `SAVEHIST` are `10000` by default.
      # # Append to histfile instead of replacing when using multiple sessions
      # "APPEND_HISTORY"
      # # Save each command with timestamp and duration.
      # "EXTENDED_HISTORY"
      # # Use system’s fcntl call for file locking operation.
      # "HIST_FCNTL_LOCK"
      # # Do not display a previously found command.
      # "HIST_FIND_NO_DUPS"
      # # Delete an old recorded command if duplicate of the new command.
      # "HIST_IGNORE_ALL_DUPS"
      # # Do not record a command that was just recorded.
      # "HIST_IGNORE_DUPS"
      # # Do not record a command starting with a space.
      # "HIST_IGNORE_SPACE"
      # # Write the command to histfile after it's finishes execution so that
      # # time taken is recorded correctly, if paired with `EXTENDED_HISTORY`.
      # #
      # # NOTE: I prefer this over SHARE_HISTORY as I want my sessiosn to be
      # # independent, there is always `fc -RI` when I do need history from an
      # # alt session.
      # "INC_APPEND_HISTORY_TIME"

      # TODO: Need to rework my ZSH completion.
      # == COMPLETION ==
      # # # Automatically highlight first element of completion menu
      # # "MENU_COMPLETE"
      # # # Automatically list choices on ambiguous completion.
      # # "AUTO_LIST"
      # # # Complete from both ends of a word.
      # # "COMPLETE_IN_WORD"

      # Throw error, when no match found for a file pattern.
      "NOMATCH"
      # Report the status of background jobs immediately.
      "NOTIFY"
      # *NO* beep on ZLE error.
      "NO_BEEP"
    ];
  };
}
