-- Refactorings: extract, inline, debug prints.
local pack = require("pack")

pack.add({
    "https://github.com/lewis6991/async.nvim",
    "https://github.com/ThePrimeagen/refactoring.nvim",
})

require("refactoring").setup()

local function refactor(name)
    return function() return require("refactoring")[name]() end
end

local map = vim.keymap.set
local nx, expr = { "n", "x" }, true
map(nx, "<leader>r", "", { desc = "+refactor" })
map(nx, "<leader>rs", refactor("select_refactor"), { desc = "Select Refactor" })
map(nx, "<leader>ri", refactor("inline_var"), { desc = "Inline Variable", expr = expr })
map(nx, "<leader>rf", refactor("extract_func"), { desc = "Extract Function", expr = expr })
map(nx, "<leader>rF", refactor("extract_func_to_file"), { desc = "Extract Function To File", expr = expr })
map(nx, "<leader>rx", refactor("extract_var"), { desc = "Extract Variable", expr = expr })
map(
    "n",
    "<leader>rP",
    function() return require("refactoring.debug").print_loc({ output_location = "below" }) end,
    { desc = "Debug Print Location", expr = expr }
)
map(
    nx,
    "<leader>rp",
    function() return require("refactoring.debug").print_var({ output_location = "below" }) .. "iw" end,
    { desc = "Debug Print Variable", expr = expr }
)
map(
    "n",
    "<leader>rc",
    function() return require("refactoring.debug").cleanup({ restore_view = true }) .. "ag" end,
    { desc = "Debug Cleanup", expr = expr }
)
