-- Interface: messages and command line, key hints, icons, indent guides,
-- smooth scrolling, scrollbar, and the <leader>u toggles.
local pack = require("pack")
local hl = require("lib.hl")
local snacks = require("lib.snacks")

pack.add({
    "https://github.com/nvim-mini/mini.nvim",
    "https://github.com/MunifTanjim/nui.nvim",
    "https://github.com/folke/noice.nvim",
    "https://github.com/folke/which-key.nvim",
    "https://github.com/lewis6991/satellite.nvim",
})

local map = vim.keymap.set

-- icons -------------------------------------------------------------------

require("mini.icons").setup({
    file = {
        [".keep"] = { glyph = "\u{f02a2}", hl = "MiniIconsGrey" },
        ["devcontainer.json"] = { glyph = "\u{f4b7}", hl = "MiniIconsAzure" },
    },
    filetype = {
        dotenv = { glyph = "\u{eb52}", hl = "MiniIconsYellow" },
    },
})
-- plugins that ask for nvim-web-devicons get mini.icons
package.preload["nvim-web-devicons"] = function()
    require("mini.icons").mock_nvim_web_devicons()
    return package.loaded["nvim-web-devicons"]
end

-- snacks modules ----------------------------------------------------------

for _, module in ipairs({ "bigfile", "quickfile", "indent", "input", "notifier", "scope", "scroll" }) do
    snacks.configure(module, { enabled = true })
end
-- floats are opaque: blending leaves the palette
snacks.configure("styles", { notification = { wo = { winblend = 0 } } })

map("n", "<leader>n", function() Snacks.picker.notifications() end, { desc = "Notification History" })
map("n", "<leader>un", function() Snacks.notifier.hide() end, { desc = "Dismiss All Notifications" })
map("n", "<leader>.", function() Snacks.scratch() end, { desc = "Toggle Scratch Buffer" })
map("n", "<leader>S", function() Snacks.scratch.select() end, { desc = "Select Scratch Buffer" })
map("n", "<leader>dps", function() Snacks.profiler.scratch() end, { desc = "Profiler Scratch Buffer" })

local toggle = Snacks.toggle
toggle.option("spell", { name = "Spelling" }):map("<leader>us")
toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
toggle.option("relativenumber", { name = "Relative Number" }):map("<leader>uL")
toggle.diagnostics():map("<leader>ud")
toggle.line_number():map("<leader>ul")
toggle.option("conceallevel", { off = 0, on = 2, name = "Conceal Level" }):map("<leader>uc")
toggle.option("showtabline", { off = 0, on = 2, name = "Tabline" }):map("<leader>uA")
toggle.treesitter():map("<leader>uT")
toggle.dim():map("<leader>uD")
toggle.animate():map("<leader>ua")
toggle.indent():map("<leader>ug")
toggle.scroll():map("<leader>uS")
toggle.inlay_hints():map("<leader>uh")
toggle.profiler():map("<leader>dpp")
toggle.profiler_highlights():map("<leader>dph")
toggle.zoom():map("<leader>wm"):map("<leader>uZ")
toggle.zen():map("<leader>uz")

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("ui_run_lua", { clear = true }),
    pattern = "lua",
    callback = function(ev)
        map({ "n", "x" }, "<localleader>r", function() Snacks.debug.run() end, { desc = "Run Lua", buffer = ev.buf })
    end,
})

-- messages, command line, notifications -----------------------------------

require("noice").setup({
    lsp = {
        override = {
            ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
            ["vim.lsp.util.stylize_markdown"] = true,
        },
    },
    routes = {
        {
            -- "written", undo and redo messages
            filter = {
                event = "msg_show",
                any = { { find = "%d+L, %d+B" }, { find = "; after #%d+" }, { find = "; before #%d+" } },
            },
            view = "mini",
        },
        {
            -- nothing has been copied yet; wl-paste calls that an error
            filter = { event = "msg_show", find = "^clipboard: error: Nothing is copied" },
            opts = { skip = true },
        },
    },
    views = { mini = { win_options = { winblend = 0 } } },
    presets = {
        bottom_search = true,
        command_palette = true,
        long_message_to_split = true,
        inc_rename = true,
    },
})

hl.set({ NoiceFormatProgressDone = "Search" })

map("n", "<leader>sn", "", { desc = "+noice" })
map("c", "<S-Enter>", function() require("noice").redirect(vim.fn.getcmdline()) end, { desc = "Redirect Cmdline" })
map("n", "<leader>snl", function() require("noice").cmd("last") end, { desc = "Noice Last Message" })
map("n", "<leader>snh", function() require("noice").cmd("history") end, { desc = "Noice History" })
map("n", "<leader>sna", function() require("noice").cmd("all") end, { desc = "Noice All" })
map("n", "<leader>snd", function() require("noice").cmd("dismiss") end, { desc = "Dismiss All" })
map("n", "<leader>snt", function() require("noice").cmd("pick") end, { desc = "Noice Picker" })
map({ "i", "n", "s" }, "<c-f>", function()
    if not require("noice.lsp").scroll(4) then
        return "<c-f>"
    end
end, { silent = true, expr = true, desc = "Scroll Forward" })
map({ "i", "n", "s" }, "<c-b>", function()
    if not require("noice.lsp").scroll(-4) then
        return "<c-b>"
    end
end, { silent = true, expr = true, desc = "Scroll Backward" })

-- key hints ---------------------------------------------------------------

require("which-key").setup({
    preset = "helix",
    win = { col = -1, height = { min = 4, max = 100 } },
    spec = {
        {
            mode = { "n", "x" },
            { "<leader><tab>", group = "tabs" },
            { "<leader>c", group = "code" },
            { "<leader>d", group = "debug" },
            { "<leader>dp", group = "profiler" },
            { "<leader>f", group = "file/find" },
            { "<leader>g", group = "git" },
            { "<leader>q", group = "quit/session" },
            { "<leader>s", group = "search" },
            { "<leader>u", group = "ui" },
            { "<leader>x", group = "diagnostics/quickfix" },
            { "[", group = "prev" },
            { "]", group = "next" },
            { "g", group = "goto" },
            { "gs", group = "surround" },
            { "z", group = "fold" },
            {
                "<leader>b",
                group = "buffer",
                expand = function() return require("which-key.extras").expand.buf() end,
            },
            {
                "<leader>w",
                group = "windows",
                proxy = "<c-w>",
                expand = function() return require("which-key.extras").expand.win() end,
            },
            { "gx", desc = "Open with system app" },
        },
    },
})

hl.set({ WhichKeyIconGrey = "Normal" })

map(
    "n",
    "<leader>?",
    function() require("which-key").show({ global = false }) end,
    { desc = "Buffer Keymaps (which-key)" }
)
map(
    "n",
    "<c-w><space>",
    function() require("which-key").show({ keys = "<c-w>", loop = true }) end,
    { desc = "Window Hydra Mode (which-key)" }
)

-- scrollbar ---------------------------------------------------------------

require("satellite").setup({
    winblend = 0,
    excluded_filetypes = { "snacks_dashboard" },
    handlers = {
        -- git changes are tracked by mini.diff, which satellite cannot read
        gitsigns = { enable = false },
    },
})

-- palette colours; satellite copies its own from other groups
hl.set({
    SatelliteCursor = { fg = "base03" },
    SatelliteMark = { fg = "base05" },
    SatelliteSearch = { fg = "base0A" },
    SatelliteSearchCurrent = { fg = "base09" },
})
