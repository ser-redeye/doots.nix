---@brief
---
--- [nixd](https://github.com/nix-community/nixd)
---
--- Nix language server, based on nix libraries.
---
--- INFO: Only used where home-manager installs it (vim.g.nix_tools);
--- other hosts use nil.

-- Build nixd's expressions for the flake being edited, so nothing here names
-- a host, a user or a path. Every expression falls back instead of failing.
local function flake_settings(root)
  local let = ([[
    let
      flake = builtins.getFlake "%s";
      host = "%s";
      user = "%s";
      # The first of `names` the set has, else its first entry, else null.
      pick =
        set: names:
        let
          found = builtins.filter (n: set ? ${n}) names;
        in
        if found != [ ] then
          set.${builtins.head found}
        else if builtins.attrNames set != [ ] then
          builtins.head (builtins.attrValues set)
        else
          null;
      nixos = pick (flake.nixosConfigurations or { }) [ host ];
      home = pick (flake.homeConfigurations or { }) [ "${user}@${host}" user ];
    in
  ]]):format(root, vim.uv.os_gethostname(), vim.uv.os_get_passwd().username)
  return {
    -- The configuration's own pkgs, so overlays and nixpkgs.config apply.
    nixpkgs = {
      expr = let .. [[
        if nixos != null then nixos.pkgs
        else if home != null then home.pkgs
        else import (flake.inputs.nixpkgs or <nixpkgs>) {}
      ]],
    },
    options = {
      nixos = {
        expr = let .. "if nixos != null then nixos.options else { }",
      },
      -- Standalone home-manager for this user, else the NixOS module's.
      ["home-manager"] = {
        expr = let .. [[
          if home != null then home.options
          else if nixos != null && nixos.options ? home-manager then
            nixos.options.home-manager.users.type.getSubOptions []
          else {}
        ]],
      },
    },
  }
end

---@type vim.lsp.Config
return {
  cmd = { "nixd" },
  filetypes = { "nix" },
  root_markers = { "flake.nix", ".git" },
  settings = {
    nixd = {
      -- conform formats Nix; this only serves lsp_fallback.
      formatting = { command = { "nixfmt" } },
    },
  },
  -- Package versions after package names. <leader>uh toggles them per buffer.
  on_attach = function(_, bufnr)
    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
  end,
  before_init = function(_, config)
    local root = config.root_dir
    if not root or vim.fn.filereadable(root .. "/flake.nix") == 0 then
      return -- not a flake: nixd keeps its <nixpkgs> defaults
    end
    config.settings.nixd = vim.tbl_deep_extend("force", config.settings.nixd, flake_settings(root))
  end,
}
