-- Start screen.
local pack = require("pack")
local snacks = require("lib.snacks")

local header = [[
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣀⣀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⣿⠃⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⣀⣀⣀⣀⣠⠨⠃⠆⢸⣿⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⢀⣤⠞⡿⢯⡀⢰⡎⡘⢀⣨⣡⡼⠛⢉⠀⠉⠐⢄⠀⠀⠀⠀⠀⠀
⠀⡜⣿⠀⠲⣾⣣⠸⠶⢶⢛⣪⣽⠃⢠⣖⢃⢄⣼⢣⢂⠀⠀⠀⠀⠀
⠀⣅⡿⠴⠙⠉⠉⠁⠀⣿⣿⣿⣇⠀⠘⢯⠜⠀⡻⠽⠘⠀⠀⠀⠀⠀
⠀⠅⡇⠐⠀⠀⠀⠀⠀⢻⣿⣿⣿⡀⠔⠸⢜⢑⣸⠷⡱⠀⠀⠀⠀⠀
⠀⠀⡇⠠⡀⣶⣾⡶⠶⠾⢿⣿⣿⣷⣄⡀⠀⢻⢁⡰⠁⠀⠀⠀⠀⠀
⣀⠄⣇⣀⡀⢉⡏⠹⡄⠀⠀⢿⣿⣿⣿⣿⣿⣿⣥⡈⢆⠀⠀⠀⠀⠀
⣿⣿⣷⣔⣛⢛⠮⠟⠧⠄⠀⢨⡜⡽⣿⣿⡿⣛⣷⣶⣞⠒⡆⠀⠀⠀
⠿⠿⢿⡟⣿⡿⣿⣶⣥⠀⢠⢀⣚⣵⣿⣿⣿⣿⣧⣽⣿⣭⣿⣬⣶⣆
⠀⠀⠸⢁⣿⣟⣹⢿⣷⣸⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣼⣿⡿
⠀⠀⠀⠉⠋⢮⣾⡞⣿⣯⡿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣏⠉⠀⠀⠉⠁
⠀⠀⠀⠀⠀⠀⠀⠙⢌⣿⡷⠻⠛⠛⠛⠛⠛⠛⠉⠉⠉⠀⠀⠀⠀⠀]]

local function startup()
    local usage = vim.uv.getrusage()
    local ms = (usage.utime.sec + usage.stime.sec) * 1000 + (usage.utime.usec + usage.stime.usec) / 1000
    return {
        align = "center",
        text = {
            { "\u{26a1} Neovim loaded ", hl = "footer" },
            { tostring(vim.tbl_count(pack.added)), hl = "special" },
            { " plugins in ", hl = "footer" },
            { ("%.2fms"):format(ms), hl = "special" },
        },
    }
end

snacks.configure("dashboard", {
    enabled = true,
    preset = {
        header = header,
        keys = {
            { icon = "\u{f15b} ", key = "n", desc = "New File", action = ":ene | startinsert" },
            { icon = "\u{f002} ", key = "f", desc = "Find File", action = ":lua Snacks.picker.files()" },
            { icon = "\u{f022} ", key = "g", desc = "Find Text", action = ":lua Snacks.picker.grep()" },
            { icon = "\u{f0c5} ", key = "r", desc = "Recent Files", action = ":lua Snacks.picker.recent()" },
            {
                icon = "\u{e348} ",
                key = "s",
                desc = "Restore Session",
                action = ":lua require('persistence').load()",
                enabled = function() return pcall(require, "persistence") end,
            },
            { icon = "\u{f426} ", key = "q", desc = "Quit", action = ":qa" },
        },
    },
    sections = {
        { section = "header" },
        { section = "keys", gap = 1, padding = 1 },
        startup,
    },
})
