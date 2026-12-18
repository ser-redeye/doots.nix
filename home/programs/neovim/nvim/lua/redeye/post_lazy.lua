-- LSP activation (references lsp/<filename>
vim.lsp.enable({
  "clangd",
  "lua-language-server",
  "marksman",
  "rust-analyzer",
})

local nix_lsp = vim.g.nix_tools and "nixd" or "nil"
if vim.fn.executable(nix_lsp) == 1 then
  vim.lsp.enable(nix_lsp)
end
