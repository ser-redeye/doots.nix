{ ... }:

{
  programs.git = {
    enable = true;

    settings = {
      user = {
        name = "Ser Red Eye";
        email = "serredeye@pm.me";
      };

      core.editor = "nvim";
      color.ui = "auto";
    };
  };
}
