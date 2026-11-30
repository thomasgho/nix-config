-- nvim --headless -c "luafile smoke.lua"
-- Uses the features the way their keymaps do, with every optional feature
-- on (see `run smoke`), and fails on the first error or wrong result.
local samples = assert(vim.env.SAMPLES, "SAMPLES not set")
local failed = 0

local function settle(ms)
    vim.wait(ms or 300, function() return false end)
end

local function wait_for(what, condition, ms)
    assert(vim.wait(ms or 5000, condition, 50), "timed out waiting for " .. what)
end

-- press keys as a user would
local function keys(lhs)
    vim.api.nvim_feedkeys(vim.keycode(lhs), "mx", false)
    settle(200)
end

local function close_floats()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.api.nvim_win_get_config(win).relative ~= "" then
            pcall(vim.api.nvim_win_close, win, true)
        end
    end
    vim.cmd.stopinsert()
end

local tests = {}

tests["start screen"] = function()
    -- snacks only opens it by itself when there is a screen
    Snacks.dashboard.open()
    settle()
    assert(vim.bo.filetype == "snacks_dashboard", "the start screen is not shown")
    local text = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
    assert(text:find("Neovim loaded %d+ plugins in"), "no start-up line")
    assert(text:find("Restore Session"), "no session entry")
end

-- the yank history reads the clipboard at start-up, when it may hold nothing
tests["an empty clipboard is not reported"] = function()
    assert(vim.fn["provider#clipboard#Executable"]() == "wl-copy", "the stand-in clipboard is not in use")
    for _, n in ipairs(Snacks.notifier.get_history()) do
        assert(not n.msg:find("clipboard", 1, true), n.msg)
    end
end

tests["headings are centred, except over hard-wrapped text"] = function()
    local function margin(file)
        vim.cmd.edit(samples .. "/" .. file)
        return require("render-markdown.state").get(vim.api.nvim_get_current_buf()).heading.left_margin
    end
    assert(margin("sample.md") == 0.5, "headings of a note are not centred")
    assert(margin("wrapped.md") == 0, "headings over hard-wrapped text are not on the left")
end

tests["every locked plugin is used"] = function()
    local lock =
        vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("config") .. "/nvim-pack-lock.json"), "\n"))
    local unused = vim.tbl_filter(function(name) return not require("pack").added[name] end, vim.tbl_keys(lock.plugins))
    assert(#unused == 0, "in the lock but never added: " .. table.concat(unused, ", "))
end

tests["picker"] = function()
    keys("<leader>ff")
    wait_for("the file picker", function() return vim.bo.filetype == "snacks_picker_input" end)
    close_floats()
end

tests["terminal"] = function()
    keys("<c-/>")
    wait_for("the terminal", function() return vim.bo.buftype == "terminal" end)
    assert(vim.api.nvim_win_get_config(0).relative ~= "", "the terminal is not a float")
    keys("<c-/>")
    assert(vim.bo.buftype ~= "terminal", "the terminal did not hide")
end

tests["agent panels"] = function()
    vim.cmd.edit(samples .. "/sample.lua")
    for prefix, program in pairs({ a = "claude", ax = "codex", ao = "opencode" }) do
        keys("<leader>" .. prefix .. "c")
        wait_for(program .. " panel", function() return vim.bo.buftype == "terminal" end)
        local term = vim.api.nvim_get_current_buf()
        assert(vim.api.nvim_win_get_width(0) < vim.o.columns, program .. " panel is not a side panel")
        vim.cmd.stopinsert()
        vim.cmd.wincmd("p")
        if program ~= "claude" then
            -- the stand-in agent echoes the reference pasted into it
            keys("<leader>" .. prefix .. "b")
            wait_for(
                program .. " to receive the file reference",
                function()
                    return table
                        .concat(vim.api.nvim_buf_get_lines(term, 0, -1, false), "\n")
                        :find("sample.lua", 1, true) ~= nil
                end
            )
            vim.cmd.stopinsert()
        end
        -- end of input lets the stand-in exit; the panel closes with it
        vim.api.nvim_chan_send(vim.bo[term].channel, "\n\4")
        wait_for(program .. " to exit", function() return not vim.api.nvim_buf_is_valid(term) end)
    end
    assert(vim.fn.exists(":Brygga") == 2, "no Claude Code bridge")
end

tests["yazi"] = function()
    keys("<leader>e")
    wait_for("yazi", function() return vim.bo.filetype == "yazi" end)
    vim.api.nvim_buf_delete(0, { force = true })
end

tests["format and its toggle"] = function()
    vim.cmd.enew()
    vim.bo.filetype = "lua"
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "local   x   =   1" })
    keys("<leader>cf")
    assert(vim.api.nvim_get_current_line() == "local x = 1", "<leader>cf did not format")
    keys("<leader>uF")
    assert(vim.b.autoformat == false, "<leader>uF did not switch format-on-save off")
    vim.cmd.bwipeout({ bang = true })
end

tests["markdown styles and task board"] = function()
    local heading = vim.api.nvim_get_hl(0, { name = "@markup.heading.2.markdown" })
    assert(heading.cterm.bold and heading.cterm.underline and heading.ctermfg == 7, "markdown.ini is not applied")
    local tasks = require("features.notes.tasks")
    keys("<leader>mo")
    assert(
        vim.api.nvim_buf_get_name(0) == tasks.file,
        ("<leader>mo did not open the board: mode %s, buffer %s (%s)"):format(
            vim.fn.mode(),
            vim.api.nvim_buf_get_name(0),
            vim.bo.filetype
        )
    )
    vim.api.nvim_win_set_cursor(0, { 3, 0 })
    keys("<leader>mx")
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    assert(lines[#lines]:find("^%- %[x%] %*%*Write%*%*"), "ticking a card did not move it to Done")
    assert(vim.fn.exists(":Obsidian") == 2, "obsidian.nvim is not set up for the vault")
end

tests["markdown preview"] = function()
    vim.cmd.edit(samples .. "/sample.md")
    keys("<leader>mp")
    wait_for("the preview server", function() return require("livepreview").is_running() end)
    keys("<leader>mp")
    assert(not require("livepreview").is_running(), "the preview server did not stop")
end

tests["zotero picker"] = function()
    assert(vim.fn.exists(":Zseek") == 2, "zotcite is not loaded for markdown")
    local shown
    require("zotcite.zotero").get_match = function()
        return { { alastnm = "Boldo", year = "2011", title = "Flocq", zotkey = "K1", citekey = "boldo2011flocq" } }
    end
    require("zotcite.seek").refs("boldo", function(choice) shown = choice end)
    wait_for("the reference picker", function() return vim.bo.filetype == "snacks_picker_input" end)
    keys("<cr>")
    wait_for("the chosen reference", function() return shown ~= nil end)
    assert(shown.value.cite == "boldo2011flocq", "wrong reference returned")
end

tests["lean commands"] = function()
    vim.cmd.edit(samples .. "/sample.lean")
    settle(500)
    assert(vim.fn.exists(":Loogle") == 2 and vim.fn.exists(":LeanAbbreviations") == 2, "no Lean pickers")
    assert(vim.fn.maparg("K", "n", false, true).desc:find("interactive hover"), "K is not Lean's hover")
    vim.cmd.LeanAbbreviations()
    wait_for("the abbreviation picker", function() return vim.bo.filetype == "snacks_picker_input" end)
    close_floats()
end

-- Keys reach a second neovim one at a time, as they do from a keyboard.
tests["a Lean abbreviation ends at a closing bracket"] = function()
    local child = vim.fn.jobstart({ "nvim", "--embed", "--headless", samples .. "/sample.lean" }, { rpc = true })
    local function request(...) return vim.rpcrequest(child, ...) end
    wait_for("the second neovim", function() return request("nvim_eval", "maparg(')', 'i')") ~= "" end)
    request("nvim_input", "Go")
    for char in ("(x : \\alpha) y"):gmatch(".") do
        request("nvim_input", char == "<" and "<lt>" or char)
        settle(30)
    end
    local line = request("nvim_get_current_line")
    vim.fn.jobstop(child)
    assert(line == "(x : α) y", "typed line is: " .. line)
end

tests["no number column in a window without line numbers"] = function()
    local function width() return vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].textoff end
    vim.cmd.edit(samples .. "/sample.lua")
    vim.cmd.redraw()
    assert(width() > 0, "no number column beside a file")
    vim.cmd.new()
    vim.wo.number, vim.wo.relativenumber, vim.wo.signcolumn = false, false, "no"
    vim.cmd.redraw()
    local narrow = width()
    vim.cmd.close()
    assert(narrow == 0, "a number column in a window without line numbers")
end

tests["gr and the task prefix do not wait for a longer key"] = function()
    vim.cmd.edit(samples .. "/sample.lua")
    wait_for("the language server", function() return #vim.lsp.get_clients({ bufnr = 0 }) > 0 end)
    for _, key in ipairs({ "grn", "gra", "grr", "gri", "grt", "grx" }) do
        assert(vim.fn.maparg(key, "n") == "", key .. " is mapped")
    end
    assert(vim.fn.maparg("gr", "n", false, true).desc == "References", "gr does not list references")
    assert(vim.fn.maparg("<leader>o", "n") == "", "<leader>o is a key and a prefix")
end

tests["diff view"] = function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir)
    for _, cmd in ipairs({ { "init", "-q" }, { "commit", "-q", "--allow-empty", "-m", "first" } }) do
        local git =
            vim.list_extend({ "git", "-C", dir, "-c", "user.name=test", "-c", "user.email=test@example.org" }, cmd)
        assert(vim.system(git):wait().code == 0, "git " .. cmd[1] .. " failed")
    end
    vim.fn.writefile({ "new" }, dir .. "/file.txt")
    vim.cmd.cd(dir)
    keys("<leader>gdw")
    wait_for("the diff view", function() return require("diffview.lib").get_current_view() ~= nil end)
    keys("<leader>gdq")
    assert(require("diffview.lib").get_current_view() == nil, "the diff view did not close")
end

tests["debug adapters"] = function()
    local dap = require("dap")
    assert(dap.adapters.codelldb and dap.adapters.python, "adapters are not defined")
    assert(#dap.configurations.cpp == 3 and #dap.configurations.python == 2, "launch configurations are missing")
end

tests["no error was reported"] = function()
    local problems = {}
    for _, n in ipairs(Snacks.notifier.get_history()) do
        if n.level == "error" then
            problems[#problems + 1] = n.msg
        end
    end
    assert(#problems == 0, table.concat(problems, "\n"))
end

local order = {
    "start screen",
    "an empty clipboard is not reported",
    "every locked plugin is used",
    "picker",
    "terminal",
    "agent panels",
    "yazi",
    "format and its toggle",
    "markdown styles and task board",
    "headings are centred, except over hard-wrapped text",
    "markdown preview",
    "zotero picker",
    "lean commands",
    "a Lean abbreviation ends at a closing bracket",
    "no number column in a window without line numbers",
    "gr and the task prefix do not wait for a longer key",
    "diff view",
    "debug adapters",
    "no error was reported",
}

local function main()
    vim.api.nvim_exec_autocmds("UIEnter", { modeline = false })
    settle(500)
    for _, name in ipairs(order) do
        -- every test starts in normal mode
        vim.api.nvim_feedkeys(vim.keycode("<C-\\><C-n>"), "nx", false)
        local ok, err = xpcall(tests[name], debug.traceback)
        if ok then
            io.stdout:write(("ok    %s\n"):format(name))
        else
            failed = failed + 1
            io.stdout:write(("FAIL  %s\n      %s\n"):format(name, (err:gsub("\n", "\n      "))))
            pcall(close_floats)
        end
    end
    vim.cmd(failed == 0 and "qa!" or "cq!")
end

vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = vim.schedule_wrap(main) })
