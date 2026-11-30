-- Fuzzy finder: files, text, buffers, history, help.
local snacks = require("lib.snacks")
local root = require("lib.root")

snacks.configure("picker", {
    enabled = true,
    -- full screen: list on the left, preview on the right
    layout = {
        layout = {
            box = "horizontal",
            width = 0,
            height = 0,
            border = "none",
            backdrop = false,
            {
                box = "vertical",
                border = "none",
                title = "{title} {live} {flags}",
                { win = "input", height = 1, border = "bottom" },
                { win = "list", border = "none" },
            },
            { win = "preview", title = "{preview}", border = "left", width = 0.5 },
        },
    },
    actions = {
        toggle_cwd = function(picker)
            local dir = root.get(picker.input.filter.current_buf)
            local cwd = vim.fs.normalize(vim.uv.cwd())
            picker:set_cwd(picker:cwd() == dir and cwd or dir)
            picker:find()
        end,
    },
    win = {
        input = { keys = { ["<a-c>"] = { "toggle_cwd", mode = { "n", "i" } } } },
    },
})

local function pick(source, opts)
    return function() Snacks.picker[source](opts) end
end

local function in_root(source)
    return function() Snacks.picker[source]({ cwd = root.get() }) end
end

local map = vim.keymap.set
map("n", "<leader>,", pick("buffers"), { desc = "Buffers" })
map("n", "<leader>/", in_root("grep"), { desc = "Grep (Root Dir)" })
map("n", "<leader>:", pick("command_history"), { desc = "Command History" })
map("n", "<leader><space>", in_root("files"), { desc = "Find Files (Root Dir)" })

map("n", "<leader>fb", pick("buffers"), { desc = "Buffers" })
map("n", "<leader>fB", pick("buffers", { hidden = true, nofile = true }), { desc = "Buffers (all)" })
map(
    "n",
    "<leader>fc",
    function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end,
    { desc = "Find Config File" }
)
map("n", "<leader>ff", in_root("files"), { desc = "Find Files (Root Dir)" })
map("n", "<leader>fF", pick("files"), { desc = "Find Files (cwd)" })
map("n", "<leader>fg", pick("git_files"), { desc = "Find Files (git-files)" })
map("n", "<leader>fr", pick("recent"), { desc = "Recent" })
map("n", "<leader>fR", pick("recent", { filter = { cwd = true } }), { desc = "Recent (cwd)" })
map("n", "<leader>fp", pick("projects"), { desc = "Projects" })

map("n", "<leader>sb", pick("lines"), { desc = "Buffer Lines" })
map("n", "<leader>sB", pick("grep_buffers"), { desc = "Grep Open Buffers" })
map("n", "<leader>sg", in_root("grep"), { desc = "Grep (Root Dir)" })
map("n", "<leader>sG", pick("grep"), { desc = "Grep (cwd)" })
map({ "n", "x" }, "<leader>sw", in_root("grep_word"), { desc = "Visual selection or word (Root Dir)" })
map({ "n", "x" }, "<leader>sW", pick("grep_word"), { desc = "Visual selection or word (cwd)" })
map("n", '<leader>s"', pick("registers"), { desc = "Registers" })
map("n", "<leader>s/", pick("search_history"), { desc = "Search History" })
map("n", "<leader>sa", pick("autocmds"), { desc = "Autocmds" })
map("n", "<leader>sc", pick("command_history"), { desc = "Command History" })
map("n", "<leader>sC", pick("commands"), { desc = "Commands" })
map("n", "<leader>sd", pick("diagnostics"), { desc = "Diagnostics" })
map("n", "<leader>sD", pick("diagnostics_buffer"), { desc = "Buffer Diagnostics" })
map("n", "<leader>sh", pick("help"), { desc = "Help Pages" })
map("n", "<leader>sH", pick("highlights"), { desc = "Highlights" })
map("n", "<leader>si", pick("icons"), { desc = "Icons" })
map("n", "<leader>sj", pick("jumps"), { desc = "Jumps" })
map("n", "<leader>sk", pick("keymaps"), { desc = "Keymaps" })
map("n", "<leader>sl", pick("loclist"), { desc = "Location List" })
map("n", "<leader>sM", pick("man"), { desc = "Man Pages" })
map("n", "<leader>sm", pick("marks"), { desc = "Marks" })
map("n", "<leader>sR", pick("resume"), { desc = "Resume" })
map("n", "<leader>sq", pick("qflist"), { desc = "Quickfix List" })
map("n", "<leader>su", pick("undo"), { desc = "Undotree" })
