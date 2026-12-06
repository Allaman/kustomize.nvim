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
    eq(child.lua_get("_G.errors"), {})
    eq(child.lua_get([[require("kustomize.config").options.build.additional_args]]), {})
  end)

  it("runs KustomizeValidate with the configured timeout", function()
    start()
    child.cmd("edit " .. root .. "/tests/kustomize/test_data/validate/pass.yaml")
    MiniTest.expect.no_error(function()
      child.cmd("KustomizeValidate")
    end)
  end)
end)
