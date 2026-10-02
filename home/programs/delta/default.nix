{ ... }:

{
  imports = [ ./themes/catppuccin.nix ];

  programs.delta = {
    enable = true;
    enableGitIntegration = true;

    options = {
      navigate = true;
      line-numbers = true;
      hyperlinks = true;
      side-by-side = true;
      features = "catppuccin-mocha";
    };
  };

  programs.git.settings = {
    merge.conflictStyle = "zdiff3";
    diff.colorMoved = "default";
  };
}
