local M = {}

---@param opts? KustomizeConfig
M.setup = function(opts)
  vim.validate("opts", opts, "table", true)
  local config = require("kustomize.config")
  config.options = vim.tbl_deep_extend("force", config.options, opts or {})
  config.validate(config.options)
end

return M
