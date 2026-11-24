return {
  "esmuellert/codediff.nvim",
  cmd = "CodeDiff",
  opts = {
    -- swapped from the defaults so <leader>e toggles the explorer, as it does in LazyVim
    keymaps = { view = { toggle_explorer = "<leader>e", focus_explorer = "<leader>b" } },
  },
}
