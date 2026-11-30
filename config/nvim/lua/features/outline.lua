-- Symbol outline in a side window.
local pack = require("pack")
local hl = require("lib.hl")
local icons = require("lib.icons")

pack.add({ "https://github.com/hedyhli/outline.nvim" })

local symbol_icons = {}
for kind, symbol in pairs(require("outline.config").defaults.symbols.icons) do
    symbol_icons[kind] = { icon = icons.kinds[kind] or symbol.icon, hl = symbol.hl }
end

local kinds = {
    "Class",
    "Constructor",
    "Enum",
    "Field",
    "Function",
    "Interface",
    "Method",
    "Module",
    "Namespace",
    "Package",
    "Property",
    "Struct",
    "Trait",
}

require("outline").setup({
    outline_window = { width = 30, relative_width = true },
    symbol_folding = { autofold_depth = false },
    symbols = {
        icons = symbol_icons,
        filter = {
            default = kinds,
            markdown = false,
            help = false,
            lua = vim.tbl_filter(function(kind) return kind ~= "Package" end, kinds),
        },
    },
    keymaps = { up_and_jump = "<up>", down_and_jump = "<down>" },
})

hl.set({ OutlineGuides = { fg = "base03" }, OutlineFoldMarker = { fg = "base05" } })

vim.keymap.set("n", "<leader>cs", "<cmd>Outline<cr>", { desc = "Toggle Outline" })
