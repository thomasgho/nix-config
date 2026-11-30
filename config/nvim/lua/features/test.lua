-- Running tests (neotest).
local pack = require("pack")
local hl = require("lib.hl")

pack.add({
    "https://github.com/nvim-lua/plenary.nvim",
    "https://github.com/nvim-neotest/nvim-nio",
    "https://github.com/nvim-neotest/neotest",
    "https://github.com/nvim-neotest/neotest-python",
})

local function neotest() return require("neotest") end

-- set up once every feature is loaded, to use what they provide
pack.later(function()
    local adapters = { require("neotest-python") }
    local has_rust, rust = pcall(require, "rustaceanvim.neotest")
    if has_rust then
        adapters[#adapters + 1] = rust
    end
    local consumers = {}
    local has_overseer, overseer = pcall(require, "neotest.consumers.overseer")
    if has_overseer and pcall(require, "overseer") then
        consumers.overseer = overseer
    end
    local has_trouble, trouble = pcall(require, "trouble")
    if has_trouble then
        -- refresh the Trouble list when a run finishes, close it when all pass
        consumers.trouble = function(client)
            client.listeners.results = function(adapter_id, results, partial)
                if partial then
                    return
                end
                local tree = assert(client:get_position(nil, { adapter = adapter_id }))
                local failed = 0
                for id, result in pairs(results) do
                    if result.status == "failed" and tree:get_key(id) then
                        failed = failed + 1
                    end
                end
                vim.schedule(function()
                    if trouble.is_open() then
                        trouble.refresh()
                        if failed == 0 then
                            trouble.close()
                        end
                    end
                end)
            end
            return {}
        end
    end

    vim.diagnostic.config({
        virtual_text = {
            format = function(diagnostic) return (diagnostic.message:gsub("%s+", " "):gsub("^%s+", "")) end,
        },
    }, vim.api.nvim_create_namespace("neotest"))

    neotest().setup({
        adapters = adapters,
        consumers = consumers,
        status = { virtual_text = true },
        output = { open_on_run = true },
        quickfix = {
            open = function()
                if has_trouble then
                    trouble.open({ mode = "quickfix", focus = false })
                else
                    vim.cmd.copen()
                end
            end,
        },
    })
end)

-- the three neotest colours that are not ANSI colours
hl.set({
    NeotestExpandMarker = { fg = "base03" },
    NeotestIndent = { fg = "base03" },
    NeotestMarked = { fg = "base09", bold = true },
})

local map = vim.keymap.set
map("n", "<leader>t", "", { desc = "+test" })
map("n", "<leader>ta", function() neotest().run.attach() end, { desc = "Attach to Test (Neotest)" })
map("n", "<leader>tt", function() neotest().run.run(vim.fn.expand("%")) end, { desc = "Run File (Neotest)" })
map("n", "<leader>tT", function() neotest().run.run(vim.uv.cwd()) end, { desc = "Run All Test Files (Neotest)" })
map("n", "<leader>tr", function() neotest().run.run() end, { desc = "Run Nearest (Neotest)" })
map("n", "<leader>tl", function() neotest().run.run_last() end, { desc = "Run Last (Neotest)" })
map("n", "<leader>ts", function() neotest().summary.toggle() end, { desc = "Toggle Summary (Neotest)" })
map(
    "n",
    "<leader>to",
    function() neotest().output.open({ enter = true, auto_close = true }) end,
    { desc = "Show Output (Neotest)" }
)
map("n", "<leader>tO", function() neotest().output_panel.toggle() end, { desc = "Toggle Output Panel (Neotest)" })
map("n", "<leader>tS", function() neotest().run.stop() end, { desc = "Stop (Neotest)" })
map("n", "<leader>tw", function() neotest().watch.toggle(vim.fn.expand("%")) end, { desc = "Toggle Watch (Neotest)" })
map("n", "<leader>td", function() neotest().run.run({ strategy = "dap" }) end, { desc = "Debug Nearest" })
