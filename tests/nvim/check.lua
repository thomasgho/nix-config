-- nvim --headless -c "luafile check.lua"
-- Checks the running configuration; $CHECK is "prebuilt" or "live".
local mode = assert(vim.env.CHECK, "CHECK not set")
local samples = assert(vim.env.SAMPLES, "SAMPLES not set")
local lock = vim.json.decode(table.concat(vim.fn.readfile(assert(vim.env.LOCK, "LOCK not set")), "\n")).plugins

local failed = 0

local function report(name, problems)
    if #problems == 0 then
        io.stdout:write(("ok    %s\n"):format(name))
    else
        failed = failed + 1
        io.stdout:write(("FAIL  %s\n      %s\n"):format(name, table.concat(problems, "\n      ")))
    end
end

local function settle(ms)
    vim.wait(ms, function() return false end)
end

local checks = {}

function checks.features()
    local problems = {}
    for file in vim.fs.dir(vim.fn.stdpath("config") .. "/lua/features") do
        local name = file:match("^(.+)%.lua$")
        if name and not package.loaded["features." .. name] then
            problems[#problems + 1] = name .. " is not loaded"
        end
    end
    return problems
end

function checks.plugins()
    local problems = {}
    local data = vim.fn.stdpath("data")
    for name, entry in pairs(lock) do
        if mode == "prebuilt" then
            if not vim.uv.fs_stat(("%s/site/pack/prebuilt/opt/%s"):format(data, name)) then
                problems[#problems + 1] = name .. " is not in pack/prebuilt"
            end
        else
            local dir = ("%s/site/pack/core/opt/%s"):format(data, name)
            local out = vim.system({ "git", "-C", dir, "rev-parse", "HEAD" }, { text = true }):wait()
            local rev = vim.trim(out.stdout or "")
            if rev ~= entry.rev then
                problems[#problems + 1] = ("%s is at %s, the lock says %s"):format(
                    name,
                    rev ~= "" and rev or "nothing",
                    entry.rev
                )
            end
        end
    end
    return problems
end

-- prebuilt: vim.pack was never asked; live: it left the lock as it was
function checks.lock()
    local problems = {}
    if mode == "prebuilt" then
        if package.loaded["vim.pack"] then
            problems[#problems + 1] = "vim.pack was loaded"
        end
        if vim.uv.fs_stat(vim.fn.stdpath("data") .. "/site/pack/core") then
            problems[#problems + 1] = "vim.pack's plugin directory exists"
        end
    else
        local path = vim.fn.stdpath("config") .. "/nvim-pack-lock.json"
        local written = vim.json.decode(table.concat(vim.fn.readfile(path), "\n")).plugins
        for name, entry in pairs(lock) do
            local now = written[name] or {}
            if now.rev ~= entry.rev or now.src ~= entry.src or now.version ~= entry.version then
                problems[#problems + 1] = name .. " differs in the lock vim.pack wrote"
            end
        end
        for name in pairs(written) do
            if not lock[name] then
                problems[#problems + 1] = name .. " was added to the lock"
            end
        end
    end
    return problems
end

function checks.parsers()
    local problems = {}
    local queries = { "highlights", "injections", "folds", "indents", "locals", "textobjects" }
    for _, file in ipairs(vim.api.nvim_get_runtime_file("parser/*.so", true)) do
        if file:find("/pack/grammars/", 1, true) then
            local lang = vim.fn.fnamemodify(file, ":t:r")
            local ok, err = vim.treesitter.language.add(lang)
            if not ok then
                problems[#problems + 1] = ("%s: parser does not load: %s"):format(lang, err)
            end
            for _, query in ipairs(queries) do
                local parsed, message = pcall(vim.treesitter.query.get, lang, query)
                if not parsed then
                    problems[#problems + 1] = ("%s: %s query: %s"):format(lang, query, message)
                end
            end
        end
    end
    return problems
end

-- languages of the samples that have no tree-sitter grammar
local no_grammar = { lean = true }

function checks.samples()
    local problems = {}
    for _, file in ipairs(vim.fn.sort(vim.fn.glob(samples .. "/*", false, true))) do
        vim.cmd.edit(vim.fn.fnameescape(file))
        settle(300)
        local buf, name = vim.api.nvim_get_current_buf(), vim.fn.fnamemodify(file, ":t")
        local filetype = vim.bo[buf].filetype
        -- opening the file must work in any case; highlighting is the treesitter feature
        if package.loaded["features.treesitter"] and not no_grammar[filetype] then
            local highlighter = vim.treesitter.highlighter.active[buf]
            local captures = 0
            if highlighter then
                local parser = vim.treesitter.get_parser(buf)
                local tree = parser:parse()[1]
                local query = vim.treesitter.query.get(parser:lang(), "highlights")
                for _ in query:iter_captures(tree:root(), buf) do
                    captures = captures + 1
                end
            end
            if captures == 0 then
                problems[#problems + 1] = ("%s (%s) is not highlighted"):format(name, filetype)
            end
        end
    end
    return problems
end

-- what the bars and the sign column show must evaluate without error
function checks.bars()
    local problems = {}
    for _, option in ipairs({ "statusline", "tabline", "statuscolumn" }) do
        local ok, err = pcall(vim.api.nvim_eval_statusline, vim.o[option], {
            use_tabline = option == "tabline",
            use_statuscol_lnum = option == "statuscolumn" and 1 or nil,
        })
        if not ok then
            problems[#problems + 1] = ("%s: %s"):format(option, err)
        end
    end
    return problems
end

-- with the dev role installed: a server attaches, a formatter runs
function checks.tools()
    local problems = {}
    if vim.fn.executable("lua-language-server") == 1 then
        vim.cmd.edit(vim.fn.fnameescape(samples .. "/sample.lua"))
        local buf = vim.api.nvim_get_current_buf()
        local attached = vim.wait(
            15000,
            function() return #vim.lsp.get_clients({ bufnr = buf, name = "lua_ls" }) > 0 end,
            100
        )
        if not attached then
            problems[#problems + 1] = "lua_ls did not attach to sample.lua"
        elseif vim.fn.maparg("gd", "n", false, true).buffer ~= 1 then
            problems[#problems + 1] = "no language server keymaps in sample.lua"
        end
    end
    if vim.fn.executable("stylua") == 1 then
        vim.cmd.enew()
        vim.bo.filetype = "lua"
        vim.api.nvim_buf_set_lines(0, 0, -1, false, { "local   x   =   1" })
        require("conform").format({ bufnr = 0, timeout_ms = 5000 })
        if vim.api.nvim_buf_get_lines(0, 0, -1, false)[1] ~= "local x = 1" then
            problems[#problems + 1] = "stylua did not format a Lua buffer"
        end
        vim.cmd.bwipeout({ bang = true })
    end
    return problems
end

-- errors of :checkhealth that say nothing about this setup: optional
-- programs of snacks' image and explorer modules, and probes of a terminal
-- that a headless run does not have
local health_ignored = { "tools found", "Tool not found", "graphics protocol", "is required to convert images" }

function checks.health()
    local problems = {}
    local modules = {
        "vim.lsp",
        "vim.treesitter",
        "snacks",
        "blink.cmp",
        "noice",
        "which-key",
        "conform",
        "render-markdown",
        "dap",
    }
    for _, module in ipairs(modules) do
        local ok, err = pcall(vim.cmd.checkhealth, module)
        if not ok then
            problems[#problems + 1] = ("%s: %s"):format(module, err)
        else
            local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
            for i, line in ipairs(lines) do
                local ignored = vim.iter(health_ignored)
                    :any(function(pattern) return line:find(pattern, 1, true) ~= nil end)
                if line:find("ERROR", 1, true) and not ignored then
                    problems[#problems + 1] = ("%s: %s %s"):format(module, vim.trim(line), vim.trim(lines[i + 1] or ""))
                end
            end
            vim.cmd.bwipeout({ bang = true })
        end
    end
    return problems
end

function checks.messages()
    local problems = vim.split(vim.api.nvim_exec2("messages", { output = true }).output, "\n")
    for _, n in ipairs(Snacks.notifier.get_history()) do
        if n.level ~= "info" or mode == "prebuilt" then
            problems[#problems + 1] = ("[%s] %s"):format(n.level, n.msg)
        end
    end
    return vim.tbl_filter(function(line) return line ~= "" end, problems)
end

local function main()
    local ok, err = xpcall(function()
        vim.api.nvim_exec_autocmds("UIEnter", { modeline = false })
        settle(500)
        for name in assert(vim.env.CHECKS, "CHECKS not set"):gmatch("%S+") do
            report(name, checks[name]())
        end
    end, debug.traceback)
    if not ok then
        io.stdout:write(err .. "\n")
    end
    vim.cmd((ok and failed == 0) and "qa!" or "cq!")
end

vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = vim.schedule_wrap(main) })
