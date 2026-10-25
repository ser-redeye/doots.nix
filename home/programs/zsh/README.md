# Zsh

`default.nix` is the entry point imported by `home/default.nix`. It enables
Zsh via home-manager, sets general options and key bindings, and imports
the feature modules. Each module owns its part of the configuration:

- `aliases.nix`: shell aliases.
- `completion.nix`: `zsh-completions`, completion styles, SSH host completion, and menu bindings.
- `history.nix`: ZSH history configuration via home-manager and more.
- `plugins/*.nix`: source and configure each plugin.

Tool integrations (Starship, Zoxide, fzf, Yazi, etc) remain in their own Home
Manager modules.

## Startup ordering

`programs.zsh.initContent` snippets are combined into `.zshrc`. `lib.mkOrder`
sets their relative priority: lower numbers run earlier. Home Manager commonly
uses 550 before completion initialization, 1000 for general setup, and 1500
for late setup. Use distinct priorities when one snippet depends on another.

| Priority | Source | Purpose |
| ---: | --- | --- |
| 510 | Home Manager | Makes `path`, `cdpath`, `fpath`, and `manpath` unique arrays before adding entries. |
| 520 | Home Manager | Adds Zsh site functions, vendor completions, and Nix profile paths to `fpath`. This is how package-provided completions become available. |
| 530 | Home Manager | Selects the configured default keymap (`viins`) before custom bindings are applied. |
| 540 | Home Manager | Defines `programs.zsh.localVariables`. |
| 550 | `completion.nix` | Loads `zsh/complist` and applies the original menu-selection bindings before Home Manager runs `compinit` at 570. |
| 560 | Home Manager, if `programs.zsh.plugins` is used | Adds plugin directories to `PATH` and `fpath`. This configuration sources its plugins directly. |
| 570 | Home Manager | Runs `compinit` once, after package completion paths are available. |
| 600 | `completion.nix` | Sets completion options and styles after `compinit`; defines alias expansion and SSH host completion. |
| 700 | `plugins/zsh-autosuggestions.nix` | Sets the suggestion strategy and loads the plugin after completion and ZLE setup. |
| 851 | Zoxide module | Runs Zoxide's Zsh integration. `_ZO_ECHO` is set earlier in that module. |
| 910 | Home Manager and fzf module | Home Manager assigns history sizes and `HISTFILE`; fzf initializes its Zsh bindings. |
| 950 | Home Manager | Applies `programs.zsh.setOptions`, including options derived from `programs.zsh.history`. |
| 960 | `history.nix` | Enables `INC_APPEND_HISTORY_TIME` after `EXTENDED_HISTORY` and the other history options. |
| 1000 | `default.nix` and unprioritized integrations | Applies general editing bindings. Starship and Yazi integrations also use the default priority. |
| 1050 | `plugins/sudo.nix` | Loads the sudo ZLE widget after the keymap and general editing bindings. |
| 1100 | Home Manager | Emits configured shell aliases in its late alias phase. |
| 1200 | `plugins/zsh-syntax-highlighting.nix` | Loads the Catppuccin theme, then syntax highlighting after earlier widgets and integrations. |
| 1250 | Home Manager, if history substring search is enabled | Loads history substring search after syntax highlighting. It is not enabled here. |
| 1500 | Home Manager convention | Common late-init position; no current Zsh snippet uses this priority. |
