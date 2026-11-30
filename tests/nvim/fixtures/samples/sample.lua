local M = {}

---@param name string
function M.greet(name)
    local count = 3
    for i = 1, count do
        print(("hello %s %d"):format(name, i))
    end
    return { ok = true, pattern = name:match("^%a+") }
end

return M
