-- Highlight groups by palette slot. Colours are named by their base16 name;
-- the generated module nixcfg.theme says which terminal slot holds each one.
-- Groups set here are applied at once and again after a colour scheme loads.
local theme = require("nixcfg.theme")

local M = {}
local groups = {}

---@param name string base16 name, e.g. "base0D"
---@return integer slot terminal palette slot
function M.slot(name) return (assert(theme.slots[name], name)) end

--- The gui value of a colour. Never displayed; plugins that only accept a
--- gui colour get it together with the slot.
---@param name string base16 name
function M.gui(name) return (assert(theme.hex[name], name)) end

local function resolve(spec)
    if type(spec) == "string" then
        return { link = spec }
    end
    local hl = vim.deepcopy(spec)
    if spec.fg then
        hl.fg, hl.ctermfg = M.gui(spec.fg), M.slot(spec.fg)
    end
    if spec.bg then
        hl.bg, hl.ctermbg = M.gui(spec.bg), M.slot(spec.bg)
    end
    return hl
end

---@param specs table<string, string|table> group -> link target, or attributes with base16 names as fg/bg
function M.set(specs)
    for name, spec in pairs(specs) do
        groups[name] = spec
        vim.api.nvim_set_hl(0, name, resolve(spec))
    end
end

local derived = {}

--- A group with the foreground of `group` on a palette background, for text
--- drawn inside a bar. Returns its name.
---@param group string
---@param bg string base16 name
function M.on(group, bg)
    local name = ("On_%s_%s"):format(bg, group)
    if not derived[name] then
        local spec = vim.api.nvim_get_hl(0, { name = group, link = false })
        spec.bg, spec.ctermbg = M.gui(bg), M.slot(bg)
        vim.api.nvim_set_hl(0, name, spec)
        derived[name] = true
    end
    return name
end

vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("lib_hl", { clear = true }),
    callback = function()
        derived = {}
        M.set(groups)
    end,
})

return M
