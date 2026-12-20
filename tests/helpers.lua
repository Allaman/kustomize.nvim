local M = {}

M.root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")

---start a child Neovim with the plugin on 'runtimepath'
---@param child MiniTest.child
function M.start(child)
  child.restart({ "-u", "NONE", "--noplugin" })
  child.lua("_G._TEST = true; vim.opt.runtimepath:append(...)", { M.root })
end

---run an async module function to completion in the child and return its results as a list
---Task:wait() in the test process would pump the event loop and start the next scheduled MiniTest case
---@param child MiniTest.child
---@param module string
---@param fn string
---@return any[]
function M.await(child, module, fn, ...)
  return child.lua(
    "local m, f = ...; return { vim.async.run(require(m)[f], select(3, ...)):wait() }",
    { module, fn, ... }
  )
end

return M
