-- Diagnostics: signs, the message beside the cursor line, and lists.
local pack = require("pack")
local hl = require("lib.hl")
require("lib.snacks")

pack.add({
    "https://github.com/rachartier/tiny-inline-diagnostic.nvim",
    "https://github.com/folke/trouble.nvim",
})

local severity = vim.diagnostic.severity

vim.diagnostic.config({
    -- tiny-inline-diagnostic shows the message
    virtual_text = false,
    severity_sort = true,
    float = { border = "single", source = true, header = "", prefix = "" },
    signs = {
        text = {
            [severity.ERROR] = "✖",
            [severity.WARN] = "!",
            [severity.HINT] = "⚑",
            [severity.INFO] = "ℹ",
        },
    },
})

require("tiny-inline-diagnostic").setup({
    preset = "modern",
    options = { show_source = { enabled = true } },
})

-- Palette backgrounds; the plugin's own are blends.
local groups = {
    TinyInlineDiagnosticVirtualTextBg = { bg = "base01" },
    TinyInlineDiagnosticVirtualTextArrow = { fg = "base03", bg = "base01" },
    TinyInlineDiagnosticVirtualTextArrowNoBg = { fg = "base03" },
}
local colors = { Error = "base08", Warn = "base0E", Info = "base0D", Hint = "base0C" }
for level, color in pairs(colors) do
    local text, cap = "TinyInlineDiagnosticVirtualText" .. level, "TinyInlineInvDiagnosticVirtualText" .. level
    groups[text] = { fg = color, bg = "base02" }
    groups[text .. "CursorLine"] = { fg = color, bg = "base01" }
    groups[text .. "NoBg"] = { fg = color }
    groups[cap] = { fg = "base02", bg = "base01" }
    groups[cap .. "CursorLine"] = { fg = "base02", bg = "base01" }
    groups[cap .. "NoBg"] = { fg = "base02" }
    for other in pairs(colors) do
        groups[text .. "Mix" .. other] = { fg = color, bg = "base02" }
    end
end
hl.set(groups)

require("trouble").setup({
    modes = { lsp = { win = { position = "right" } } },
})

local function trouble_or(method, fallback)
    return function()
        local trouble = require("trouble")
        if trouble.is_open() then
            trouble[method]({ skip_groups = true, jump = true })
        else
            local ok, err = pcall(fallback)
            if not ok then
                vim.notify(err, vim.log.levels.ERROR)
            end
        end
    end
end

local map = vim.keymap.set
map("n", "<leader>cD", function() Snacks.picker.diagnostics() end, { desc = "All diagnostics" })
map("n", "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", { desc = "Diagnostics (Trouble)" })
map("n", "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", { desc = "Buffer Diagnostics (Trouble)" })
map("n", "<leader>cS", "<cmd>Trouble lsp toggle<cr>", { desc = "LSP references/definitions/... (Trouble)" })
map("n", "<leader>xL", "<cmd>Trouble loclist toggle<cr>", { desc = "Location List (Trouble)" })
map("n", "<leader>xQ", "<cmd>Trouble qflist toggle<cr>", { desc = "Quickfix List (Trouble)" })
map("n", "[q", trouble_or("prev", vim.cmd.cprev), { desc = "Previous Trouble/Quickfix Item" })
map("n", "]q", trouble_or("next", vim.cmd.cnext), { desc = "Next Trouble/Quickfix Item" })

-- <a-t> in a picker sends its results to Trouble
require("lib.snacks").configure("picker", {
    actions = {
        trouble_open = function(...) return require("trouble.sources.snacks").actions.trouble_open.action(...) end,
    },
    win = { input = { keys = { ["<a-t>"] = { "trouble_open", mode = { "n", "i" } } } } },
})
