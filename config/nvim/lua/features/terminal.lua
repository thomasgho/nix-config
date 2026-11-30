-- Terminal in a full-screen float, toggled with <C-/>.
local snacks = require("lib.snacks")
local root = require("lib.root")

snacks.configure("styles", { terminal = require("lib.float") })
snacks.configure("terminal", {
    win = {
        position = "float",
        keys = {
            hide_slash = { "<C-/>", "hide", desc = "Hide Terminal", mode = "t" },
            hide_underscore = { "<c-_>", "hide", desc = "which_key_ignore", mode = "t" },
        },
    },
})

local function in_root() Snacks.terminal.focus(nil, { cwd = root.get() }) end

local map = vim.keymap.set
map("n", "<leader>fT", function() Snacks.terminal() end, { desc = "Terminal (cwd)" })
map("n", "<leader>ft", function() Snacks.terminal(nil, { cwd = root.get() }) end, { desc = "Terminal (Root Dir)" })
map({ "n", "t" }, "<c-/>", in_root, { desc = "Terminal (Root Dir)" })
map({ "n", "t" }, "<c-_>", in_root, { desc = "which_key_ignore" })
