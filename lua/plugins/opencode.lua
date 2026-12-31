-- OpenCode integration (metal3d/opencode.nvim): opens the real OpenCode TUI in
-- a side split and drives it over the v2 HTTP API, like claudecode.nvim does
-- for Claude Code. Requires the opencode CLI (v2+) on PATH and curl.
--
-- Keymaps: the plugin's native action letters, moved from <leader>oc* to
-- <leader>ao* so they sit under the same <leader>a "+ai" group as Claude's
-- bindings. Claude already uses <leader>a{a,b,c,d,f,r,s,C}; the extra "o"
-- layer keeps the plugin's native letters (t, a, A, r, f, F, e, u, s, c, d, g)
-- without colliding with any of them.
-- Run :checkhealth opencode after first load.
return {
  "metal3d/opencode.nvim",
  event = "VeryLazy",
  ---@type opencode.Opts
  opts = {
    keys = {
      ["<leader>aot"] = "toggle", -- toggle the OpenCode panel
      ["<leader>aoa"] = "ask", -- ask about the context
      ["<leader>aor"] = "review", -- review @this
      ["<leader>aof"] = "fix", -- fix @diagnostics
      ["<leader>aoF"] = "fix_this", -- fix the diagnostic under the cursor
      ["<leader>aoe"] = "explain", -- explain @this
      ["<leader>aou"] = "audit", -- audit @this
      ["<leader>aos"] = "session", -- switch session
      ["<leader>aod"] = "diff", -- session diff
      ["<leader>aog"] = "commit", -- propose a commit plan
    },
  },
  config = function(_, opts)
    require("opencode").setup(opts)

    -- append and the action palette are not palette ids, so the plugin's
    -- keys table cannot map them; bind them here with proper descriptions.
    local oc = require("opencode")
    vim.keymap.set({ "n", "x" }, "<leader>aoA", function()
      oc.append()
    end, { desc = "opencode: add context to the prompt" })
    vim.keymap.set("n", "<leader>aoc", function()
      oc.command()
    end, { desc = "opencode: action palette" })

    -- Name the <leader>ao prefix in which-key (the plugin only labels its
    -- own <leader>oc prefix). which-key loads earlier in the same VeryLazy
    -- event, so it is ready by now; pcall just keeps this safe if it is not.
    local ok, wk = pcall(require, "which-key")
    if ok then
      wk.add({ { "<leader>ao", group = "+opencode" } })
    end
  end,
}
