local function augroup(name) return vim.api.nvim_create_augroup("core_" .. name, { clear = true }) end
local autocmd = vim.api.nvim_create_autocmd

autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
    group = augroup("checktime"),
    callback = function()
        if vim.o.buftype ~= "nofile" then
            vim.cmd.checktime()
        end
    end,
})

autocmd("TextYankPost", {
    group = augroup("highlight_yank"),
    callback = function() vim.hl.on_yank() end,
})

autocmd("VimResized", {
    group = augroup("resize_splits"),
    callback = function()
        local tab = vim.fn.tabpagenr()
        vim.cmd("tabdo wincmd =")
        vim.cmd.tabnext(tab)
    end,
})

autocmd("BufReadPost", {
    group = augroup("last_position"),
    callback = function(ev)
        if vim.bo[ev.buf].filetype == "gitcommit" or vim.b[ev.buf].last_position then
            return
        end
        vim.b[ev.buf].last_position = true
        local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
        if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
            pcall(vim.api.nvim_win_set_cursor, 0, mark)
        end
    end,
})

autocmd("FileType", {
    group = augroup("close_with_q"),
    pattern = {
        "checkhealth",
        "dap-float",
        "grug-far",
        "help",
        "lspinfo",
        "neotest-output",
        "neotest-output-panel",
        "neotest-summary",
        "notify",
        "qf",
        "startuptime",
    },
    callback = function(ev)
        vim.bo[ev.buf].buflisted = false
        vim.schedule(function()
            if not vim.api.nvim_buf_is_valid(ev.buf) then
                return
            end
            vim.keymap.set("n", "q", function()
                vim.cmd.close()
                pcall(vim.api.nvim_buf_delete, ev.buf, { force = true })
            end, { buffer = ev.buf, silent = true, desc = "Quit buffer" })
        end)
    end,
})

autocmd("FileType", {
    group = augroup("man_unlisted"),
    pattern = "man",
    callback = function(ev) vim.bo[ev.buf].buflisted = false end,
})

autocmd("FileType", {
    group = augroup("wrap_spell"),
    pattern = { "text", "plaintex", "typst", "gitcommit", "markdown" },
    callback = function()
        vim.opt_local.wrap = true
        vim.opt_local.spell = true
    end,
})

autocmd("FileType", {
    group = augroup("json_conceal"),
    pattern = { "json", "jsonc", "json5" },
    callback = function() vim.opt_local.conceallevel = 0 end,
})

autocmd("BufWritePre", {
    group = augroup("create_parent_dir"),
    callback = function(ev)
        if ev.match:match("^%w%w+:[\\/][\\/]") then
            return
        end
        local file = vim.uv.fs_realpath(ev.match) or ev.match
        vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
    end,
})
