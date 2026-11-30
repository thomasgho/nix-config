-- Lean 4: infoview, unicode abbreviations, Loogle search.
local pack = require("pack")
local hl = require("lib.hl")
require("lib.snacks")

if vim.fn.executable("lake") == 0 then
    return
end

vim.g.lean_config = {
    mappings = true,
    infoview = { width = 1 / 3, height = 1 / 3 },
    -- rebuild stale imports without asking
    on_imports_out_of_date = function(buf) require("lean.lsp").restart_file(buf) end,
    -- sources reached by go-to-definition stay read-only
    ft = { nomodifiable = { ".*/src/lean/.*", ".*/.elan/.*", ".*/.lake/.*" } },
}

pack.add({ "https://github.com/Julian/lean.nvim" })

hl.set({ leanProgressBar = { fg = "base09" } })

-- lean.nvim expands an abbreviation when a space follows it, and puts the
-- cursor at its end. Expand it as soon as the cursor has left it, which is
-- what happens when mini.pairs steps over a closing bracket.
vim.api.nvim_create_autocmd("CursorMovedI", {
    group = vim.api.nvim_create_augroup("lean_abbreviation_left", { clear = true }),
    pattern = "*.lean",
    callback = function()
        local abbreviations = require("lean.abbreviations")
        local namespace = vim.api.nvim_get_namespaces()["lean.abbreviations"]
        if not (abbreviations.abbr_mark and namespace) then
            return
        end
        local mark = vim.api.nvim_buf_get_extmark_by_id(0, namespace, abbreviations.abbr_mark, { details = true })
        local row, col = unpack(vim.api.nvim_win_get_cursor(0))
        if not mark[1] or (row - 1 == mark[1] and col <= mark[3].end_col) then
            return
        end
        local length = #vim.api.nvim_get_current_line()
        abbreviations.convert()
        if row - 1 == mark[1] then
            col = col + #vim.api.nvim_get_current_line() - length
        end
        vim.api.nvim_win_set_cursor(0, { row, col })
    end,
})

local function insert(text)
    return function(picker, item)
        picker:close()
        if item then
            vim.api.nvim_put({ item[text] }, "c", true, true)
        end
    end
end

vim.api.nvim_create_user_command("Loogle", function(args)
    local loogle = require("lean.loogle")
    Snacks.picker.pick({
        title = "Loogle",
        live = true,
        search = args.args,
        finder = function(_, ctx)
            local ok, hits = pcall(loogle.search, ctx.filter.search)
            return vim.tbl_map(
                function(hit)
                    return {
                        text = hit.name,
                        preview = { text = table.concat(loogle.template(hit), "\n"), ft = "lean" },
                    }
                end,
                ok and hits or {}
            )
        end,
        format = "text",
        preview = "preview",
        confirm = insert("text"),
    })
end, { nargs = "*", desc = "Search Mathlib by type (Loogle)" })

vim.api.nvim_create_user_command("LeanAbbreviations", function()
    -- the table lean.nvim expands from
    local file = vim.api.nvim_get_runtime_file("vscode-lean/abbreviations.json", false)[1]
    local items = {}
    for abbreviation, expansion in pairs(vim.json.decode(table.concat(vim.fn.readfile(file), "\n"))) do
        items[#items + 1] = { text = abbreviation, expansion = expansion, preview = { text = expansion } }
    end
    Snacks.picker.pick({
        title = "Lean Unicode Abbreviations",
        items = items,
        format = "text",
        preview = "preview",
        confirm = insert("expansion"),
    })
end, { desc = "Find a unicode abbreviation" })

-- Lean's own snippets in the completion menu
pack.later(function()
    local ok, blink = pcall(require, "blink.cmp")
    local snippets = vim.api.nvim_get_runtime_file("snippets/lean.json", false)[1]
    if ok and snippets then
        blink.add_source_provider("lean_snippets", {
            name = "Snippets",
            module = "blink.cmp.sources.snippets",
            opts = { friendly_snippets = false, search_paths = { vim.fs.dirname(vim.fs.dirname(snippets)) } },
        })
        blink.add_filetype_source("lean", "lean_snippets")
    end
end)
