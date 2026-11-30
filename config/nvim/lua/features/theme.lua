-- The colour scheme: RRethy/base16-nvim with every colour given as a
-- terminal palette slot.
local pack = require("pack")
local hl = require("lib.hl")

pack.add({ "https://github.com/RRethy/base16-nvim" })

local colors = {}
for i = 0, 15 do
    local id = ("%02X"):format(i)
    colors["base" .. id] = hl.gui("base" .. id)
    colors["cterm" .. id] = hl.slot("base" .. id)
end
-- no groups for plugins that are not installed
require("base16-colorscheme").setup(colors, {
    telescope = false,
    indentblankline = false,
    notify = false,
    ts_rainbow = false,
    cmp = false,
    mini_completion = false,
})

-- The scheme blends its diff backgrounds, which a palette cannot express:
-- changed lines get the lighter background, removed text is red.
hl.set({
    PmenuThumb = { bg = "base03" },
    DiffAdd = { bg = "base01" },
    DiffChange = { bg = "base01" },
    DiffDelete = { fg = "base08", bg = "base01" },
    DiffText = { bg = "base02" },
    DiffTextAdd = { bg = "base02" },
})
