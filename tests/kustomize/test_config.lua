local eq = MiniTest.expect.equality

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
local child = MiniTest.new_child_neovim()

local function start()
  child.restart({ "-u", "NONE", "--noplugin" })
  child.lua("vim.opt.runtimepath:append(...)", { root })
end

local function health_lines()
  child.cmd("checkhealth kustomize")
  return table.concat(child.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
end

describe("config", function()
  after_each(function()
    child.stop()
  end)

  it("setup() rejects options with a wrong type", function()
    start()
    MiniTest.expect.error(function()
      child.lua([[require("kustomize").setup({ enable_key_mappings = "yes" })]])
    end, "enable_key_mappings: expected boolean")
  end)

  it("setup() accepts custom run commands", function()
    start()
    MiniTest.expect.no_error(function()
      child.lua([[require("kustomize").setup({ run = { trivy = { cmd = "trivy", args = {}, timeout = 1000 } } })]])
    end)
  end)

  it("checkhealth reports unknown options", function()
    start()
    child.lua(
      [[require("kustomize").setup({ kinds = { show_lines = true }, run = { trivy = { cmd = "trivy", args = {} } } })]]
    )
    local out = health_lines()
    eq(out:find("Unknown options (typo?): kinds.show_lines", 1, true) ~= nil, true)
    eq(out:find("trivy", 1, true), nil)
  end)
end)
