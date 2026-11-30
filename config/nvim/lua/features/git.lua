-- Git: change signs, diff views, lazygit, history pickers, GitHub.
local pack = require("pack")
local hl = require("lib.hl")
local snacks = require("lib.snacks")
local root = require("lib.root")

pack.add({
    "https://github.com/nvim-mini/mini.nvim",
    "https://github.com/sindrets/diffview.nvim",
})

local map = vim.keymap.set

-- change signs ------------------------------------------------------------

require("mini.diff").setup({
    view = { style = "sign", signs = { add = "▎", change = "▎", delete = "\u{f0da}" } },
})

Snacks.toggle({
    name = "Mini Diff Signs",
    get = function() return vim.g.minidiff_disable ~= true end,
    set = function(state)
        vim.g.minidiff_disable = not state
        require("mini.diff")[state and "enable" or "disable"](0)
        vim.defer_fn(vim.cmd.redraw, 200)
    end,
}):map("<leader>uG")

-- diff views --------------------------------------------------------------

require("diffview").setup({
    enhanced_diff_hl = true,
    view = { default = { layout = "diff2_horizontal" } },
})

-- palette colours; diffview derives its own from other groups
hl.set({
    DiffviewDim1 = "Comment",
    DiffviewPrimary = "Function",
    DiffviewSecondary = "String",
    DiffviewDiffAddAsDelete = "DiffChange",
})

local function git(...)
    local out = vim.system({ "git", ... }, { text = true }):wait()
    return out.code == 0 and vim.trim(out.stdout) or nil
end

-- working tree against the merge base with origin's default branch
vim.api.nvim_create_user_command("DiffOrigin", function()
    if require("diffview.lib").get_current_view() then
        return vim.cmd.DiffviewClose()
    end
    local base = git("rev-parse", "--abbrev-ref", "origin/HEAD")
    for _, branch in ipairs({ "origin/main", "origin/master", "main", "master" }) do
        base = base or (git("rev-parse", "--verify", "--quiet", branch) and branch)
    end
    if not base then
        return vim.notify("diffview: no main or master branch found", vim.log.levels.WARN)
    end
    vim.cmd.DiffviewOpen(git("merge-base", base, "HEAD") or base)
end, { desc = "Diff working tree against origin's default branch" })

map("n", "<leader>gd", "", { desc = "+diff (view)" })
map("n", "<leader>gdd", "<cmd>DiffOrigin<cr>", { desc = "Side-by-side: branch vs origin" })
map("n", "<leader>gdw", "<cmd>DiffviewOpen<cr>", { desc = "Side-by-side: working tree" })
map("n", "<leader>gdf", "<cmd>DiffviewFileHistory %<cr>", { desc = "Side-by-side: file history" })
map("n", "<leader>gdq", "<cmd>DiffviewClose<cr>", { desc = "Close diff view" })
map("n", "<leader>gdo", function() require("mini.diff").toggle_overlay(0) end, { desc = "Inline overlay (toggle)" })

-- lazygit, history, browse ------------------------------------------------

-- lazygit keeps its own configuration file
snacks.configure("lazygit", { configure = false })
snacks.configure("styles", { lazygit = require("lib.float") })

if vim.fn.executable("lazygit") == 1 then
    map("n", "<leader>gg", function() Snacks.lazygit({ cwd = root.git() }) end, { desc = "Lazygit (Root Dir)" })
    map("n", "<leader>gG", function() Snacks.lazygit() end, { desc = "Lazygit (cwd)" })
end

map("n", "<leader>gs", function() Snacks.picker.git_status() end, { desc = "Git Status" })
map("n", "<leader>gl", function() Snacks.picker.git_log({ cwd = root.git() }) end, { desc = "Git Log" })
map("n", "<leader>gL", function() Snacks.picker.git_log() end, { desc = "Git Log (cwd)" })
map("n", "<leader>gb", function() Snacks.picker.git_log_line() end, { desc = "Git Blame Line" })
map("n", "<leader>gf", function() Snacks.picker.git_log_file() end, { desc = "Git Current File History" })
map({ "n", "x" }, "<leader>gB", function() Snacks.gitbrowse() end, { desc = "Git Browse (open)" })
map({ "n", "x" }, "<leader>gY", function()
    Snacks.gitbrowse({ open = function(url) vim.fn.setreg("+", url) end, notify = false })
end, { desc = "Git Browse (copy)" })

-- GitHub issues and pull requests -----------------------------------------

if vim.fn.executable("gh") == 1 then
    pack.add({
        "https://github.com/nvim-lua/plenary.nvim",
        "https://github.com/pwntester/octo.nvim",
    })

    require("octo").setup({
        enable_builtin = true,
        default_to_projects_v2 = true,
        default_merge_method = "squash",
        picker = "snacks",
        -- a token without the project scope is not an error to report at every start
        suppress_missing_scope = { projects_v2 = true },
    })
    vim.treesitter.language.register("markdown", "octo")

    -- palette colours; octo's own are GitHub's fixed ones
    local groups = {
        OctoBubble = { fg = "base05", bg = "base02" },
        OctoBubbleGrey = { fg = "base05", bg = "base02" },
        OctoBubbleDelimiterGrey = { fg = "base02" },
        OctoGrey = { fg = "base03" },
        OctoGreyFloat = { fg = "base03", bg = "base00" },
        OctoViewer = { fg = "base00", bg = "base0D" },
        OctoEditable = { bg = "base00" },
        OctoNormalFloat = { fg = "base05" },
        OctoStrikethrough = { fg = "base03", strikethrough = true },
        OctoUnderline = { fg = "base05", underline = true },
        OctoFilePanelCounter = { fg = "base08", bold = true },
        OctoFilePanelTitle = { fg = "base0D", bold = true },
        OctoReviewDiffAdd = "DiffAdd",
        OctoReviewDiffDelete = "DiffDelete",
        OctoReviewDiffAddText = { fg = "base00", bg = "base0B" },
        OctoReviewDiffDeleteText = { fg = "base00", bg = "base08" },
    }
    for name, color in pairs({ Blue = "base0D", Green = "base0B", Purple = "base0E", Red = "base08", Yellow = "base0A" }) do
        groups["Octo" .. name] = { fg = color }
        groups["Octo" .. name .. "Float"] = { fg = color, bg = "base00" }
        groups["OctoBubble" .. name] = { fg = "base00", bg = color }
        groups["OctoBubbleDelimiter" .. name] = { fg = color }
    end
    hl.set(groups)

    map("n", "<leader>gi", "<cmd>Octo issue list<cr>", { desc = "List Issues (Octo)" })
    map("n", "<leader>gI", "<cmd>Octo issue search<cr>", { desc = "Search Issues (Octo)" })
    map("n", "<leader>gp", "<cmd>Octo pr list<cr>", { desc = "List PRs (Octo)" })
    map("n", "<leader>gP", "<cmd>Octo pr search<cr>", { desc = "Search PRs (Octo)" })
    map("n", "<leader>gr", "<cmd>Octo repo list<cr>", { desc = "List Repos (Octo)" })
    map("n", "<leader>gS", "<cmd>Octo search<cr>", { desc = "Search (Octo)" })

    local group = vim.api.nvim_create_augroup("git_octo", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = "octo",
        callback = function(ev)
            map("i", "@", "@<C-x><C-o>", { buffer = ev.buf, silent = true })
            map("i", "#", "#<C-x><C-o>", { buffer = ev.buf, silent = true })
            local prefixes = {
                a = "assignee",
                c = "comment/code",
                l = "label",
                i = "issue",
                r = "react",
                p = "pr",
                pr = "rebase",
                ps = "squash",
                v = "review",
                g = "goto_issue",
            }
            for key, name in pairs(prefixes) do
                map("n", "<localleader>" .. key, "", { buffer = ev.buf, desc = ("+%s (Octo)"):format(name) })
            end
        end,
    })
    -- lets a saved session keep octo windows
    vim.api.nvim_create_autocmd("ExitPre", {
        group = group,
        callback = function()
            for _, win in ipairs(vim.api.nvim_list_wins()) do
                local buf = vim.api.nvim_win_get_buf(win)
                if vim.bo[buf].filetype == "octo" then
                    vim.bo[buf].buftype = ""
                end
            end
        end,
    })
end
