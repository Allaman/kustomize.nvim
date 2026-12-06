local M = {}

---@param opts? KustomizeConfig
M.setup = function(opts)
  local config = require("kustomize.config")
  config.options = vim.tbl_deep_extend("force", config.options, opts or {})
end

return M
