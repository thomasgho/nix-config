-- Linters for languages whose language server does not lint.
local pack = require("pack")

pack.add({ "https://github.com/mfussenegger/nvim-lint" })

local lint = require("lint")

-- markdownlint reads its configuration from the working directory only, so
-- run it from the nearest directory that has one.
local markdownlint = lint.linters.markdownlint
lint.linters.markdownlint = function()
    return vim.tbl_extend("force", markdownlint, {
        cwd = vim.fs.root(0, { ".markdownlint.yaml", ".markdownlint.json", ".markdownlint.jsonc" }),
    })
end

local by_filetype = {
    sh = { "shellcheck" },
    bash = { "shellcheck" },
    markdown = { "markdownlint" },
    yaml = { "yamllint" },
    dockerfile = { "hadolint" },
}
-- the plugin's default table is not used; a linter runs only if installed
lint.linters_by_ft = vim.tbl_map(function(names)
    return vim.tbl_filter(function(name) return vim.fn.executable(name) == 1 end, names)
end, by_filetype)

local function run()
    if vim.bo.buftype == "" then
        lint.try_lint()
    end
end

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
    group = vim.api.nvim_create_augroup("lint", { clear = true }),
    callback = run,
})

vim.keymap.set("n", "<leader>cL", run, { desc = "Lint buffer" })

run()
