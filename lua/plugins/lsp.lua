-- yamlls picks the exact schema per document from apiVersion/kind (built-in kinds,
-- plus CRDs from the datree CRDs-catalog), but only for files mapped to "kubernetes".
-- So map each manifest buffer when yamlls attaches to it.
-- ponytail: detection runs once on attach; a new file gets its schema after :e
local function map_k8s(client, buf)
  local name = vim.api.nvim_buf_get_name(buf)
  local fname = vim.fs.basename(name)
  if fname:match("^kustomization%.ya?ml$") then
    return -- SchemaStore already covers kustomize files
  end
  local api, kind = false, false
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    if line:match("^sops:") or line:match("^kind:%s*Config%s*$") then
      return -- SOPS ciphertext fails the strict schema; a kubeconfig isn't a cluster resource
    end
    -- v1 or group/version; skips kustomize's `apiVersion: builtin` transformer configs
    api = api or line:match("^apiVersion:%s*v1%s*$") ~= nil or line:match("^apiVersion:%s*[%w.-]+/") ~= nil
    kind = kind or line:match("^kind:") ~= nil
  end
  if not (api and kind) then
    return
  end
  -- kustomize patches (listed as `path: <file>` in the sibling kustomization.yaml) are partial on purpose
  local ok, klines = pcall(vim.fn.readfile, vim.fs.joinpath(vim.fs.dirname(name), "kustomization.yaml"))
  vim.b[buf].k8s_patch = ok
    and vim.iter(klines):any(function(l)
      return l:match("^%s*%-?%s*path:%s*%.?/?" .. vim.pesc(fname) .. "%s*$") ~= nil
    end)
  local schemas = client.settings.yaml.schemas
  -- SchemaStore guesses by file name (cluster.yaml = RKE, alertmanager.yaml = Alertmanager config), never right
  -- for a manifest. ponytail: exact-name globs only, dropped for the whole yamlls session; fine unless a repo
  -- mixes both kinds of file
  for url, globs in pairs(schemas) do
    for _, g in ipairs(type(globs) == "table" and globs or { globs }) do
      if g:match("[^/]*$") == fname then
        schemas[url] = nil
        break
      end
    end
  end
  schemas.kubernetes = schemas.kubernetes or {}
  table.insert(schemas.kubernetes, vim.uri_from_bufnr(buf))
  client:notify("workspace/didChangeConfiguration", { settings = client.settings })
end

-- CRDs missing from the catalog (e.g. keycloak.hostzero.com) go unvalidated instead of erroring,
-- and kustomize patches don't need every required field.
local k8s_handlers = {
  ["textDocument/publishDiagnostics"] = function(err, res, ctx)
    local patch = vim.b[vim.uri_to_bufnr(res.uri)].k8s_patch
    res.diagnostics = vim.tbl_filter(function(d)
      return not (d.message:find("Unable to load schema", 1, true) or (patch and d.message:find("^Missing property")))
    end, res.diagnostics)
    vim.lsp.diagnostic.on_publish_diagnostics(err, res, ctx)
  end,
}

-- ltex's code actions are client-side commands. "Add to dictionary" writes to the spellfile (same list as zg),
-- so the word survives restarts. ponytail: disabled rules and hidden false positives last for the session only
local function ltex_cmd(key)
  return function(cmd, ctx)
    local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
    local arg, s = cmd.arguments[1], client.settings.ltex
    for lang, items in pairs(arg.words or arg.ruleIds or arg.falsePositives) do
      s[key] = s[key] or {}
      s[key][lang] = vim.list_extend(s[key][lang] or {}, items)
      if key == "dictionary" then
        vim.tbl_map(vim.cmd.spellgood, items)
      end
    end
    client:notify("workspace/didChangeConfiguration", { settings = client.settings })
  end
end

return {
  -- used by conform (markdown: prettier, typst: typstyle) and nvim-dap-python (debugpy), but no extra installs them
  { "mason-org/mason.nvim", opts = { ensure_installed = { "prettier", "typstyle", "debugpy" } } },
  {
    "mfussenegger/nvim-jdtls",
    opts = function(_, opts)
      -- jdtls's Maven bundle fails to load on Homebrew's Java 27; run it on 21 (macOS only, skipped elsewhere)
      if vim.fn.executable("/usr/libexec/java_home") == 1 then
        local home = vim.trim(vim.fn.system({ "/usr/libexec/java_home", "-v", "21" }))
        if vim.v.shell_error == 0 then
          table.insert(opts.cmd, "--java-executable=" .. home .. "/bin/java")
        end
      end
    end,
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- the kotlin extra still uses fwcd's server, which is deprecated and crashes on Java 21+
        kotlin_language_server = { enabled = false },
        kotlin_lsp = {}, -- JetBrains' official server, bundles its own JRE
        yamlls = { on_attach = map_k8s, handlers = k8s_handlers },
        helm_ls = { handlers = k8s_handlers }, -- runs its own yamlls on templates, same catalog misses
        -- LanguageTool grammar/spell checking, German by default. <leader>ut toggles de-DE/en-US.
        ltex_plus = {
          settings = {
            ltex = {
              language = "de-DE",
            },
          },
          before_init = function(_, config)
            local ok, lines = pcall(vim.fn.readfile, vim.o.spellfile)
            -- skip zw's bad words (word/!) and zug's commented-out lines
            local words = vim.tbl_filter(function(w)
              return not w:find("[#/]")
            end, ok and lines or {})
            config.settings.ltex.dictionary = { ["de-DE"] = words, ["en-US"] = words }
          end,
          commands = {
            ["_ltex.addToDictionary"] = ltex_cmd("dictionary"),
            ["_ltex.disableRules"] = ltex_cmd("disabledRules"),
            ["_ltex.hideFalsePositives"] = ltex_cmd("hiddenFalsePositives"),
          },
        },
      },
    },
  },
}
