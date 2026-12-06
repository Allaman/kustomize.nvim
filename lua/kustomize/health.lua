local M = {}

local utils = require("kustomize.utils")

local health = vim.health
local _ok = health.ok
local _warn = health.warn
local _error = health.error

local programs = {
  kustomize = {
    required = false,
    desc = "required for building Kubernetes manifests from a kustomization.yaml",
  },
  kubeconform = {
    required = false,
    desc = "required for validating Kubernetes manifests",
  },
  kubent = {
    required = false,
    desc = "required for checking Kubernetes manifests for deprecations",
  },
}

---collect option paths that do not exist in the defaults; user-defined `run` commands are allowed
---@param options table
---@param defaults table
---@param prefix string
---@param found string[]
---@return string[]
local function unknown_options(options, defaults, prefix, found)
  for key, value in pairs(options) do
    local path = prefix .. key
    local default = defaults[key]
    if default == nil then
      table.insert(found, path)
    elseif path ~= "run" and type(value) == "table" and type(default) == "table" and not vim.islist(default) then
      unknown_options(value, default, path .. ".", found)
    end
  end
  return found
end

local exec_not_found_template = "'%s' executable not found - %s"
local exec_found_template = "'%s' executable found"

M.check = function()
  vim.health.start("Configuration")
  local config = require("kustomize.config")
  local ok, err = pcall(config.validate, config.options)
  if ok then
    _ok("Option types are valid")
  else
    _error(tostring(err))
  end
  local unknown = unknown_options(config.options, config.defaults, "", {})
  if #unknown > 0 then
    _warn("Unknown options (typo?): " .. table.concat(unknown, ", "))
  else
    _ok("No unknown options")
  end

  vim.health.start("System configuration")

  if not utils.is_neovim_version_satisfied(11) then
    _warn("This config probably won't work very well with Neovim < 0.11")
  else
    _ok("This config will work with your Neovim version")
  end

  if not utils.is_module_available("luasnip") then
    _warn("this plugin (optionally) requires L3MON4D3/LuaSnip for LuaSnip integration")
  else
    _ok("L3MON4D3/LuaSnip found")
  end

  local ok, _ = pcall(require, "nvim-treesitter")
  if not ok then
    _error("this plugin requires nvim-treesitter/nvim-treesitter")
  else
    _ok("nvim-treesitter/nvim-treesitter found")
  end

  local ok, _ = pcall(require, "neo-tree")
  if not ok then
    _warn("this plugin can use nvim-neo-tree/neo-tree.nvim for better directory handling")
  else
    _ok("nvim-neo-tree/neo-tree.nvim found")
  end

  for k, v in pairs(programs) do
    if not utils.check_exec(k) then
      if v.required then
        _error(string.format(exec_not_found_template, k, v.desc))
      else
        _warn(string.format(exec_not_found_template, k, v.desc))
      end
    else
      _ok(string.format(exec_found_template, k))
    end
  end
end

return M
