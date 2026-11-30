-- Plugins. After add(specs), the listed plugins are loaded: from pack/prebuilt
-- where the build has put them there, through vim.pack elsewhere.
local M = {}

M.prebuilt = vim.uv.fs_stat(vim.fn.stdpath("data") .. "/site/pack/prebuilt") ~= nil

local locked = {}
if not M.prebuilt then
    local file = io.open(vim.fn.stdpath("config") .. "/nvim-pack-lock.json")
    if file then
        locked = vim.json.decode(file:read("*a")).plugins
        file:close()
    end
end

---@type table<string, true> names of the plugins added so far
M.added = {}

local function name(spec)
    spec = type(spec) == "string" and { src = spec } or spec
    return spec.name or spec.src:gsub("%.git$", ""):match("[^/]+$")
end

---@param specs (string|vim.pack.Spec)[]
function M.add(specs)
    if not M.prebuilt then
        local known = vim.iter(specs):all(function(spec) return locked[name(spec)] ~= nil end)
        vim.pack.add(specs, { confirm = not known })
    end
    for _, spec in ipairs(specs) do
        if M.prebuilt then
            vim.cmd.packadd({ name(spec), bang = vim.v.vim_did_init == 0 })
        end
        M.added[name(spec)] = true
    end
end

local queue = {}

---Run `fn` once start-up is over. Functions run in the order they were
---given, also those given while the queue is running. For what the first
---screen does not need, and for a feature's use of another feature's plugin.
---@param fn fun()
function M.later(fn)
    if queue then
        queue[#queue + 1] = fn
    else
        fn()
    end
end

vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = vim.schedule_wrap(function()
        local i = 1
        while queue[i] do
            local ok, err = xpcall(queue[i], debug.traceback)
            if not ok then
                vim.notify(err, vim.log.levels.ERROR)
            end
            i = i + 1
        end
        queue = nil
    end),
})

return M
