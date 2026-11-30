-- Zotero citations in markdown: complete keys after "@", <leader>z on a key
-- opens the PDF or shows the entry, :Zseek searches the library.
local pack = require("pack")
require("lib.snacks")

-- zotcite reads Zotero's database with the sqlite3 program
if vim.fn.executable("sqlite3") == 0 or not vim.uv.fs_stat(vim.fs.normalize("~/.zotero/zotero/profiles.ini")) then
    return
end

pack.add({ "https://github.com/jalvesaq/zotcite" })

-- Better BibTeX keys, so that @keys match the vault's @citekey notes
require("zotcite").setup({ key_type = "better-bibtex" })
vim.keymap.set("n", "<leader>z", "", { desc = "+zotero" })

-- On save zotcite writes the cited entries to the file named by the YAML
-- field `bibliography`, and warns when there is none. Notes cite without
-- one, so leave markdown files that do not declare it alone.
local bib = require("zotcite.bib")
local update = bib.update
bib.update = function()
    if vim.bo.filetype ~= "markdown" or require("zotcite.get").yaml_field("bibliography", 0) then
        update()
    end
end

-- The reference picker, in the snacks picker; zotcite's own needs telescope.
local seek = require("zotcite.seek")
seek.refs = function(key, on_choice)
    local matches = require("zotcite.zotero").get_match((key:gsub(" .*", "")), vim.api.nvim_buf_get_name(0))
    if #matches == 0 then
        return vim.notify("No matches found.")
    end
    local sort_key = require("zotcite.config").get_config().sort_key
    local items = {}
    for _, ref in pairs(matches) do
        local abstract = ref.abstractNote or ""
        items[#items + 1] = {
            text = ("%s %s %s"):format(ref.alastnm, ref.year, ref.title),
            sort = ref[sort_key] or "",
            value = { key = ref.zotkey, cite = ref.citekey, alastnm = ref.alastnm, year = ref.year, title = ref.title },
            preview = { text = ("%s %s\n%s\n\n%s"):format(ref.alastnm, ref.year, ref.title, abstract), ft = "markdown" },
        }
    end
    table.sort(items, function(a, b) return a.sort > b.sort end)
    Snacks.picker.pick({
        title = "Zotero references",
        items = items,
        format = function(item)
            local ref = item.value
            return { { ref.alastnm, "Identifier" }, { " " }, { ref.year, "Number" }, { " " }, { ref.title, "Title" } }
        end,
        preview = "preview",
        confirm = function(picker, item)
            picker:close()
            if item then
                on_choice(item)
            end
        end,
    })
end
