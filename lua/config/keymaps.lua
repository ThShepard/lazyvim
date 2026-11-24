-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Cycle between German-only, English-only, and both (<leader>ud stays LazyVim's diagnostics toggle)
vim.keymap.set("n", "<leader>ue", function()
  local langs = vim.opt_local.spelllang:get()
  local cur = table.concat(langs, ",")
  local next = ({ ["de,en"] = "de", de = "en", en = "de,en" })[cur] or "de,en"
  vim.opt_local.spelllang = vim.split(next, ",")
  vim.notify("spelllang = " .. next)
end, { desc = "Cycle spell lang (de/en/both)" })

-- Toggle ltex language. <leader>ut is unused by LazyVim, so which-key shows this desc.
vim.keymap.set("n", "<leader>ut", function()
  for _, c in ipairs(vim.lsp.get_clients({ name = "ltex_plus" })) do
    local lang = vim.tbl_get(c.config.settings, "ltex", "language") or "de-DE"
    local next = lang == "de-DE" and "en-US" or "de-DE"
    c.config.settings.ltex.language = next
    c.notify("workspace/didChangeConfiguration", { settings = c.config.settings })
    vim.notify("ltex language = " .. next)
  end
end, { desc = "Toggle ltex language (de/en)" })
