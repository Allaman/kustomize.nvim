local config = require("kustomize.config")

if config.options.enable_key_mappings then
  for _, mapping in ipairs({
    { "<leader>kb", "<Plug>(KustomizeBuild)", "Kustomize build" },
    { "<leader>kk", "<Plug>(KustomizeListKinds)", "List kinds" },
    { "<leader>kl", "<Plug>(KustomizeListResources)", "List resources" },
    { "<leader>kp", "<Plug>(KustomizePrintResources)", "Print resources" },
    { "<leader>kv", "<Plug>(KustomizeValidate)", "Validate manifests" },
    { "<leader>kd", "<Plug>(KustomizeDeprecations)", "Check for deprecations" },
  }) do
    local lhs, plug, desc = unpack(mapping)
    if vim.fn.hasmapto(plug, "n") == 0 then
      vim.keymap.set("n", lhs, plug, { buffer = true, desc = desc })
    end
  end
end

if config.options.enable_lua_snip then
  local utils = require("kustomize.utils")
  if utils.is_module_available("luasnip") then
    require("luasnip_kustomize_snippets").load_snippets()
  else
    utils.error("Could not load L3MON4D3/LuaSnip")
  end
end
