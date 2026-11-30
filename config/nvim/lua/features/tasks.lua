-- Task runner (overseer).
local pack = require("pack")

pack.add({ "https://github.com/stevearc/overseer.nvim" })

require("overseer").setup({
    dap = false,
    task_list = { keymaps = { ["<C-j>"] = false, ["<C-k>"] = false } },
})

-- preLaunchTask and postDebugTask of launch.json, where debugging is set up
pack.later(function()
    if pcall(require, "dap") then
        require("overseer").enable_dap()
    end
end)

local map = vim.keymap.set
map("n", "<leader>ow", "<cmd>OverseerToggle!<cr>", { desc = "Task list" })
map("n", "<leader>oo", "<cmd>OverseerRun<cr>", { desc = "Run task" })
map("n", "<leader>ot", "<cmd>OverseerTaskAction<cr>", { desc = "Task action" })
