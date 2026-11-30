-- Status line: mode | branch | root, diagnostics, file, symbols ... status,
-- changes | position | clock.
local pack = require("pack")
local hl = require("lib.hl")
local icons = require("lib.icons")
local root = require("lib.root")

local M = {}

local modes = {
    n = { "NORMAL", "Normal" },
    no = { "O-PENDING", "Normal" },
    v = { "VISUAL", "Visual" },
    V = { "V-LINE", "Visual" },
    ["\22"] = { "V-BLOCK", "Visual" },
    s = { "SELECT", "Visual" },
    S = { "S-LINE", "Visual" },
    ["\19"] = { "S-BLOCK", "Visual" },
    i = { "INSERT", "Insert" },
    R = { "REPLACE", "Replace" },
    Rv = { "V-REPLACE", "Replace" },
    c = { "COMMAND", "Normal" },
    r = { "CONFIRM", "Normal" },
    ["!"] = { "SHELL", "Normal" },
    t = { "TERMINAL", "Insert" },
}

local accents = { Normal = "base0D", Insert = "base0B", Visual = "base0E", Replace = "base09" }
local groups = {
    StatuslineB = { fg = "base05", bg = "base02" },
    StatuslineBC = { fg = "base02", bg = "base01" },
    StatuslineC = { fg = "base04", bg = "base01" },
    StatuslineFile = { fg = "base04", bg = "base01", bold = true },
    StatuslineAdded = { fg = "base0B", bg = "base01" },
    StatuslineModified = { fg = "base0D", bg = "base01" },
    StatuslineRemoved = { fg = "base08", bg = "base01" },
}
for mode, accent in pairs(accents) do
    groups["Statusline" .. mode] = { fg = "base01", bg = accent }
    groups["Statusline" .. mode .. "B"] = { fg = accent, bg = "base02" }
    groups["Statusline" .. mode .. "C"] = { fg = accent, bg = "base01" }
end
hl.set(groups)

local function colored(group, text) return ("%%#%s#%s%%#StatuslineC#"):format(group, text) end

-- foreground of an existing group on the bar
local function tinted(group, text) return colored(hl.on(group, "base01"), text) end

local function escape(text) return (text:gsub("%%", "%%%%")) end

local function git_head(dir)
    local git = vim.fs.find(".git", { path = dir, upward = true })[1]
    if not git then
        return nil
    end
    if vim.fn.isdirectory(git) == 0 then
        -- worktree or submodule: .git is a file naming the real directory
        local gitdir = (vim.fn.readfile(git)[1] or ""):match("^gitdir: (.+)$")
        local absolute = gitdir and gitdir:sub(1, 1) == "/"
        git = gitdir and vim.fs.normalize(absolute and gitdir or vim.fs.joinpath(vim.fs.dirname(git), gitdir))
    end
    local ok, head = pcall(vim.fn.readfile, git .. "/HEAD")
    local line = ok and head[1] or ""
    return line:match("^ref: refs/heads/(.+)$") or line:sub(1, 7)
end

vim.api.nvim_create_autocmd({ "BufEnter", "FocusGained", "TermLeave", "DirChanged" }, {
    group = vim.api.nvim_create_augroup("statusline_branch", { clear = true }),
    callback = function(ev)
        local name = vim.api.nvim_buf_get_name(ev.buf)
        local dir = vim.bo[ev.buf].buftype == "" and name ~= "" and vim.fs.dirname(name) or vim.uv.cwd()
        vim.b[ev.buf].statusline_branch = git_head(dir) or ""
    end,
})

local function root_dir()
    local cwd, dir = vim.uv.fs_realpath(vim.uv.cwd()), root.get()
    if dir == cwd then
        return nil
    end
    return tinted("Special", (" \u{f126d}  %s "):format(escape(vim.fs.basename(dir))))
end

local function diagnostics()
    local parts = {}
    for _, level in ipairs({ "Error", "Warn", "Info", "Hint" }) do
        local count = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity[level:upper()] })
        if count > 0 then
            parts[#parts + 1] = tinted("Diagnostic" .. level, icons.diagnostics[level] .. count)
        end
    end
    return #parts > 0 and (" " .. table.concat(parts, " ") .. " ") or nil
end

local function file()
    local path = vim.fn.expand("%:p")
    if path == "" then
        return nil
    end
    local cwd, dir = vim.uv.fs_realpath(vim.uv.cwd()), root.get()
    if vim.startswith(path, cwd .. "/") then
        path = path:sub(#cwd + 2)
    elseif vim.startswith(path, dir .. "/") then
        path = path:sub(#dir + 2)
    end
    local parts = vim.split(path, "/")
    if #parts > 3 then
        parts = { parts[1], "…", parts[#parts - 1], parts[#parts] }
    end
    local name = escape(table.remove(parts))
    local dirs = #parts > 0 and escape(table.concat(parts, "/") .. "/") or ""
    local icon = ""
    local ok, mini_icons = pcall(require, "mini.icons")
    if ok then
        local glyph, group = mini_icons.get("file", vim.fn.expand("%:t"))
        icon = tinted(group, " " .. glyph .. " ")
    end
    name = vim.bo.modified and name or colored("StatuslineFile", name)
    return icon .. " " .. dirs .. name .. (vim.bo.readonly and " \u{f033e} " or "") .. " "
end

-- the path of symbols around the cursor, from Trouble where it is installed
local symbols
pack.later(function()
    local ok, trouble = pcall(require, "trouble")
    symbols = ok
        and trouble.statusline({
            mode = "symbols",
            groups = {},
            title = false,
            filter = { range = true },
            format = "{kind_icon}{symbol.name:Normal}",
        })
end)

local function symbol_path()
    if not symbols or not symbols.has() then
        return nil
    end
    local text = symbols.get():gsub("%%#(.-)#", function(group) return "%#" .. hl.on(group, "base01") .. "#" end)
    return " " .. text:gsub("%%%*", "%%#StatuslineC#") .. " "
end

local function loaded(name) return package.loaded[name] end

local function status()
    local parts = {}
    local profiler = loaded("snacks.profiler") and Snacks.profiler.status()
    if profiler and profiler.cond() then
        parts[#parts + 1] = tinted("DiagnosticError", " " .. escape(profiler[1]()) .. " ")
    end
    local noice = loaded("noice") and require("noice").api.status
    if noice and noice.command.has() then
        parts[#parts + 1] = tinted("Statement", " " .. escape(noice.command.get()) .. " ")
    end
    -- set by the Copilot client (features/ai.lua)
    local copilot = ({ ok = "Special", pending = "DiagnosticWarn", error = "DiagnosticError" })[vim.g.copilot_status]
    if copilot and #vim.lsp.get_clients({ name = "copilot", bufnr = 0 }) > 0 then
        parts[#parts + 1] = tinted(copilot, " " .. icons.kinds.Copilot .. " ")
    end
    if noice and noice.mode.has() then
        parts[#parts + 1] = tinted("Constant", " " .. escape(noice.mode.get()) .. " ")
    end
    if loaded("dap") and require("dap").status() ~= "" then
        parts[#parts + 1] = tinted("Debug", " \u{f46f}  " .. escape(require("dap").status()) .. " ")
    end
    local diff = vim.b.minidiff_summary
    if diff then
        local changes = {}
        for _, kind in ipairs({
            { "add", "Added", "added" },
            { "change", "Modified", "modified" },
            { "delete", "Removed", "removed" },
        }) do
            local count = diff[kind[1]] or 0
            if count > 0 then
                changes[#changes + 1] = colored("Statusline" .. kind[2], icons.git[kind[3]] .. count)
            end
        end
        if #changes > 0 then
            parts[#parts + 1] = " " .. table.concat(changes, " ") .. " "
        end
    end
    return table.concat(parts, "\u{e0b3}")
end

local function position()
    local line, total = vim.fn.line("."), vim.fn.line("$")
    local progress = line == 1 and "Top"
        or line == total and "Bot"
        or ("%2d%%%%"):format(math.floor(line / total * 100))
    return (" %s %3d:%-2d "):format(progress, line, vim.fn.charcol("."))
end

function M.render()
    local mode = modes[vim.fn.mode(true)] or modes[vim.fn.mode()] or modes.n
    local a = "Statusline" .. mode[2]
    local branch = vim.b.statusline_branch
    local left = ("%%#%s# %s "):format(a, mode[1])
    if branch and branch ~= "" then
        left = left .. ("%%#%sB#\u{e0b0}%%#StatuslineB# \u{e0a0} %s %%#StatuslineBC#\u{e0b0}"):format(a, escape(branch))
    else
        left = left .. ("%%#%sC#\u{e0b0}"):format(a)
    end
    local middle = {}
    for _, component in ipairs({ root_dir, diagnostics, file, symbol_path }) do
        middle[#middle + 1] = component()
    end
    return table.concat({
        left,
        "%<%#StatuslineC#",
        table.concat(middle, "\u{e0b1}"),
        "%=",
        status(),
        "%#StatuslineBC#\u{e0b2}%#StatuslineB#",
        position(),
        ("%%#%sB#\u{e0b2}%%#%s# \u{f43a} %s "):format(a, a, os.date("%R")),
    })
end

vim.o.statusline = "%!v:lua.require'features.statusline'.render()"

-- redraw at every full minute, for the clock
vim.uv.new_timer():start((60 - os.date("*t").sec) * 1000, 60000, vim.schedule_wrap(vim.cmd.redrawstatus))

return M
