{ lib, pkgs, ... }:

let
  yaziPlugins = pkgs.fetchFromGitHub {
    owner = "yazi-rs";
    repo = "plugins";
    rev = "c591a36e7263e95497715d525e9c46c2f0a880ac";
    hash = "sha256-mWT0yF2iG9+gYEuNiffpM93POlBqY+QKdFh5jSAxYls=";
  };

  yatline = pkgs.fetchFromGitHub {
    owner = "imsi32";
    repo = "yatline.yazi";
    rev = "c5d4b487d6277dd68ea9d3c6537641bf4ae9cf8e";
    hash = "sha256-HjTRAfUHs6vlEWKruQWeA2wT/Mcd+WEHM90egFTYcWQ=";
  };

  customDiff = pkgs.fetchFromGitHub {
    owner = "ser-redeye";
    repo = "diff.yazi";
    rev = "0690936786eb81a558f707ac87463568b964a401";
    hash = "sha256-mq3BTrV//e1qzOHhVCV3JCCev36SF7MT1Zqe/t5SMqw=";
  };

  yaziFlavors = pkgs.fetchFromGitHub {
    owner = "yazi-rs";
    repo = "flavors";
    rev = "20b47bfd78880c2674899597fd26bc01b21ff48c";
    hash = "sha256-NGnfrQdsnQITKCZ0oh6DCxeCR2ozJoPAZetsi3ghHAI=";
  };
in
{
  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    shellWrapperName = "y";

    # yazi.toml
    settings = {
      mgr = {
        show_hidden = true;
        scrolloff = 10;
      };

      opener.edit = [
        {
          run = lib.concatStrings [
            "$"
            "{EDITOR:-nvim} %s"
          ];
          desc = "$EDITOR";
          for = "unix";
          block = true;
        }
        {
          run = "nvim %s";
          desc = "nvim";
          for = "windows";
          block = true;
        }
      ];

      plugin.prepend_fetchers = [
        {
          url = "*";
          run = "git";
          group = "git";
        }
        {
          url = "*/";
          run = "git";
          group = "git";
        }
      ];
    };

    # keymap.toml
    keymap = {
      mgr.prepend_keymap = [
        # Diff selected vs hovered entry using git.
        {
          on = [
            "<A-d>"
            "<Enter>"
          ];
          run = "plugin diff";
          desc = "Diff selected vs hovered";
        }
        ## Diff selected vs hovered entry using nvim diff mode
        {
          on = [
            "<A-d>"
            "n"
          ];
          run = ''plugin diff -- "nvim -d {left} {right}"'';
          desc = "Diff selected vs hovered (nvim)";
        }
        # Jump to entry starting with <char>.
        {
          on = "f";
          run = "plugin jump-to-char";
          desc = "Jump to char";
        }
        # Automatic filtering. When down to a single entry, If it's:
        # - a directory, enter into it
        # - a file     , hit submit to open
        {
          on = "F";
          run = "plugin smart-filter";
          desc = "Smart filter";
        }
        # Reset toggle-pane effect.
        {
          on = [
            "T"
            "r"
          ];
          run = "plugin toggle-pane reset";
          desc = "Reset toggle-pane changes";
        }
        # Toggle preview pane's full zoom.
        {
          on = [
            "T"
            "p"
          ];
          run = "plugin toggle-pane max-preview";
          desc = "Toggle preview pane's zoom";
        }
        # Toggle current pane's full zoom.
        {
          on = [
            "T"
            "c"
          ];
          run = "plugin toggle-pane max-current";
          desc = "Toggle current pane's zoom";
        }
      ];
    };

    # theme.toml
    theme = {
      flavor = {
        dark = "catppuccin-macchiato";
        light = "catppuccin-macchiato";
      };

      git = {
        # Signs.
        unknown_sign = " ";
        ignored_sign = "!";
        untracked_sign = "?";
        modified_sign = "M";
        added_sign = "A";
        deleted_sign = "D";
        updated_sign = "U";
        clean_sign = " ";
        ## Colours
        # unknown   = {}
        # modified  = {}
        # added     = {}
        # untracked = {}
        # ignored   = {}
        # deleted   = {}
        # updated   = {}
        # clean     = {}
      };
    };

    # package.toml plugin dependencies
    plugins = {
      diff = customDiff;
      git = {
        package = "${yaziPlugins}/git.yazi";
        setup = true;
        settings.order = 1500;
      };
      "full-border" = {
        package = "${yaziPlugins}/full-border.yazi";
        setup = true;
        settings.type = lib.generators.mkLuaInline "ui.Border.ROUNDED";
      };
      "jump-to-char" = "${yaziPlugins}/jump-to-char.yazi";
      "smart-filter" = "${yaziPlugins}/smart-filter.yazi";
      "toggle-pane" = "${yaziPlugins}/toggle-pane.yazi";
      yatline = {
        package = yatline;
        setup = true;
        settings = {
          section_separator = {
            open = "";
            close = "";
          };
          part_separator = {
            open = "";
            close = "";
          };
          inverse_separator = {
            open = "";
            close = "";
          };

          padding = {
            inner = 1;
            outer = 1;
          };

          style_a = {
            bg = "white";
            fg = "black";
            bg_mode = {
              normal = "white";
              select = "brightyellow";
              un_set = "brightred";
            };
          };
          style_b = {
            bg = "brightblack";
            fg = "brightwhite";
          };
          style_c = {
            bg = "black";
            fg = "brightwhite";
          };

          permissions_t_fg = "green";
          permissions_r_fg = "yellow";
          permissions_w_fg = "red";
          permissions_x_fg = "cyan";
          permissions_s_fg = "white";

          tab_width = 20;
          selected = {
            icon = "󰻭";
            fg = "yellow";
          };
          copied = {
            icon = "";
            fg = "green";
          };
          cut = {
            icon = "";
            fg = "red";
          };
          files = {
            icon = "";
            fg = "blue";
          };
          filtereds = {
            icon = "";
            fg = "magenta";
          };
          total = {
            icon = "󰮍";
            fg = "yellow";
          };
          success = {
            icon = "";
            fg = "green";
          };
          failed = {
            icon = "";
            fg = "red";
          };

          show_background = true;
          display_header_line = true;
          display_status_line = true;
          component_positions = [
            "header"
            "tab"
            "status"
          ];

          header_line = {
            left = {
              section_a = [
                {
                  type = "line";
                  name = "tabs";
                }
              ];
              section_b = [ ];
              section_c = [ ];
            };
            right = {
              section_a = [
                {
                  type = "string";
                  name = "date";
                  params = [ "%A, %d %B %Y" ];
                }
              ];
              section_b = [
                {
                  type = "string";
                  name = "date";
                  params = [ "%X" ];
                }
              ];
              section_c = [ ];
            };
          };

          status_line = {
            left = {
              section_a = [
                {
                  type = "string";
                  name = "tab_mode";
                }
              ];
              section_b = [
                {
                  type = "string";
                  name = "hovered_size";
                }
              ];
              section_c = [
                {
                  type = "string";
                  name = "hovered_path";
                }
                {
                  type = "coloreds";
                  name = "count";
                }
              ];
            };
            right = {
              section_a = [
                {
                  type = "string";
                  name = "cursor_position";
                }
              ];
              section_b = [
                {
                  type = "string";
                  name = "cursor_percentage";
                }
              ];
              section_c = [
                {
                  type = "string";
                  name = "hovered_file_extension";
                  params = [ true ];
                }
                {
                  type = "coloreds";
                  name = "permissions";
                }
              ];
            };
          };
        };
      };
    };

    flavors = {
      "catppuccin-latte" = "${yaziFlavors}/catppuccin-latte.yazi";
      "catppuccin-macchiato" = "${yaziFlavors}/catppuccin-macchiato.yazi";
      "catppuccin-frappe" = "${yaziFlavors}/catppuccin-frappe.yazi";
      "catppuccin-mocha" = "${yaziFlavors}/catppuccin-mocha.yazi";
      dracula = "${yaziFlavors}/dracula.yazi";
    };

    initLua = ./init.lua;
  };
}
