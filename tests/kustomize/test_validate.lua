local eq = MiniTest.expect.equality

local helpers = dofile(vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h") .. "/helpers.lua")
local child = MiniTest.new_child_neovim()
local validation = require("kustomize.config").options.run.validate

-- kubeconform downloads schemas, which can take several seconds
local timeout = 30000

describe("validate", function()
  before_each(function()
    helpers.start(child)
  end)
  after_each(function()
    child.stop()
  end)
  it("valid Kubernetes deployment", function()
    table.insert(validation.args, "tests/kustomize/test_data/validate/pass.yaml")
    local _, out = unpack(helpers.await(child, "kustomize.run", "run", validation.cmd, validation.args, timeout))
    table.remove(validation.args)
    eq(out, {})
  end)

  it("invalid Kubernetes deployment", function()
    table.insert(validation.args, "tests/kustomize/test_data/validate/fail.yaml")
    local _, out = unpack(helpers.await(child, "kustomize.run", "run", validation.cmd, validation.args, timeout))
    table.remove(validation.args)
    -- the exact wording differs between kubeconform versions
    eq(#out, 1)
    eq(out[1]:find("fail.yaml - Deployment nginx-deployment is invalid", 1, true) ~= nil, true)
    eq(out[1]:find("'labels' not allowed", 1, true) ~= nil, true)
  end)
end)
