local eq = MiniTest.expect.equality
local neq = MiniTest.expect.no_equality

local helpers = dofile(vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h") .. "/helpers.lua")
local child = MiniTest.new_child_neovim()

local want1 = {
  "apiVersion: v1",
  "kind: ServiceAccount",
  "metadata:",
  "  name: bar",
  "  namespace: foo",
  "---",
  "apiVersion: v1",
  "kind: ServiceAccount",
  "metadata:",
  "  name: bar2",
  "  namespace: foo",
}

local want2 = "no such file or directory"

describe("kustomize build", function()
  before_each(function()
    helpers.start(child)
  end)
  after_each(function()
    child.stop()
  end)
  it("valid kustomization.yaml", function()
    local err2, get2 =
      unpack(helpers.await(child, "kustomize.build", "_kustomize_build", "tests/kustomize/test_data/build/pass", {}))
    eq(err2, {})
    eq(get2, want1)
  end)

  it("missing resources", function()
    local err2, get2 =
      unpack(helpers.await(child, "kustomize.build", "_kustomize_build", "tests/kustomize/test_data/build/fail", {}))
    local err_string = table.concat(err2, "\n")
    local match = string.find(err_string, want2)
    neq(match, {})
    eq(get2, {})
  end)

  it("wrong additional argument", function()
    local additional_args = { "-foo" }
    local err3, _ = unpack(
      helpers.await(
        child,
        "kustomize.build",
        "_kustomize_build",
        "tests/kustomize/test_data/build/fail",
        additional_args
      )
    )
    eq(err3, { "Error: unknown shorthand flag: 'f' in -foo" })
  end)
end)
