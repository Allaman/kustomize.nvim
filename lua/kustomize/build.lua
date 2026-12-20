local utils = require("kustomize.utils")
local ui = require("kustomize.ui")
local M = {}

---run 'kustomize build' in the provided directory
---@async
---@param dirName string
---@param additional_args table
---@return table
---@return table
local function kustomize_build(dirName, additional_args)
  local cmd = vim.list_extend({ "kustomize", "build", "." }, additional_args)
  local result = utils.system(cmd, { cwd = dirName, text = true })
  local err = vim.split(result.stderr or "", "\n", { trimempty = true })
  local out = vim.split(result.stdout or "", "\n", { trimempty = true })
  return err, out
end

---run kustomize_build and display the result in a new buffer
M.build = function(config)
  if not utils.check_exec("kustomize") then
    utils.error("kustomize was not found on your PATH")
    return
  end
  local bufName = vim.api.nvim_buf_get_name(0)
  local dirName = vim.fs.dirname(bufName)
  if dirName == nil then
    return
  end
  local additional_args = config.additional_args or {}
  vim.async
    .run(function()
      local err, manifest = kustomize_build(dirName, additional_args)
      -- https://stackoverflow.com/questions/1252539/most-efficient-way-to-determine-if-a-lua-table-is-empty-contains-no-entries
      if next(err) ~= nil then
        local err_msg = table.concat(err, "\n")
        if err_msg:match("^# Warning") then
          utils.warn(err_msg)
        else
          utils.error("Failed with error " .. err_msg)
          return
        end
      end
      ui.display_output(manifest, config.ui)
    end)
    :raise_on_error()
end

if _TEST then
  -- export function only for unit testing
  M._kustomize_build = kustomize_build
end

return M
