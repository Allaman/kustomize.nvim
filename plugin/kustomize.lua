if vim.g.loaded_kustomize then
  return
end
vim.g.loaded_kustomize = true

local function run_complete(argLead)
  local config = require("kustomize.config")
  local choices = {}
  for key, _ in pairs(config.options.run) do
    table.insert(choices, key)
  end

  -- Filter options based on the current argument lead
  local filtered = vim.tbl_filter(function(option)
    return vim.startswith(option, argLead)
  end, choices)

  return filtered
end

vim.api.nvim_create_user_command("KustomizeRun", function(opts)
  local config = require("kustomize.config")
  local run = require("kustomize.run")
  local choice = opts.fargs[1]
  local cmd = config.options.run[choice].cmd
  local args = config.options.run[choice].args
  local timeout = config.options.run[choice].timeout or 5000
  run.run_checked(cmd, args, timeout)
end, {
  desc = "Run commands",
  nargs = 1,
  complete = run_complete, -- Use our completion function
})

vim.api.nvim_create_user_command("KustomizeListKinds", function(opts)
  local config = require("kustomize.config")
  local utils = require("kustomize.utils")
  local options = vim.tbl_extend("force", config.options, {
    kinds = utils.parse_and_merge_config(opts.args, config.options.kinds),
  })
  require("kustomize.kinds").list({ options = options })
end, {
  desc = "List 'kinds' of resources",
  nargs = "*",
})

vim.api.nvim_create_user_command("KustomizeBuild", function(opts)
  local config = require("kustomize.config")
  local utils = require("kustomize.utils")
  require("kustomize.build").build(utils.parse_and_merge_config(opts.args, config.options.build))
end, {
  desc = "Build kustomization.yaml file",
  nargs = "*",
})

vim.api.nvim_create_user_command("KustomizeListResources", function()
  require("kustomize.resources").list()
end, {
  desc = "Open a list with all resources in a kustomization.yaml",
  nargs = 0,
})

vim.api.nvim_create_user_command("KustomizePrintResources", function()
  require("kustomize.resources").print()
end, {
  desc = "Print all files in the current kustomization.yaml folder",
  nargs = 0,
})

vim.api.nvim_create_user_command("KustomizeValidate", function()
  local config = require("kustomize.config")
  local command = config.options.run["validate"]
  require("kustomize.run").run_checked(command.cmd, command.args, command.timeout or 5000)
end, {
  desc = "Run validate command",
  nargs = 0,
})

vim.api.nvim_create_user_command("KustomizeDeprecations", function()
  local config = require("kustomize.config")
  local command = config.options.run["deprecations"]
  require("kustomize.run").run_checked(command.cmd, command.args, command.timeout or 5000)
end, {
  desc = "Run deprecations command",
  nargs = 0,
})

for _, command in ipairs({
  "KustomizeBuild",
  "KustomizeListKinds",
  "KustomizeListResources",
  "KustomizePrintResources",
  "KustomizeValidate",
  "KustomizeDeprecations",
}) do
  vim.keymap.set("n", "<Plug>(" .. command .. ")", "<cmd>" .. command .. "<cr>", { desc = command })
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("kustomize", {}),
  pattern = "qf",
  callback = function()
    if require("kustomize.config").options.kinds.auto_close then
      require("kustomize.utils").set_loclist_close_mapping()
    end
  end,
})
