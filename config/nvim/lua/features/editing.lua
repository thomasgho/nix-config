-- Text editing: text objects, pairs, surround, jumps, yank history,
-- multiple cursors, word references.
local pack = require("pack")
local snacks = require("lib.snacks")

pack.add({
    "https://github.com/nvim-mini/mini.nvim",
    "https://github.com/folke/flash.nvim",
    "https://github.com/gbprod/yanky.nvim",
    { src = "https://github.com/jake-stewart/multicursor.nvim", version = "1.0" },
    "https://github.com/RRethy/vim-illuminate",
})

local map = vim.keymap.set

-- text objects ------------------------------------------------------------

local ai = require("mini.ai")

local function whole_buffer(ai_type)
    local first, last = 1, vim.fn.line("$")
    if ai_type == "i" then
        first, last = vim.fn.nextnonblank(first), vim.fn.prevnonblank(last)
        if first == 0 or last == 0 then
            return { from = { line = 1, col = 1 } }
        end
    end
    return { from = { line = first, col = 1 }, to = { line = last, col = math.max(vim.fn.getline(last):len(), 1) } }
end

ai.setup({
    n_lines = 500,
    custom_textobjects = {
        o = ai.gen_spec.treesitter({
            a = { "@block.outer", "@conditional.outer", "@loop.outer" },
            i = { "@block.inner", "@conditional.inner", "@loop.inner" },
        }),
        f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
        c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
        t = { "<([%p%w]-)%f[^<%w][^<>]->.-</%1>", "^<.->().*()</[^/]->$" },
        d = { "%f[%d]%d+" },
        e = {
            { "%u[%l%d]+%f[^%l%d]", "%f[%S][%l%d]+%f[^%l%d]", "%f[%P][%l%d]+%f[^%l%d]", "^[%l%d]+%f[^%l%d]" },
            "^().*()$",
        },
        g = whole_buffer,
        u = ai.gen_spec.function_call(),
        U = ai.gen_spec.function_call({ name_pattern = "[%w_]" }),
    },
})

-- names for the text objects in the key hints
pack.later(function()
    local ok, which_key = pcall(require, "which-key")
    if not ok then
        return
    end
    local objects = {
        [" "] = "whitespace",
        ['"'] = '" string',
        ["'"] = "' string",
        ["`"] = "` string",
        ["("] = "() block",
        [")"] = "() block with ws",
        ["<"] = "<> block",
        [">"] = "<> block with ws",
        ["["] = "[] block",
        ["]"] = "[] block with ws",
        ["{"] = "{} block",
        ["}"] = "{} with ws",
        ["?"] = "user prompt",
        _ = "underscore",
        a = "argument",
        b = ")]} block",
        c = "class",
        d = "digit(s)",
        e = "CamelCase / snake_case",
        f = "function",
        g = "entire file",
        i = "indent",
        o = "block, conditional, loop",
        q = "quote `\"'",
        t = "tag",
        u = "use/call",
        U = "use/call without dot",
    }
    local spec = { mode = { "o", "x" } }
    for prefix, name in pairs({ a = "around", i = "inside", an = "next", ["in"] = "next", al = "last", il = "last" }) do
        spec[#spec + 1] = { prefix, group = name }
        for key, desc in pairs(objects) do
            spec[#spec + 1] = { prefix .. key, desc = desc }
        end
    end
    which_key.add(spec, { notify = false })
end)

-- pairs -------------------------------------------------------------------

local pairs_ = require("mini.pairs")
pairs_.setup({ modes = { insert = true, command = true, terminal = false } })

-- Open a pair only where it helps: not before a word, not inside a string,
-- not when the closing character is already there to be balanced.
local open = pairs_.open
pairs_.open = function(pair, neigh_pattern)
    if vim.fn.getcmdline() ~= "" then
        return open(pair, neigh_pattern)
    end
    local o, c = pair:sub(1, 1), pair:sub(2, 2)
    local line = vim.api.nvim_get_current_line()
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local next_char, before = line:sub(col + 1, col + 1), line:sub(1, col)
    if o == "`" and vim.bo.filetype == "markdown" and before:match("^%s*``") then
        return "`\n```" .. vim.keycode("<up>")
    end
    if next_char ~= "" and next_char:match([=[[%w%%%'%[%"%.%`%$]]=]) then
        return o
    end
    local ok, captures = pcall(vim.treesitter.get_captures_at_pos, 0, row - 1, math.max(col - 1, 0))
    for _, capture in ipairs(ok and captures or {}) do
        if capture.capture == "string" then
            return o
        end
    end
    if next_char == c and c ~= o then
        local _, opened = line:gsub(vim.pesc(o), "")
        local _, closed = line:gsub(vim.pesc(c), "")
        if closed > opened then
            return o
        end
    end
    return open(pair, neigh_pattern)
end

Snacks.toggle({
    name = "Mini Pairs",
    get = function() return not vim.g.minipairs_disable end,
    set = function(state) vim.g.minipairs_disable = not state end,
}):map("<leader>up")

-- surround ----------------------------------------------------------------

require("mini.surround").setup({
    mappings = {
        add = "gsa",
        delete = "gsd",
        find = "gsf",
        find_left = "gsF",
        highlight = "gsh",
        replace = "gsr",
        update_n_lines = "gsn",
    },
})

-- jumps -------------------------------------------------------------------

require("flash").setup()

map({ "n", "x", "o" }, "s", function() require("flash").jump() end, { desc = "Flash" })
map({ "n", "o", "x" }, "S", function() require("flash").treesitter() end, { desc = "Flash Treesitter" })
map("o", "r", function() require("flash").remote() end, { desc = "Remote Flash" })
map({ "o", "x" }, "R", function() require("flash").treesitter_search() end, { desc = "Treesitter Search" })
map("c", "<c-s>", function() require("flash").toggle() end, { desc = "Toggle Flash Search" })
map(
    { "n", "o", "x" },
    "<c-space>",
    function() require("flash").treesitter({ actions = { ["<c-space>"] = "next", ["<BS>"] = "prev" } }) end,
    { desc = "Treesitter Incremental Selection" }
)

-- in a picker, s (or <a-s> while typing) jumps to a result by label
snacks.configure("picker", {
    actions = {
        flash = function(picker)
            require("flash").jump({
                pattern = "^",
                label = { after = { 0, 0 } },
                search = {
                    mode = "search",
                    exclude = {
                        function(win) return vim.bo[vim.api.nvim_win_get_buf(win)].filetype ~= "snacks_picker_list" end,
                    },
                },
                action = function(match) picker.list:_move(picker.list:row2idx(match.pos[1]), true, true) end,
            })
        end,
    },
    win = { input = { keys = { ["<a-s>"] = { "flash", mode = { "n", "i" } }, ["s"] = { "flash" } } } },
})

-- yank history ------------------------------------------------------------

require("yanky").setup({
    system_clipboard = { sync_with_ring = not vim.env.SSH_CONNECTION },
    highlight = { timer = 150 },
})

map({ "n", "x" }, "<leader>p", function() Snacks.picker.yanky() end, { desc = "Open Yank History" })
map({ "n", "x" }, "y", "<Plug>(YankyYank)", { desc = "Yank Text" })
map({ "n", "x" }, "p", "<Plug>(YankyPutAfter)", { desc = "Put Text After Cursor" })
map({ "n", "x" }, "P", "<Plug>(YankyPutBefore)", { desc = "Put Text Before Cursor" })
map({ "n", "x" }, "gp", "<Plug>(YankyGPutAfter)", { desc = "Put Text After Selection" })
map({ "n", "x" }, "gP", "<Plug>(YankyGPutBefore)", { desc = "Put Text Before Selection" })
map("n", "[y", "<Plug>(YankyCycleForward)", { desc = "Cycle Forward Through Yank History" })
map("n", "]y", "<Plug>(YankyCycleBackward)", { desc = "Cycle Backward Through Yank History" })
map("n", "]p", "<Plug>(YankyPutIndentAfterLinewise)", { desc = "Put Indented After Cursor (Linewise)" })
map("n", "[p", "<Plug>(YankyPutIndentBeforeLinewise)", { desc = "Put Indented Before Cursor (Linewise)" })
map("n", "]P", "<Plug>(YankyPutIndentAfterLinewise)", { desc = "Put Indented After Cursor (Linewise)" })
map("n", "[P", "<Plug>(YankyPutIndentBeforeLinewise)", { desc = "Put Indented Before Cursor (Linewise)" })
map("n", ">p", "<Plug>(YankyPutIndentAfterShiftRight)", { desc = "Put and Indent Right" })
map("n", "<p", "<Plug>(YankyPutIndentAfterShiftLeft)", { desc = "Put and Indent Left" })
map("n", ">P", "<Plug>(YankyPutIndentBeforeShiftRight)", { desc = "Put Before and Indent Right" })
map("n", "<P", "<Plug>(YankyPutIndentBeforeShiftLeft)", { desc = "Put Before and Indent Left" })
map("n", "=p", "<Plug>(YankyPutAfterFilter)", { desc = "Put After Applying a Filter" })
map("n", "=P", "<Plug>(YankyPutBeforeFilter)", { desc = "Put Before Applying a Filter" })

-- multiple cursors --------------------------------------------------------

local mc = require("multicursor-nvim")
mc.setup()

map({ "n", "x" }, "<A-Up>", function() mc.lineAddCursor(-1) end, { desc = "Add cursor above" })
map({ "n", "x" }, "<A-Down>", function() mc.lineAddCursor(1) end, { desc = "Add cursor below" })
map({ "n", "x" }, "<C-n>", function() mc.matchAddCursor(1) end, { desc = "Add cursor at next match" })
map({ "n", "x" }, "<C-q>", mc.toggleCursor, { desc = "Toggle cursor (place cursors freely)" })
map("n", "<C-LeftMouse>", mc.handleMouse)
map("n", "<C-LeftDrag>", mc.handleMouseDrag)
map("n", "<C-LeftRelease>", mc.handleMouseRelease)

map({ "n", "x" }, "<leader>M", "", { desc = "+multicursor" })
map({ "n", "x" }, "<leader>Mn", function() mc.matchAddCursor(1) end, { desc = "Add at next match" })
map({ "n", "x" }, "<leader>MN", function() mc.matchAddCursor(-1) end, { desc = "Add at prev match" })
map({ "n", "x" }, "<leader>Ms", function() mc.matchSkipCursor(1) end, { desc = "Skip next match" })
map({ "n", "x" }, "<leader>MS", function() mc.matchSkipCursor(-1) end, { desc = "Skip prev match" })
map({ "n", "x" }, "<leader>Ma", mc.matchAllAddCursors, { desc = "Add at all matches" })
map("n", "<leader>Mr", mc.restoreCursors, { desc = "Restore cleared cursors" })
map("n", "<leader>M=", mc.alignCursors, { desc = "Align cursor columns" })
map("x", "<leader>Mv", mc.splitCursors, { desc = "Split selection by regex" })

-- only while there is more than one cursor
mc.addKeymapLayer(function(layer)
    layer({ "n", "x" }, "<Left>", mc.prevCursor)
    layer({ "n", "x" }, "<Right>", mc.nextCursor)
    layer({ "n", "x" }, "<leader>Mx", mc.deleteCursor, { desc = "Delete cursor" })
    layer("n", "<Esc>", function()
        if mc.cursorsEnabled() then
            mc.clearCursors()
        else
            mc.enableCursors()
        end
    end)
end)

-- other uses of the word under the cursor ---------------------------------

local illuminate = require("illuminate")
illuminate.configure({
    delay = 200,
    large_file_cutoff = 2000,
    large_file_overrides = { providers = { "lsp" } },
})

Snacks.toggle({
    name = "Illuminate",
    get = function() return not require("illuminate.engine").is_paused() end,
    set = function(enabled) illuminate[enabled and "resume" or "pause"]() end,
}):map("<leader>ux")

local function reference_keys(buffer)
    map("n", "]]", function() illuminate.goto_next_reference(false) end, { desc = "Next Reference", buffer = buffer })
    map("n", "[[", function() illuminate.goto_prev_reference(false) end, { desc = "Prev Reference", buffer = buffer })
end
reference_keys()
-- filetype plugins map ]] and [[ per buffer; take them back
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("editing_references", { clear = true }),
    callback = function(ev) reference_keys(ev.buf) end,
})
