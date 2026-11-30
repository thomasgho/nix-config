-- Project-wide search and replace, and TODO comments.
local pack = require("pack")
local hl = require("lib.hl")

pack.add({
    "https://github.com/MagicDuck/grug-far.nvim",
    "https://github.com/nvim-lua/plenary.nvim",
    "https://github.com/folke/todo-comments.nvim",
})

local map = vim.keymap.set

require("grug-far").setup({ headerMaxWidth = 80 })

hl.set({
    GrugFarResultsAddIndicator = "Added",
    GrugFarResultsRemoveIndicator = "Removed",
    GrugFarResultsChangeIndicator = "Changed",
})

map({ "n", "x" }, "<leader>sr", function()
    local ext = vim.bo.buftype == "" and vim.fn.expand("%:e")
    require("grug-far").open({
        transient = true,
        prefills = { filesFilter = ext and ext ~= "" and "*." .. ext or nil },
    })
end, { desc = "Search and Replace" })

require("todo-comments").setup()

-- palette colours; todo-comments derives its own from other groups
local keywords = {
    FIX = "base08",
    TODO = "base0D",
    HACK = "base0E",
    WARN = "base0E",
    PERF = "base08",
    NOTE = "base0C",
    TEST = "base08",
}
local groups = {}
for keyword, color in pairs(keywords) do
    groups["TodoBg" .. keyword] = { fg = "base00", bg = color, bold = true }
    groups["TodoFg" .. keyword] = { fg = color }
    groups["TodoSign" .. keyword] = { fg = color, bg = "base00" }
end
hl.set(groups)

map("n", "]t", function() require("todo-comments").jump_next() end, { desc = "Next Todo Comment" })
map("n", "[t", function() require("todo-comments").jump_prev() end, { desc = "Previous Todo Comment" })
-- the same lists in Trouble, where it is installed
pack.later(function()
    if vim.fn.exists(":Trouble") == 2 then
        map("n", "<leader>xt", "<cmd>Trouble todo toggle<cr>", { desc = "Todo (Trouble)" })
        map(
            "n",
            "<leader>xT",
            "<cmd>Trouble todo toggle filter = {tag = {TODO,FIX,FIXME}}<cr>",
            { desc = "Todo/Fix/Fixme (Trouble)" }
        )
    end
end)
map("n", "<leader>st", function() Snacks.picker.todo_comments() end, { desc = "Todo" })
map(
    "n",
    "<leader>sT",
    function() Snacks.picker.todo_comments({ keywords = { "TODO", "FIX", "FIXME" } }) end,
    { desc = "Todo/Fix/Fixme" }
)
