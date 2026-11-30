-- Debugging (DAP): C, C++ and Rust through codelldb, Python through debugpy.
local pack = require("pack")

pack.add({
    "https://github.com/mfussenegger/nvim-dap",
    "https://github.com/nvim-neotest/nvim-nio",
    "https://github.com/rcarriga/nvim-dap-ui",
    "https://github.com/theHamsta/nvim-dap-virtual-text",
})

local dap = require("dap")
local ui = require("dapui")

-- launch.json may contain comments
require("dap.ext.vscode").json_decode = function(text) return vim.json.decode(text, { skip_comments = true }) end

local function ask(prompt, default, completion)
    return function() return vim.fn.input(prompt, default and default() or "", completion) end
end

local function ask_args() return vim.split(vim.fn.input("Arguments: "), " ", { trimempty = true }) end

-- adapters and launch configurations --------------------------------------

if vim.fn.executable("codelldb") == 1 then
    dap.adapters.codelldb = {
        type = "server",
        port = "${port}",
        executable = { command = "codelldb", args = { "--port", "${port}" } },
    }
end

local executable = ask("Executable: ", function() return vim.fn.getcwd() .. "/build/" end, "file")
local native = {
    type = "codelldb",
    request = "launch",
    program = executable,
    cwd = "${workspaceFolder}",
    stopOnEntry = false,
    runInTerminal = false,
}
dap.configurations.c = {
    vim.tbl_extend("error", { name = "Launch", args = {} }, native),
    vim.tbl_extend("error", { name = "Launch with arguments", args = ask_args }, native),
    {
        name = "Attach to process",
        type = "codelldb",
        request = "attach",
        pid = require("dap.utils").pick_process,
        cwd = "${workspaceFolder}",
    },
}
dap.configurations.cpp = dap.configurations.c

if vim.fn.executable("debugpy-adapter") == 1 then
    dap.adapters.python = { type = "executable", command = "debugpy-adapter" }
end

-- a file is launched with the interpreter of the project's uv environment
if vim.fn.executable("uv") == 1 then
    local function uv_python()
        local cmd = { "uv", "run", "python", "-c", "import sys; print(sys.executable)" }
        return vim.trim(vim.system(cmd, { text = true }):wait().stdout or "")
    end
    local python = { type = "python", request = "launch", program = "${file}", pythonPath = uv_python }
    dap.configurations.python = {
        vim.tbl_extend("error", { name = "Launch file (uv)" }, python),
        vim.tbl_extend("error", { name = "Launch file with arguments (uv)", args = ask_args }, python),
    }
end

-- interface ---------------------------------------------------------------

require("nvim-dap-virtual-text").setup({ virt_text_pos = "eol" })

ui.setup({
    icons = { expanded = "▾", collapsed = "▸", current_frame = "▸" },
    layouts = {
        {
            elements = { { id = "scopes", size = 0.25 }, "breakpoints", "stacks", "watches" },
            size = 40,
            position = "left",
        },
        { elements = { "repl", "console" }, size = 0.25, position = "bottom" },
    },
    controls = { icons = { run_last = "↻", terminate = "□" } },
    floating = { border = "single" },
})

dap.listeners.after.event_initialized.dapui_config = function() ui.open() end
dap.listeners.before.event_terminated.dapui_config = function() ui.close() end
dap.listeners.before.event_exited.dapui_config = function() ui.close() end

local sign = vim.fn.sign_define
sign("DapBreakpoint", { text = "𖢥", texthl = "DapBreakpoint" })
sign("DapBreakpointCondition", { text = "𖢥?", texthl = "DapBreakpoint" })
sign("DapBreakpointRejected", { text = "𖢥✖", texthl = "DapBreakpoint" })
sign("DapLogPoint", { text = "⌕", texthl = "DapLogPoint" })
sign("DapStopped", { text = "►", texthl = "DapStopped" })

-- keys --------------------------------------------------------------------

local function with_args(config)
    local args = type(config.args) == "function" and (config.args() or {}) or config.args or {}
    local text = type(args) == "table" and table.concat(args, " ") or args
    config = vim.deepcopy(config)
    config.args = function() return require("dap.utils").splitstr(vim.fn.expand(vim.fn.input("Run with args: ", text))) end
    return config
end

local map = vim.keymap.set
map(
    "n",
    "<leader>dB",
    function() dap.set_breakpoint(vim.fn.input("Breakpoint condition: ")) end,
    { desc = "Breakpoint Condition" }
)
map("n", "<leader>db", dap.toggle_breakpoint, { desc = "Toggle Breakpoint" })
map("n", "<leader>dc", dap.continue, { desc = "Run/Continue" })
map("n", "<leader>da", function() dap.continue({ before = with_args }) end, { desc = "Run with Args" })
map("n", "<leader>dC", dap.run_to_cursor, { desc = "Run to Cursor" })
map("n", "<leader>dg", dap.goto_, { desc = "Go to Line (No Execute)" })
map("n", "<leader>di", dap.step_into, { desc = "Step Into" })
map("n", "<leader>dj", dap.down, { desc = "Down" })
map("n", "<leader>dk", dap.up, { desc = "Up" })
map("n", "<leader>dl", dap.run_last, { desc = "Run Last" })
map("n", "<leader>do", dap.step_out, { desc = "Step Out" })
map("n", "<leader>dO", dap.step_over, { desc = "Step Over" })
map("n", "<leader>dP", dap.pause, { desc = "Pause" })
map("n", "<leader>dr", dap.repl.toggle, { desc = "Toggle REPL" })
map("n", "<leader>ds", dap.session, { desc = "Session" })
map("n", "<leader>dt", dap.terminate, { desc = "Terminate" })
map("n", "<leader>dw", function() require("dap.ui.widgets").hover() end, { desc = "Widgets" })
map("n", "<leader>du", function() ui.toggle({}) end, { desc = "Dap UI" })
map({ "n", "x" }, "<leader>de", function() ui.eval() end, { desc = "Eval" })
