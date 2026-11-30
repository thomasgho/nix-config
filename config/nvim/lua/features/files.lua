-- File manager (yazi) and quick file marks (harpoon).
local pack = require("pack")
require("lib.snacks")

pack.add({
    "https://github.com/nvim-lua/plenary.nvim",
    "https://github.com/mikavilpas/yazi.nvim",
    { src = "https://github.com/ThePrimeagen/harpoon", version = "harpoon2" },
})

local map = vim.keymap.set

if vim.fn.executable("yazi") == 1 then
    require("yazi").setup({
        open_for_directories = true,
        keymaps = {
            show_help = "<f1>",
            open_file_in_vertical_split = "<c-v>",
            open_file_in_horizontal_split = "<c-x>",
            open_file_in_tab = "<c-t>",
        },
        floating_window_scaling_factor = 1.0,
        yazi_floating_window_border = require("lib.float").border,
        integrations = {
            grep_in_directory = function(directory) Snacks.picker.grep({ cwd = directory }) end,
            grep_in_selected_files = function(selected_files) Snacks.picker.grep({ dirs = selected_files }) end,
        },
    })

    map("n", "<leader>e", "<cmd>Yazi<cr>", { desc = "Explorer (root)" })
    map("n", "<leader>E", "<cmd>Yazi cwd<cr>", { desc = "Explorer (cwd)" })
    map("n", "<leader>fe", "<cmd>Yazi<cr>", { desc = "Explorer (root)" })
    map("n", "<leader>fE", "<cmd>Yazi cwd<cr>", { desc = "Explorer (cwd)" })
    map("n", "<c-up>", "<cmd>Yazi toggle<cr>", { desc = "Resume yazi session" })
end

local harpoon = require("harpoon")
harpoon:setup({ settings = { save_on_toggle = true } })

map("n", "<leader>H", function() harpoon:list():add() end, { desc = "Harpoon File" })
map("n", "<leader>h", function() harpoon.ui:toggle_quick_menu(harpoon:list()) end, { desc = "Harpoon Quick Menu" })
for i = 1, 3 do
    map("n", "<leader>" .. i, function() harpoon:list():select(i) end, { desc = "Harpoon to File " .. i })
end
