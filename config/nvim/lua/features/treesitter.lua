-- Tree-sitter: highlighting, indentation, folds, text-object motions, and
-- the context lines at the top of the window. Parsers and queries come from
-- the grammars pack; nothing is installed from here.
local pack = require("pack")
require("lib.snacks")

pack.add({
    -- used for its indentation, query predicates and filetype registrations
    "https://github.com/nvim-treesitter/nvim-treesitter",
    "https://github.com/nvim-treesitter/nvim-treesitter-textobjects",
    "https://github.com/nvim-treesitter/nvim-treesitter-context",
})

local function has(lang, query) return vim.treesitter.query.get(lang, query) ~= nil end

-- set a window option unless a filetype plugin or modeline already did
local function default(option, value)
    if
        vim.api.nvim_get_option_value(option, { scope = "local" })
        == vim.api.nvim_get_option_value(option, { scope = "global" })
    then
        vim.api.nvim_set_option_value(option, value, { scope = "local" })
    end
end

local moves = {
    goto_next_start = { ["]f"] = "function", ["]c"] = "class", ["]a"] = "parameter" },
    goto_next_end = { ["]F"] = "function", ["]C"] = "class", ["]A"] = "parameter" },
    goto_previous_start = { ["[f"] = "function", ["[c"] = "class", ["[a"] = "parameter" },
    goto_previous_end = { ["[F"] = "function", ["[C"] = "class", ["[A"] = "parameter" },
}

local function map_moves(buf)
    for method, keys in pairs(moves) do
        for key, object in pairs(keys) do
            local query = "@" .. object .. (object == "parameter" and ".inner" or ".outer")
            local desc = ("%s %s %s"):format(
                method:find("next") and "Next" or "Prev",
                object:sub(1, 1):upper() .. object:sub(2),
                method:find("start") and "Start" or "End"
            )
            vim.keymap.set({ "n", "x", "o" }, key, function()
                -- in a diff, ]c and [c keep jumping between changes
                if vim.wo.diff and key:find("[cC]") then
                    return vim.cmd("normal! " .. key)
                end
                require("nvim-treesitter-textobjects.move")[method](query, "textobjects")
            end, { buffer = buf, desc = desc, silent = true })
        end
    end
end

require("nvim-treesitter-textobjects").setup({ move = { set_jumps = true } })

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("treesitter", { clear = true }),
    callback = function(ev)
        local lang = vim.treesitter.language.get_lang(ev.match)
        if not lang or not vim.treesitter.language.add(lang) then
            return
        end
        if has(lang, "highlights") then
            pcall(vim.treesitter.start, ev.buf)
        end
        if has(lang, "indents") then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
        if has(lang, "folds") then
            default("foldmethod", "expr")
            default("foldexpr", "v:lua.vim.treesitter.foldexpr()")
        end
        if has(lang, "textobjects") then
            map_moves(ev.buf)
        end
    end,
})

local context = require("treesitter-context")
context.setup({ mode = "cursor", max_lines = 3 })

Snacks.toggle({
    name = "Treesitter Context",
    get = context.enabled,
    set = function(state) context[state and "enable" or "disable"]() end,
}):map("<leader>ut")
