-- LSP Manager
return {
  "williamboman/mason-lspconfig.nvim",
  dependencies = { { "williamboman/mason.nvim", opts = {} } },
  opts = {
    ensure_installed = { "bashls", "neocmake" },
    automatic_enable = false,
  },
}
