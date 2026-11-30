-- Formatting, on save and on demand.
local pack = require("pack")
require("lib.snacks")

pack.add({ "https://github.com/stevearc/conform.nvim" })

local conform = require("conform")

conform.setup({
    default_format_opts = { timeout_ms = 3000, lsp_format = "fallback" },
    formatters_by_ft = {
        python = { "ruff_organize_imports", "ruff_format" },
        c = { "clang_format" },
        cpp = { "clang_format" },
        lua = { "stylua" },
        sh = { "shfmt" },
        bash = { "shfmt" },
        json = { "prettier" },
        yaml = { "prettier" },
        markdown = { "prettier" },
    },
    formatters = { injected = { options = { ignore_errors = true } } },
})

vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"

-- b:autoformat overrides g:autoformat; unset means on
local function enabled(buf)
    local value = vim.b[buf].autoformat
    if value == nil then
        value = vim.g.autoformat
    end
    return value ~= false
end

vim.api.nvim_create_autocmd("BufWritePre", {
    group = vim.api.nvim_create_augroup("format_on_save", { clear = true }),
    callback = function(ev)
        if enabled(ev.buf) then
            conform.format({ bufnr = ev.buf })
        end
    end,
})

Snacks.toggle({
    name = "Auto Format (Global)",
    get = function() return vim.g.autoformat ~= false end,
    set = function(state)
        vim.g.autoformat = state
        vim.b.autoformat = nil
    end,
}):map("<leader>uf")

Snacks.toggle({
    name = "Auto Format (Buffer)",
    get = function() return enabled(0) end,
    set = function(state) vim.b.autoformat = state end,
}):map("<leader>uF")

vim.keymap.set({ "n", "x" }, "<leader>cf", function() conform.format() end, { desc = "Format" })
vim.keymap.set(
    { "n", "x" },
    "<leader>cF",
    function() conform.format({ formatters = { "injected" }, timeout_ms = 3000 }) end,
    { desc = "Format Injected Langs" }
)
