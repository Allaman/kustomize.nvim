local eq = MiniTest.expect.equality

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
local child = MiniTest.new_child_neovim()

local function start(pre)
  child.restart({ "-u", "NONE", "--noplugin" })
  child.lua("vim.opt.runtimepath:append(...)", { root })
  if pre then
    child.lua(pre)
  end
  child.cmd("runtime plugin/kustomize.lua")
end

local function loaded_kustomize_modules()
  return child.lua([[
    local mods = {}
    for name, _ in pairs(package.loaded) do
      if name:match("^kustomize") then
        table.insert(mods, name)
      end
    end
    return mods
  ]])
end

describe("plugin", function()
  after_each(function()
    child.stop()
  end)

  it("does not require any module at startup", function()
    start()
    eq(loaded_kustomize_modules(), {})
  end)

  it("defines user commands at startup", function()
    start()
    eq(child.fn.exists(":KustomizeBuild"), 2)
    eq(child.fn.exists(":KustomizeListKinds"), 2)
    eq(child.fn.exists(":KustomizeRun"), 2)
  end)

  it("can be disabled with vim.g.loaded_kustomize", function()
    start("vim.g.loaded_kustomize = true")
    eq(child.fn.exists(":KustomizeBuild"), 0)
  end)

  it("accepts command arguments without setup() and keeps the config unchanged", function()
    start()
    child.lua([[
      _G.errors = {}
      vim.notify = function(msg, level)
        if level == vim.log.levels.ERROR then
          table.insert(_G.errors, msg)
        end
      end
    ]])
    child.cmd("edit " .. root .. "/tests/kustomize/test_data/build/pass/kustomization.yaml")
    child.cmd("KustomizeBuild additional_args=--load-restrictor=LoadRestrictionsRootOnly")
    child.lua("vim.wait(10000, function() return #vim.api.nvim_list_wins() > 1 or #_G.errors > 0 end)")
    eq(child.lua_get("_G.errors"), {})
    eq(#child.api.nvim_list_wins(), 2)
    eq(child.lua_get([[require("kustomize.config").options.build.additional_args]]), {})
  end)

  it("runs KustomizeValidate with the configured timeout", function()
    start()
    child.lua([[
      _G.messages = {}
      vim.notify = function(msg)
        table.insert(_G.messages, msg)
      end
    ]])
    child.cmd("edit " .. root .. "/tests/kustomize/test_data/validate/pass.yaml")
    child.cmd("KustomizeValidate")
    child.lua("vim.wait(30000, function() return #_G.messages > 1 end)")
    eq(child.lua_get("_G.messages[2]"), "No output captured from kubeconform")
  end)

  it("defines <Plug> mappings at startup", function()
    start()
    eq(child.fn.maparg("<Plug>(KustomizeBuild)", "n"), "<Cmd>KustomizeBuild<CR>")
  end)

  it("sets buffer-local default mappings in yaml buffers", function()
    start("vim.cmd('filetype plugin on')")
    child.cmd("edit " .. root .. "/tests/kustomize/test_data/validate/pass.yaml")
    local map = child.fn.maparg("<leader>kb", "n", false, true)
    eq({ map.rhs, map.buffer }, { "<Plug>(KustomizeBuild)", 1 })
  end)

  it("skips default mappings when disabled in setup()", function()
    start("vim.cmd('filetype plugin on'); require('kustomize').setup({ enable_key_mappings = false })")
    child.cmd("edit " .. root .. "/tests/kustomize/test_data/validate/pass.yaml")
    eq(child.fn.maparg("<leader>kb", "n"), "")
  end)

  it("skips a default mapping when the user mapped its <Plug>", function()
    start("vim.cmd('filetype plugin on'); vim.keymap.set('n', '<leader>x', '<Plug>(KustomizeBuild)')")
    child.cmd("edit " .. root .. "/tests/kustomize/test_data/validate/pass.yaml")
    eq(child.fn.maparg("<leader>kb", "n"), "")
    eq(child.fn.maparg("<leader>kk", "n"), "<Plug>(KustomizeListKinds)")
  end)

  it("maps <CR> in the Kustomize loclist when kinds.auto_close is set", function()
    start("require('kustomize').setup({ kinds = { auto_close = true } })")
    child.lua([[
      vim.fn.setloclist(0, {}, " ", { title = "Kustomize", items = { { bufnr = 1, lnum = 1, text = "x" } } })
      vim.cmd("lopen")
    ]])
    eq(child.fn.maparg("<CR>", "n"), "<CR>:lclose<CR>")
  end)
end)
