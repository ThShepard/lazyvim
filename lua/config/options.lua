-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Spell check German + English at once. LazyVim turns spell on for
-- markdown/text/typst/gitcommit; <leader>us toggles it elsewhere.
vim.opt.spelllang = { "de", "en" }
-- One word list for both languages, whatever spelllang is. zg writes here; ltex reads it too (plugins/lsp.lua).
vim.opt.spellfile = vim.fn.stdpath("config") .. "/spell/words.utf-8.add"
