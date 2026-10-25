{ config, lib, ... }:

{
  # INFO: Home-Manager by default also set's HIST_FCNTL_LOCK option, which
  # "Use system’s fcntl call for file locking operation".
  programs.zsh.history = {
    # HISTFILE - The filepath where shell history is permanently saved.
    path = "${config.xdg.configHome}/zsh/.history";
    # HISTSIZE - Max commands kept in your live terminal memory
    size = 10000;
    # SAVEHIST - Max commands saved permanently to your history file
    save = 10000;
    # APPEND_HISTORY - Append to histfile instead of replacing when using multiple sessions
    append = true;
    # EXTENDED_HISTORY - Save each command with timestamp and duration.
    extended = true;
    # HIST_IGNORE_SPACE - Don't record a command starting with a space.
    ignoreSpace = true;
    # HIST_FIND_NO_DUPS - Don't display a previously found command.
    findNoDups = true;
    # HIST_IGNORE_DUPS - Don't record a command that was just recorded.
    ignoreDups = true;
    # HIST_SAVE_NO_DUPS - Don't save new commands if the same older command exist to histfile.
    saveNoDups = false;
    # HIST_IGNORE_ALL_DUPS - Delete an old recorded command if same as the new command.
    ignoreAllDups = true;
    # HIST_EXPIRE_DUPS_FIRST - Deletes oldest duplicates first when history size limits are hit.
    expireDuplicatesFirst = false;
    # SHARE_HISTORY - Instantly shares command history across all active terminal tabs.
    share = false;
  };

  # Resorting to initContent for config that is not possible with home-manager.
  programs.zsh.initContent = lib.mkOrder 960 ''
    # Write the command to histfile after it's finishes execution so that
    # time taken is recorded correctly, if paired with `EXTENDED_HISTORY`.
    #
    # NOTE: I prefer this over SHARE_HISTORY as I want my sessiosn to be
    # independent, there is always `fc -RI` when I do need history from an
    # alt session.
    setopt INC_APPEND_HISTORY_TIME

    # Move to the previous event in the history list
    bindkey '^P' up-history
    # Move to the new event in the history list
    bindkey '^N' down-history
  '';
}
