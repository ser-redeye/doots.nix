---@brief
---
--- [nil](https://github.com/oxalica/nil)
---
--- A new language server for Nix Expression Language.
---
--- INFO: Used on hosts without Nix, where mason builds it;
--- hosts where Neovim comes from home-manager use nixd instead.

---@type vim.lsp.Config
return {
  cmd = { "nil" },
  filetypes = { "nix" },
  root_markers = { "flake.nix", ".git" },
  settings = {
    ["nil"] = {
      formatting = { command = { "nixfmt" } },
    },
  },
}
