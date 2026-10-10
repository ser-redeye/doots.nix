{ ... }:

{
  # STARSHIP_CONFIG defaults to `${config.xdg.configHome}/starship.toml`.
  programs.starship = {
    enable = true;
    enableZshIntegration = true;

    # TODO: After upgrading Home Manager to a release that provides this
    # option, enable validation of the generated starship.toml by adding:
    # validateFiles = {
    #   config = true;
    # };
    # This uses the JSON schema bundled with programs.starship.package and
    # check-jsonschema;. Rebuild the configuration afterward and fix any
    # reported schema errors.

    settings = {
      # Get editor completions based on the config schema.
      "$schema" = "https://starship.rs/config-schema.json";
      # New Line after a command.
      add_newline = true;
      # Prompt for incomplete statements.
      continuation_prompt = "[▶](bright-black) ";
      # Command timeout of 5 Sec.
      command_timeout = 5000;
      # Selection from available 'palettes'.
      palette = "catppuccin_macchiato";
      # Follows symlinks to check if they're directories; used in modules such as git.
      follow_symlinks = true;
      # Main Format for the prompt.
      format = ''
        ╭─ ($username$hostname⟾   )$directory$git_branch$git_commit$git_status$kubernetes$docker_context$nodejs$python
        ╰──$jobs$sudo$status$character 
      '';

      # Shows the username.
      username = {
        style_user = "sapphire bold";
        style_root = "red bold";
        format = "[($user) ]($style)";
        disabled = false;
      };

      # Shows the hostname.
      hostname = {
        format = "[([@]() $hostname)( $ssh_symbol) ](bold yellow)";
        disabled = false;
      };

      # Shows current directory.
      directory = {
        use_os_path_sep = true;
        fish_style_pwd_dir_length = 2;
        home_symbol = "󰋜 ~";
        read_only_style = "197";
        read_only = "  ";
        format = "[$path]($style)[$read_only]($read_only_style) ";
        disabled = false;
      };

      # Shows job status.
      jobs = {
        format = "[ $symbol$number]($style) ";
        disabled = false;
      };

      # Shows sudo cache state.
      sudo = {
        allow_windows = true;
        format = "[ $symbol]($style)";
        disabled = false;
      };

      # Shows last command's status.
      status = {
        format = "[ $symbol $status]($style) ";
        disabled = false;
      };

      # Show indicator - Last command status and vim mode.
      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
        vimcmd_symbol = "[⏸](bold green)";
        disabled = false;
      };

      # Shows current git branch.
      git_branch = {
        symbol = " ";
        format = "via [$symbol$branch]($style) ";
        disabled = false;
      };

      # Shows current git commit.
      git_commit = {
        commit_hash_length = 9;
        disabled = false;
      };

      # Shows current git status.
      git_status = {
        conflicted = "🏳";
        ahead = ''⇡''${count}'';
        behind = ''⇣''${count}'';
        diverged = ''⇕⇡''${ahead_count}⇣''${behind_count}'';
        up_to_date = "";
        untracked = "？";
        stashed = "🖫 ";
        modified = " ";
        staged = ''[++\($count\)](green)'';
        renamed = "R+";
        deleted = " ";
        disabled = false;
      };

      # Shows kubernetes context and namespace.
      kubernetes = {
        format = ''via [󱃾 $context\($namespace\)](bold purple) '';
        disabled = false;
      };

      # Shows docker context and namespace.
      docker_context = {
        symbol = "🐳 ";
        style = "blue bold";
        format = "via [$symbol$context]($style) ";
        only_with_files = true;
        disabled = false;
        detect_extensions = [ ];
        detect_files = [
          "docker-compose.yml"
          "docker-compose.yaml"
          "Dockerfile"
        ];
        detect_folders = [ ];
      };

      # Shows python project and version.
      python = {
        symbol = " ";
        # pyenv_version_name = true;
        format = ''via [''${symbol}python (''${version} )(\($virtualenv\) )]($style)'';
        style = "bold yellow";
        pyenv_prefix = "venv ";
        python_binary = [
          "./venv/bin/python"
          "python"
          "python3"
          "python2"
        ];
        detect_extensions = [ "py" ];
        version_format = ''v''${raw}'';
      };

      # Shows nodejs project and version.
      nodejs = {
        format = "via [ Node.js $version](bold green) ";
        detect_files = [ "package.json" ".node-version" ];
        detect_folders = [ "node_modules" ];
      };

      vagrant.disabled = true;
      helm.disabled = true;
      ruby.disabled = true;
      terraform.disabled = true;

      palettes = {
        # Credits to Catppuccin Starship:
        # https://github.com/catppuccin/starship/blob/5906cc369dd8207e063c0e6e2d27bd0c0b567cb8/themes/macchiato.toml
        catppuccin_macchiato = {
          rosewater = "#f4dbd6";
          flamingo = "#f0c6c6";
          pink = "#f5bde6";
          mauve = "#c6a0f6";
          red = "#ed8796";
          maroon = "#ee99a0";
          peach = "#f5a97f";
          yellow = "#eed49f";
          green = "#a6da95";
          teal = "#8bd5ca";
          sky = "#91d7e3";
          sapphire = "#7dc4e4";
          blue = "#8aadf4";
          lavender = "#b7bdf8";
          text = "#cad3f5";
          subtext1 = "#b8c0e0";
          subtext0 = "#a5adcb";
          overlay2 = "#939ab7";
          overlay1 = "#8087a2";
          overlay0 = "#6e738d";
          surface2 = "#5b6078";
          surface1 = "#494d64";
          surface0 = "#363a4f";
          base = "#24273a";
          mantle = "#1e2030";
          crust = "#181926";
        };

        # Credits to Catppuccin Starship:
        # https://github.com/catppuccin/starship/blob/5906cc369dd8207e063c0e6e2d27bd0c0b567cb8/themes/mocha.toml
        catppuccin_mocha = {
          rosewater = "#f5e0dc";
          flamingo = "#f2cdcd";
          pink = "#f5c2e7";
          mauve = "#cba6f7";
          red = "#f38ba8";
          maroon = "#eba0ac";
          peach = "#fab387";
          yellow = "#f9e2af";
          green = "#a6e3a1";
          teal = "#94e2d5";
          sky = "#89dceb";
          sapphire = "#74c7ec";
          blue = "#89b4fa";
          lavender = "#b4befe";
          text = "#cdd6f4";
          subtext1 = "#bac2de";
          subtext0 = "#a6adc8";
          overlay2 = "#9399b2";
          overlay1 = "#7f849c";
          overlay0 = "#6c7086";
          surface2 = "#585b70";
          surface1 = "#45475a";
          surface0 = "#313244";
          base = "#1e1e2e";
          mantle = "#181825";
          crust = "#11111b";
        };
      };
    };
  };
}
