{ lib, ... }:

{
  imports = [
    ./aliases.nix
    ./completion.nix
    ./history.nix
    ./plugins/sudo.nix
    ./plugins/zsh-autosuggestions.nix
    ./plugins/zsh-syntax-highlighting.nix
  ];

  # ZDOTDIR defaults to `${config.xdg.configHome}/zsh` if `xdg.enable` is `true`
  programs.zsh = {
    enable = true;
    # Vi mode, starting in insert mode.
    defaultKeymap = "viins";
    localVariables = {
      # # Max wait time (in hundredths of a second) for a subsequent keypress
      # # when reading bound multi-character sequences.
      # #
      # # TODO: DO i need this? I copied from a blog I read which said
      # # "makes the switch between modes quicker."
      # # Experimenting for a while without this.
      # KEYTIMEOUT = 1; # 10 ms
    };

    # INFO: Use `set -o` to list all the options that are on/off.
    setOptions = [
      # Print an error when no match is found for a file pattern.
      "NOMATCH"
      # Report the status of background jobs immediately.
      "NOTIFY"
      # *NO* beep on ZLE error.
      "NO_BEEP"
    ];

    initContent = lib.mkOrder 1000 ''
      # In NORMAL mode, `v` edits the command in the default editor.
      autoload -Uz edit-command-line
      zle -N edit-command-line
      bindkey -M vicmd v edit-command-line

      # Delete clear-screen on `ctrl+l`, since it's used by tmux (switch pane)
      bindkey -r '^l'

      # In Ghostty, Ctrl+[ sends CSI `^[[91;5u` instead of `^[`.
      # See ghostty-org/ghostty#5071.
      bindkey -M viins '^[[91;5u' vi-cmd-mode
      bindkey -M vicmd '^[[91;5u' vi-cmd-mode
    '';
  };
}
