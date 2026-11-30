-- Language servers. A server is enabled only if its program is installed.
local pack = require("pack")
require("lib.snacks")

pack.add({
    "https://github.com/neovim/nvim-lspconfig",
    "https://github.com/folke/lazydev.nvim",
    "https://github.com/b0o/SchemaStore.nvim",
    "https://github.com/smjonas/inc-rename.nvim",
})

-- server -> { program, overrides of the nvim-lspconfig definition }
local servers = {
    lua_ls = {
        "lua-language-server",
        {
            settings = {
                Lua = {
                    workspace = { checkThirdParty = false },
                    codeLens = { enable = true },
                    completion = { callSnippet = "Replace" },
                    doc = { privateName = { "^_" } },
                    diagnostics = { globals = { "vim" }, disable = { "missing-fields" } },
                    hint = {
                        enable = true,
                        setType = false,
                        paramType = true,
                        paramName = "Disable",
                        semicolon = "Disable",
                        arrayIndex = "Disable",
                    },
                },
            },
        },
    },
    -- clangd runs clang-tidy itself and finds .clang-tidy up the tree
    clangd = {
        "clangd",
        {
            cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=never" },
            root_markers = {
                "compile_commands.json",
                "compile_flags.txt",
                "configure.ac",
                "Makefile",
                "configure.in",
                "config.h.in",
                "meson.build",
                "meson_options.txt",
                "build.ninja",
                ".git",
            },
            capabilities = { offsetEncoding = { "utf-16" } },
            init_options = { usePlaceholders = true, completeUnimported = true, clangdFileStatus = true },
        },
    },
    -- Python: ty for types, ruff for lint and format
    ty = { "ty", {} },
    ruff = {
        "ruff",
        {
            cmd_env = { RUFF_TRACE = "messages" },
            init_options = { settings = { logLevel = "error" } },
            on_attach = function(client) client.server_capabilities.hoverProvider = false end,
        },
    },
    marksman = { "marksman", {} },
    taplo = { "taplo", {} },
    neocmake = { "neocmakelsp", {} },
    jsonls = {
        "vscode-json-language-server",
        {
            before_init = function(_, config)
                config.settings.json.schemas = config.settings.json.schemas or {}
                vim.list_extend(config.settings.json.schemas, require("schemastore").json.schemas())
            end,
            settings = { json = { format = { enable = true }, validate = { enable = true } } },
        },
    },
    yamlls = {
        "yaml-language-server",
        {
            capabilities = {
                textDocument = { foldingRange = { dynamicRegistration = false, lineFoldingOnly = true } },
            },
            before_init = function(_, config)
                config.settings.yaml.schemas = vim.tbl_deep_extend(
                    "force",
                    config.settings.yaml.schemas or {},
                    require("schemastore").yaml.schemas()
                )
            end,
            settings = {
                redhat = { telemetry = { enabled = false } },
                yaml = {
                    keyOrdering = false,
                    format = { enable = true },
                    validate = true,
                    -- schemas come from SchemaStore.nvim, not from the server's download
                    schemaStore = { enable = false, url = "" },
                },
            },
        },
    },
}

vim.lsp.config("*", {
    capabilities = { workspace = { fileOperations = { didRename = true, willRename = true } } },
})
for name, server in pairs(servers) do
    vim.lsp.config(name, server[2])
    if vim.fn.executable(server[1]) == 1 then
        vim.lsp.enable(name)
    end
end

-- Neovim's API and plugin types for lua_ls
require("lazydev").setup({
    library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        { path = "snacks.nvim", words = { "Snacks" } },
        { path = "nvim-lspconfig", words = { "lspconfig.settings" } },
    },
})
pack.later(function()
    local ok, blink = pcall(require, "blink.cmp")
    if ok then
        blink.add_source_provider(
            "lazydev",
            { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 }
        )
        blink.add_filetype_source("lua", "lazydev")
    end
end)

require("inc_rename").setup()

local function source_action(kind)
    return function() vim.lsp.buf.code_action({ apply = true, context = { only = { kind }, diagnostics = {} } }) end
end

-- The keys below replace neovim's own `gr` keys, which would make `gr` wait.
for _, key in ipairs({
    { "n", "grn" },
    { { "n", "x" }, "gra" },
    { "n", "grr" },
    { "n", "gri" },
    { "n", "grt" },
    { "n", "grx" },
}) do
    pcall(vim.keymap.del, key[1], key[2])
end

-- { capability, modes, keys, action, description }; the capability is an
-- LSP method, or a function of the client. `K` is not here: neovim maps it to
-- hover unless a language plugin has its own.
local function organizes_imports(client)
    local provider = client.server_capabilities.codeActionProvider
    return type(provider) == "table" and vim.list_contains(provider.codeActionKinds or {}, "source.organizeImports")
end

local function renames_files(client)
    return client:supports_method("workspace/willRenameFiles") or client:supports_method("workspace/didRenameFiles")
end

local keys = {
    { nil, "n", "<leader>cl", function() Snacks.picker.lsp_config() end, "Lsp Info" },
    { "definition", "n", "gd", function() Snacks.picker.lsp_definitions() end, "Goto Definition" },
    { nil, "n", "gr", function() Snacks.picker.lsp_references() end, "References" },
    { nil, "n", "gI", function() Snacks.picker.lsp_implementations() end, "Goto Implementation" },
    { nil, "n", "gy", function() Snacks.picker.lsp_type_definitions() end, "Goto T[y]pe Definition" },
    { nil, "n", "gD", vim.lsp.buf.declaration, "Goto Declaration" },
    { "signatureHelp", "n", "gK", function() vim.lsp.buf.signature_help() end, "Signature Help" },
    { "signatureHelp", "i", "<c-k>", function() vim.lsp.buf.signature_help() end, "Signature Help" },
    { "codeAction", { "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Code Action" },
    { "codeAction", "n", "<leader>cA", source_action("source"), "Source Action" },
    { organizes_imports, "n", "<leader>co", source_action("source.organizeImports"), "Organize Imports" },
    { "codeLens", { "n", "x" }, "<leader>cc", vim.lsp.codelens.run, "Run Codelens" },
    { "codeLens", "n", "<leader>cC", vim.lsp.codelens.refresh, "Refresh & Display Codelens" },
    { renames_files, "n", "<leader>cR", function() Snacks.rename.rename_file() end, "Rename File" },
    { "documentSymbol", "n", "<leader>ss", function() Snacks.picker.lsp_symbols() end, "LSP Symbols" },
    { nil, "n", "<leader>sS", function() Snacks.picker.lsp_workspace_symbols() end, "LSP Workspace Symbols" },
    {
        "callHierarchy/incomingCalls",
        "n",
        "gai",
        function() Snacks.picker.lsp_incoming_calls() end,
        "C[a]lls Incoming",
    },
    {
        "callHierarchy/outgoingCalls",
        "n",
        "gao",
        function() Snacks.picker.lsp_outgoing_calls() end,
        "C[a]lls Outgoing",
    },
}

local function supports(client, capability, buf)
    if type(capability) == "function" then
        return capability(client)
    end
    return not capability
        or client:supports_method(capability:find("/") and capability or "textDocument/" .. capability, buf)
end

vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("lsp_attach", { clear = true }),
    callback = function(ev)
        local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
        for _, key in ipairs(keys) do
            if supports(client, key[1], ev.buf) then
                vim.keymap.set(key[2], key[3], key[4], { buffer = ev.buf, desc = key[5] })
            end
        end
        if client.name == "clangd" then
            vim.keymap.set(
                "n",
                "<leader>ch",
                "<cmd>LspClangdSwitchSourceHeader<cr>",
                { buffer = ev.buf, desc = "Switch Source/Header (C/C++)" }
            )
        end
        -- folds from the server replace tree-sitter folds
        if client:supports_method("textDocument/foldingRange", ev.buf) then
            for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
                vim.wo[win][0].foldmethod = "expr"
                vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
            end
        end
    end,
})

vim.keymap.set("n", "<leader>rn", ":IncRename ", { desc = "Incremental rename" })
