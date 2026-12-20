local utils = require("kustomize.utils")
local M = {}

---run cmd with args against the current buffer's file
---@async
---@param cmd string
---@param args table
---@param timeout number
---@return table
---@return table
M.run = function(cmd, args, timeout)
  if not utils.check_exec(cmd) then
    return { "cmd was not found on path" }, {}
  end

  local file_to_validate
  local tmpFile = utils.create_temp_file_string("yaml")
  local bufName = vim.api.nvim_buf_get_name(0)
  local stat = vim.uv.fs_stat(bufName)
  local is_file = stat ~= nil and stat.type == "file"

  if is_file then
    -- file exists on disk
    file_to_validate = vim.fn.fnamemodify(bufName, ":p")
  else
    -- if buffer content is not file on disk
    file_to_validate = tmpFile
    utils.create_file_from_current_buffer_content(tmpFile)
  end

  -- copy args so concurrent runs do not share the appended file name
  local sys_args = vim.list_extend(vim.list_extend({}, args), { file_to_validate })

  utils.info("Running: " .. cmd .. " " .. vim.inspect(sys_args) .. "timeout: " .. timeout)
  local result = utils.system(vim.list_extend({ cmd }, sys_args), { text = true, timeout = timeout })
  local err = vim.split(result.stderr or "", "\n", { trimempty = true })
  local out = vim.split(result.stdout or "", "\n", { trimempty = true })

  if not is_file then
    utils.delete_file(tmpFile)
  end

  return err, out
end

M.run_checked = function(cmd, args, timeout)
  vim.async
    .run(function()
      local err, out = M.run(cmd, args, timeout)

      if next(err) ~= nil then
        local err_msg = table.concat(err, "\n")
        utils.error("Failed " .. cmd .. " with:\n" .. err_msg)
      elseif next(out) ~= nil then
        local out_msg = table.concat(out, "\n")
        utils.warn("Output from " .. cmd .. ":\n" .. out_msg)
      elseif next(out) == nil then
        utils.info("No output captured from " .. cmd)
      end
    end)
    :raise_on_error()
end

return M
