-- nvim --headless -c "luafile lean.lua"
-- Lean with a real toolchain (see `run lean`): the server, the infoview and
-- what draws its diagrams.
local sample = assert(vim.env.SAMPLES, "SAMPLES not set") .. "/sample.lean"
local failed = 0

local function wait_for(what, condition, ms)
    assert(vim.wait(ms or 60000, condition, 100), "timed out waiting for " .. what)
end

local function infoview()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.bo[buf].filetype == "leaninfo" then
            return win, table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
        end
    end
    return nil, ""
end

-- move the cursor and wait for the infoview to show `text`
local function shows(line, text)
    vim.api.nvim_win_set_cursor(0, { line, 2 })
    vim.cmd.doautocmd("CursorMoved")
    wait_for(("%q in the infoview at line %d"):format(text, line), function()
        local _, shown = infoview()
        return shown:find(text, 1, true) ~= nil
    end)
end

local tests = {
    {
        "the server checks the file",
        function()
            vim.cmd.edit(sample)
            wait_for("the Lean server", function() return #vim.lsp.get_clients({ bufnr = 0, name = "leanls" }) > 0 end)
            wait_for("the result of #eval", function()
                return vim.iter(vim.diagnostic.get(0)):any(function(d) return d.message == "42" end)
            end)
            local errors = vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR })
            assert(#errors == 0, vim.inspect(errors))
        end,
    },
    {
        "the infoview follows the cursor",
        function()
            shows(3, "⊢ q")
            shows(4, "⊢ p")
            shows(8, "42")
        end,
    },
    {
        "the infoview has no number column",
        function()
            local win = assert(infoview(), "no infoview")
            assert(vim.fn.getwininfo(win)[1].textoff == 0, "a number column in the infoview")
        end,
    },
    {
        "hover shows a type",
        function()
            local position =
                { textDocument = vim.lsp.util.make_text_document_params(0), position = { line = 5, character = 5 } }
            local answer = vim.lsp.buf_request_sync(0, "textDocument/hover", position, 20000)
            local _, reply = next(answer or {})
            local text = reply and reply.result and reply.result.contents.value or ""
            assert(text:find("double (n : Nat) : Nat", 1, true), "hover says: " .. text)
        end,
    },
    {
        "K opens Lean's own hover",
        function()
            vim.api.nvim_win_set_cursor(0, { 6, 5 })
            vim.api.nvim_feedkeys("K", "mx", false)
            local function hover()
                for _, win in ipairs(vim.api.nvim_list_wins()) do
                    local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
                    if vim.api.nvim_win_get_config(win).relative ~= "" and table.concat(lines, "\n"):find("Nat") then
                        return vim.api.nvim_win_get_buf(win)
                    end
                end
            end
            assert(vim.wait(20000, hover, 100), "no hover window")
            -- in Lean's hover, the terms can be followed
            local followed = vim.iter(vim.api.nvim_buf_get_keymap(hover(), "n"))
                :any(function(m) return m.lhs == "gd" end)
            assert(followed, "the hover window is not Lean's")
        end,
    },
    {
        "the library that draws diagrams is found",
        function() assert(require("tui.svg").available(), "libresvg does not load") end,
    },
    {
        "no error was reported",
        function()
            local problems = {}
            for _, n in ipairs(Snacks.notifier.get_history()) do
                if n.level == "error" or n.level == "warn" then
                    problems[#problems + 1] = n.msg
                end
            end
            assert(#problems == 0 and vim.v.errmsg == "", table.concat(problems, "\n") .. vim.v.errmsg)
        end,
    },
}

local function main()
    for _, test in ipairs(tests) do
        local ok, err = xpcall(test[2], debug.traceback)
        if ok then
            io.stdout:write(("ok    %s\n"):format(test[1]))
        else
            failed = failed + 1
            io.stdout:write(("FAIL  %s\n      %s\n"):format(test[1], (err:gsub("\n", "\n      "))))
        end
    end
    vim.cmd(failed == 0 and "qa!" or "cq!")
end

vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = vim.schedule_wrap(main) })
