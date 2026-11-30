-- Completion menu and snippets.
local pack = require("pack")
local icons = require("lib.icons")

pack.add({
    "https://github.com/rafamadriz/friendly-snippets",
    { src = "https://github.com/saghen/blink.cmp", version = vim.version.range("*") },
})

require("blink.cmp").setup({
    -- the Lua matcher needs no compiled library
    fuzzy = { implementation = "lua" },
    appearance = { nerd_font_variant = "mono", kind_icons = icons.kinds },
    completion = {
        accept = { auto_brackets = { enabled = true } },
        menu = { draw = { treesitter = { "lsp" } } },
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
    },
    cmdline = {
        keymap = { preset = "cmdline", ["<Right>"] = false, ["<Left>"] = false },
        completion = {
            list = { selection = { preselect = false } },
            menu = {
                auto_show = function() return vim.fn.getcmdtype() == ":" end,
            },
            ghost_text = { enabled = true },
        },
    },
    keymap = {
        preset = "enter",
        ["<C-y>"] = { "select_and_accept" },
        -- next snippet field, else accept an inline suggestion
        ["<Tab>"] = {
            function()
                if vim.snippet.active({ direction = 1 }) then
                    vim.schedule(function() vim.snippet.jump(1) end)
                    return true
                end
                return vim.lsp.inline_completion.get()
            end,
            "fallback",
        },
    },
})
