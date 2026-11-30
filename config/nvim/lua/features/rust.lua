-- Rust: rust-analyzer through rustaceanvim, and crate versions in Cargo.toml.
local pack = require("pack")
local hl = require("lib.hl")

pack.add({ "https://github.com/Saecki/crates.nvim" })

require("crates").setup({
    completion = { crates = { enabled = true } },
    lsp = { enabled = true, actions = true, completion = true, hover = true },
})

hl.set({
    CratesNvimPopupPillText = { fg = "base05", bg = "base02" },
    CratesNvimPopupPillBorder = { fg = "base02" },
})

if vim.fn.executable("rust-analyzer") == 0 then
    return
end

vim.g.rustaceanvim = {
    server = {
        on_attach = function(_, buf)
            vim.keymap.set(
                "n",
                "<leader>cR",
                function() vim.cmd.RustLsp("codeAction") end,
                { desc = "Code Action", buffer = buf }
            )
            vim.keymap.set(
                "n",
                "<leader>dr",
                function() vim.cmd.RustLsp("debuggables") end,
                { desc = "Rust Debuggables", buffer = buf }
            )
        end,
        default_settings = {
            ["rust-analyzer"] = {
                cargo = { allFeatures = true, loadOutDirsFromCheck = true, buildScripts = { enable = true } },
                checkOnSave = true,
                diagnostics = { enable = true },
                procMacro = { enable = true },
                files = {
                    exclude = {
                        ".direnv",
                        ".git",
                        ".jj",
                        ".github",
                        ".gitlab",
                        "bin",
                        "node_modules",
                        "target",
                        "venv",
                        ".venv",
                    },
                    watcher = "client",
                },
            },
        },
    },
}

pack.add({ "https://github.com/mrcjkb/rustaceanvim" })
