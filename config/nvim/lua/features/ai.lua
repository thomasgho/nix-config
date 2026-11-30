-- Coding agents in a side panel, and Copilot's inline suggestions.
-- Each part is set up only if its program is installed.
local pack = require("pack")
require("lib.snacks")

local map = vim.keymap.set

-- agent panels ------------------------------------------------------------

local panel = { position = "right", width = 0.4 }

-- the panel last shown for each program
local shown = {}

local function open(agent, args)
    local cmd = vim.list_extend({ agent.program }, args or {})
    shown[agent.program] = Snacks.terminal.toggle(cmd, { win = panel })
end

-- opencode has no session picker on its command line
local function opencode_session(agent)
    local out = vim.system({ "opencode", "session", "list", "--format", "json" }, { text = true }):wait()
    local ok, sessions = pcall(vim.json.decode, out.stdout or "")
    if not ok or vim.tbl_isempty(sessions) then
        return vim.notify("opencode: no sessions to resume", vim.log.levels.WARN)
    end
    local function title(session) return session.title or session.id end
    vim.ui.select(sessions, { prompt = "Resume session", format_item = title }, function(session)
        if session then
            open(agent, { "--session", session.id })
        end
    end)
end

-- resume: arguments that let the program offer its sessions, or a function
-- bridge: files and selections reach the program through an editor plugin
local agents = {
    {
        program = "claude",
        name = "Claude",
        group = "ai",
        prefix = "<leader>a",
        resume = { "--resume" },
        continue = { "--continue" },
        bridge = true,
    },
    {
        program = "codex",
        name = "Codex",
        prefix = "<leader>ax",
        resume = { "resume" },
        continue = { "resume", "--last" },
    },
    {
        program = "opencode",
        name = "opencode",
        prefix = "<leader>ao",
        resume = opencode_session,
        continue = { "--continue" },
    },
}

local function toggle(agent, args)
    return function()
        if type(args) == "function" then
            args(agent)
        else
            open(agent, args)
        end
    end
end

-- Put a reference to the file, or to the selected lines, into the agent's
-- prompt as a bracketed paste.
local function send(agent, selection)
    return function()
        local term = shown[agent.program]
        if not (term and term:buf_valid()) then
            return vim.notify(agent.name .. " is not running", vim.log.levels.WARN)
        end
        local ref = vim.fn.expand("%:.")
        if selection then
            local first, last = vim.fn.line("v"), vim.fn.line(".")
            ref = ("%s:%d-%d"):format(ref, math.min(first, last), math.max(first, last))
            vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
        end
        vim.api.nvim_chan_send(vim.bo[term.buf].channel, "\27[200~" .. ref .. " \27[201~")
        term:show():focus()
        vim.cmd.startinsert()
    end
end

for _, agent in ipairs(agents) do
    if vim.fn.executable(agent.program) == 1 then
        local prefix = agent.prefix
        map({ "n", "x" }, prefix, "", { desc = "+" .. (agent.group or agent.name:lower()) })
        map("n", prefix .. "c", toggle(agent), { desc = "Toggle " .. agent.name })
        map("n", prefix .. "r", toggle(agent, agent.resume), { desc = "Resume " .. agent.name })
        map("n", prefix .. "C", toggle(agent, agent.continue), { desc = "Continue " .. agent.name })
        if not agent.bridge then
            map("n", prefix .. "b", send(agent, false), { desc = "Add current buffer" })
            map("x", prefix .. "s", send(agent, true), { desc = "Send selection" })
        end
    end
end

-- Claude Code also talks to the editor directly (selection, diagnostics,
-- diffs); files reach it through that bridge.
if vim.fn.executable("claude") == 1 then
    pack.add({ { src = "https://github.com/ThorstenRhau/brygga.nvim", version = vim.version.range("*") } })
    require("brygga").setup()

    map("n", "<leader>ab", "<cmd>Brygga send<cr>", { desc = "Add current buffer" })
    map("x", "<leader>as", ":Brygga send<cr>", { desc = "Send selection" })
    map("n", "<leader>aS", "<cmd>Brygga<cr>", { desc = "Brygga status" })
end

-- Copilot -----------------------------------------------------------------

if vim.fn.executable("copilot-language-server") == 1 then
    pack.add({ "https://github.com/neovim/nvim-lspconfig" })

    vim.lsp.config("copilot", {
        handlers = {
            -- read by the status line
            didChangeStatus = function(err, result)
                if not err then
                    vim.g.copilot_status = result.kind ~= "Normal" and "error" or result.busy and "pending" or "ok"
                    if result.status == "Error" then
                        vim.notify("Copilot: sign in with :LspCopilotSignIn", vim.log.levels.ERROR)
                    end
                end
            end,
        },
    })
    vim.lsp.enable("copilot")
    vim.lsp.inline_completion.enable()

    vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("ai_copilot", { clear = true }),
        callback = function(ev)
            if vim.lsp.get_client_by_id(ev.data.client_id).name ~= "copilot" then
                return
            end
            map(
                { "i", "n" },
                "<M-]>",
                function() vim.lsp.inline_completion.select({ count = 1 }) end,
                { buffer = ev.buf, desc = "Next Copilot Suggestion" }
            )
            map(
                { "i", "n" },
                "<M-[>",
                function() vim.lsp.inline_completion.select({ count = -1 }) end,
                { buffer = ev.buf, desc = "Prev Copilot Suggestion" }
            )
        end,
    })
end
