-- Markdown and notes: in-buffer rendering, browser preview, inline images,
-- and the notes vault with its task board.
local pack = require("pack")
local snacks = require("lib.snacks")
local tasks = require("features.notes.tasks")

-- The vault is the directory named by $NOTES_VAULT, where it exists.
local vault = vim.fs.normalize(vim.env.NOTES_VAULT or "")
vault = vim.uv.fs_stat(vault) and vault or nil
tasks.file = vault and vault .. "/tasks.md"

-- Whether the paragraphs of a buffer are broken into short lines. Such text
-- fills only the left of a wide window. Lines that continue a paragraph or a
-- list item are weighed against lines too long to have been wrapped by hand.
local function hard_wrapped(buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, 400, false)
    local continued, long, previous = 0, 0, false
    -- front matter and fenced code are skipped
    local skipping = lines[1] == "---" and "^%-%-%-$" or nil
    for i, line in ipairs(lines) do
        local text = false
        if skipping then
            if i > 1 and line:find(skipping) then
                skipping = nil
            end
        elseif line:find("^%s*```") then
            skipping = "^%s*```"
        else
            -- not blank, and not a heading, table, quote, rule or indented code
            text = line:find("%w") ~= nil and not line:find("^%s*[#|>]") and not line:find("^    ")
        end
        local item = line:find("^%s*[-*+] ") or line:find("^%s*%d+[.)] ")
        if text and #line > 120 then
            long = long + 1
        elseif text and previous and not item then
            continued = continued + 1
        end
        previous = text
    end
    return continued >= 3 and continued > long
end

-- Headings are centred over text that spans the window, and stay on the left
-- over hard-wrapped text. Defined before the plugin is added, so that a buffer
-- gets its layout before the plugin first looks at it.
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("notes_heading_side", { clear = true }),
    pattern = "markdown",
    callback = function(ev)
        if hard_wrapped(ev.buf) then
            require("render-markdown").render({
                buf = ev.buf,
                config = { heading = { left_margin = 0, left_pad = 0, right_pad = 0 } },
            })
        end
    end,
})

pack.add({
    "https://github.com/MeanderingProgrammer/render-markdown.nvim",
    "https://github.com/brianhuster/live-preview.nvim",
})

local map = vim.keymap.set
map("n", "<leader>m", "", { desc = "+markdown/notes" })

-- rendering ---------------------------------------------------------------

-- Laid out like yazi's preview: centred headings, the first between double
-- rules, no coloured bands. The task board renders as on the Kanban board.
require("render-markdown").setup({
    render_modes = true,
    custom_handlers = { markdown = { extends = true, parse = tasks.render } },
    heading = {
        sign = false,
        position = "inline",
        icons = { "" },
        width = "block",
        left_margin = 0.5,
        left_pad = { 3, 0 },
        right_pad = { 3, 0 },
        border = { true, false },
        border_virtual = true,
        above = "═",
        below = "═",
    },
    callout = {
        agent = {
            raw = "[!agent]",
            rendered = "\u{f06a9} Agent",
            highlight = "RenderMarkdownHint",
            category = "obsidian",
        },
    },
    code = {
        sign = false,
        width = "block",
        right_pad = 1,
        language = false,
        disable_background = true,
        border = "hide",
        left_pad = 4,
        inline_pad = 0,
    },
    bullet = { icons = { "•" } },
    quote = { icon = "▌" },
    pipe_table = { preset = "round", cell = "padded" },
    dash = { icon = "─", width = "full" },
    checkbox = {
        checked = { scope_highlight = "@markup.strikethrough" },
        -- [-] is a dropped task
        custom = {
            todo = {
                raw = "[-]",
                rendered = "\u{f073a} ",
                highlight = "Comment",
                scope_highlight = "@markup.strikethrough",
            },
        },
    },
    link = { enabled = false },
    latex = { enabled = false },
})
require("features.notes.styles").setup()

Snacks.toggle({
    name = "Render Markdown",
    get = require("render-markdown").get,
    set = require("render-markdown").set,
}):map("<leader>um")

-- images inline; math stays as source
snacks.configure("image", {
    enabled = true,
    doc = { inline = true, max_width = 80, max_height = 20 },
    math = { enabled = false },
})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("notes_markdown", { clear = true }),
    pattern = "markdown",
    callback = function(ev)
        map("n", "<leader>mr", "<cmd>RenderMarkdown toggle<cr>", { buffer = ev.buf, desc = "Toggle in-buffer render" })
        map("n", "<leader>mp", function()
            local preview = require("livepreview")
            if preview.is_running() then
                preview.close()
            else
                vim.cmd.LivePreview("start")
            end
        end, { buffer = ev.buf, desc = "Preview in browser" })
    end,
})

-- the vault ---------------------------------------------------------------

if not vault then
    return
end

pack.add({ { src = "https://github.com/obsidian-nvim/obsidian.nvim", version = vim.version.range("*") } })

require("obsidian").setup({
    legacy_commands = false,
    workspaces = { { name = vim.fs.basename(vault), path = vault } },
    -- readable file names: "Sparse Solvers" -> sparse-solvers.md
    note_id_func = function(title, dir) return require("obsidian.builtin").title_id(title, dir) end,
    -- keep in step with .obsidian/daily-notes.json in the vault
    daily_notes = { folder = "log/daily", date_format = "YYYY-MM-DD", template = "daily.md", default_tags = {} },
    -- the vault's templates own the frontmatter
    frontmatter = { enabled = false },
    templates = {
        folder = "templates",
        customizations = {
            paper = {
                notes_subdir = "literature",
                -- the title is the citekey: "boldo2011flocq" -> @boldo2011flocq.md
                note_id_func = function(title) return "@" .. (title:gsub("^@", "")) end,
            },
            idea = { notes_subdir = "ideas" },
            concept = { notes_subdir = "wiki" },
            meeting = { notes_subdir = "log/meetings" },
            talk = { notes_subdir = "log/talks" },
        },
    },
    file = { ignore_filters = { "projects/*/code/", "literature/_import/" } },
    attachments = { folder = "attachments" },
    checkbox = { order = { " ", "x" } },
    picker = { name = "snacks.picker" },
    -- render-markdown does the rendering
    ui = { enable = false },
})

-- obsidian.nvim runs its own language server in the vault; marksman beside
-- it would list every definition and reference twice
vim.lsp.config("marksman", {
    root_dir = function(buf, on_dir)
        local path = vim.api.nvim_buf_get_name(buf)
        if not vim.startswith(path, vault .. "/") then
            on_dir(vim.fs.root(buf, { ".marksman.toml", ".git" }) or vim.fs.dirname(path))
        end
    end,
})

map("n", "<leader>mn", "<cmd>Obsidian new<cr>", { desc = "New note" })
map("n", "<leader>mt", "<cmd>Obsidian new_from_template<cr>", { desc = "New note from template" })
map("n", "<leader>mf", "<cmd>Obsidian quick_switch<cr>", { desc = "Find note" })
map("n", "<leader>ms", "<cmd>Obsidian search<cr>", { desc = "Search notes" })
map("n", "<leader>md", "<cmd>Obsidian today<cr>", { desc = "Daily note" })
map("n", "<leader>mb", "<cmd>Obsidian backlinks<cr>", { desc = "Backlinks" })
map("n", "<leader>ml", "<cmd>Obsidian links<cr>", { desc = "Links in note" })
map("n", "<leader>mT", "<cmd>Obsidian toc<cr>", { desc = "Table of contents" })
map("n", "<leader>mo", tasks.open, { desc = "Task board" })
map("n", "<leader>mc", tasks.capture, { desc = "New task (linked from here)" })
map("n", "<leader>mm", tasks.move_card, { desc = "Move task to lane" })
map("n", "<leader>mx", tasks.toggle_done, { desc = "Tick task" })
map("n", "<leader>m-", tasks.drop, { desc = "Drop task" })
map("n", "<leader>m!", tasks.set_deadline, { desc = "Task deadline" })
