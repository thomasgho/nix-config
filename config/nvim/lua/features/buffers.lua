-- Buffers as tabs along the top.
local pack = require("pack")
local hl = require("lib.hl")
local icons = require("lib.icons")
require("lib.snacks")

pack.add({ "https://github.com/akinsho/bufferline.nvim" })

-- Palette colours for every element; bufferline's own are shades of Normal.
local function color(fg, bg) return { fg = hl.gui(fg), bg = hl.gui(bg), ctermfg = hl.slot(fg), ctermbg = hl.slot(bg) } end

local bar = "base01"
local highlights = {
    fill = color("base03", bar),
    group_label = color(bar, "base03"),
    group_separator = color("base03", bar),
    offset_separator = color("base05", bar),
    trunc_marker = color("base03", bar),
    tab = color("base03", bar),
    tab_selected = color("base01", "base00"),
    tab_close = color("base03", bar),
    tab_separator = color(bar, bar),
    tab_separator_selected = color(bar, "base00"),
    indicator_visible = color(bar, bar),
    indicator_selected = color("base01", "base00"),
}
-- element -> foreground when in the background, and when selected
local elements = {
    background = { "base03", "base05", selected = "buffer_selected", visible = "buffer_visible" },
    buffer = { "base03", "base05" },
    close_button = { "base03", "base05" },
    numbers = { "base03", "base05" },
    diagnostic = { "base03", "base04" },
    modified = { "base0B", "base0B" },
    duplicate = { "base03", "base03" },
    separator = { bar, bar },
    pick = { "base08", "base08" },
}
for name, accent in pairs({ error = "base08", warning = "base0E", info = "base0D", hint = "base0C" }) do
    elements[name] = { "base03", accent }
    elements[name .. "_diagnostic"] = { "base03", accent }
end
for name, fg in pairs(elements) do
    highlights[name] = color(fg[1], bar)
    highlights[fg.visible or (name .. "_visible")] = color(fg[1], bar)
    highlights[fg.selected or (name .. "_selected")] = color(fg[2], "base00")
end

require("bufferline").setup({
    options = {
        close_command = function(n) Snacks.bufdelete(n) end,
        right_mouse_command = function(n) Snacks.bufdelete(n) end,
        diagnostics = "nvim_lsp",
        always_show_bufferline = false,
        diagnostics_indicator = function(_, _, diag)
            local text = (diag.error and icons.diagnostics.Error .. diag.error .. " " or "")
                .. (diag.warning and icons.diagnostics.Warn .. diag.warning or "")
            return vim.trim(text)
        end,
        offsets = { { filetype = "snacks_layout_box" } },
    },
    highlights = highlights,
})

-- keep the line correct when a session restores buffers
vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete" }, {
    group = vim.api.nvim_create_augroup("buffers_refresh", { clear = true }),
    callback = function()
        vim.schedule(function() pcall(nvim_bufferline) end)
    end,
})

local map = vim.keymap.set
map("n", "<leader>bd", function() Snacks.bufdelete() end, { desc = "Delete Buffer" })
map("n", "<leader>bo", function() Snacks.bufdelete.other() end, { desc = "Delete Other Buffers" })
map("n", "<leader>bi", function() Snacks.bufdelete.invisible() end, { desc = "Delete Invisible Buffers" })
map("n", "<leader>bp", "<cmd>BufferLineTogglePin<cr>", { desc = "Toggle Pin" })
map("n", "<leader>bP", "<cmd>BufferLineGroupClose ungrouped<cr>", { desc = "Delete Non-Pinned Buffers" })
map("n", "<leader>br", "<cmd>BufferLineCloseRight<cr>", { desc = "Delete Buffers to the Right" })
map("n", "<leader>bl", "<cmd>BufferLineCloseLeft<cr>", { desc = "Delete Buffers to the Left" })
map("n", "<leader>bj", "<cmd>BufferLinePick<cr>", { desc = "Pick Buffer" })
map("n", "<S-h>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev Buffer" })
map("n", "<S-l>", "<cmd>BufferLineCycleNext<cr>", { desc = "Next Buffer" })
map("n", "[b", "<cmd>BufferLineCyclePrev<cr>", { desc = "Prev Buffer" })
map("n", "]b", "<cmd>BufferLineCycleNext<cr>", { desc = "Next Buffer" })
map("n", "[B", "<cmd>BufferLineMovePrev<cr>", { desc = "Move buffer prev" })
map("n", "]B", "<cmd>BufferLineMoveNext<cr>", { desc = "Move buffer next" })
