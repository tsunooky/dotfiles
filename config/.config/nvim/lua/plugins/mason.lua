-- LSP Manager
return {
  "mason-org/mason-lspconfig.nvim",
  dependencies = { { "mason-org/mason.nvim", opts = {} } },
  opts = {
    ensure_installed = { "bashls", "neocmake" },
    automatic_enable = false,
  },
}
