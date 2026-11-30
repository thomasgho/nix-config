vim.loader.enable()

require("core.options")
require("core.keymaps")
require("core.autocmds")

-- Every file in lua/features is one feature. These are needed for the first
-- screen or before the first file is read, in this order; the others are
-- loaded right after start-up.
local first = {
    "theme",
    "ui",
    "dashboard",
    "statusline",
    "statuscolumn",
    "session",
    "treesitter",
    "notes",
    "zotero",
    "lean",
    "rust",
}

local dir = vim.fn.stdpath("config") .. "/lua/features"
local rest = {}
for file in vim.fs.dir(dir) do
    local name = file:match("^(.+)%.lua$")
    if name and not vim.list_contains(first, name) then
        rest[#rest + 1] = name
    end
end
table.sort(rest)

-- queued before the first features, so that it runs before anything they defer
require("pack").later(function()
    for _, name in ipairs(rest) do
        require("features." .. name)
    end
end)

for _, name in ipairs(first) do
    if vim.uv.fs_stat(("%s/%s.lua"):format(dir, name)) then
        require("features." .. name)
    end
end
