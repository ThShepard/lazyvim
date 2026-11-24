-- ltex-ls (LanguageTool) grammar/spell checking, German by default.
-- <leader>ul toggles the active language between de-DE and en-US.
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ltex = {
          settings = {
            ltex = {
              language = "de-DE",
            },
          },
        },
      },
    },
  },
}
