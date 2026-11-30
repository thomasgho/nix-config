-- CMake: configure, build and run targets, in directories with a CMakeLists.txt.
local pack = require("pack")

local function load()
    if vim.fn.filereadable(vim.uv.cwd() .. "/CMakeLists.txt") == 0 then
        return false
    end
    pack.add({
        "https://github.com/nvim-lua/plenary.nvim",
        "https://github.com/Civitasv/cmake-tools.nvim",
    })
    require("cmake-tools").setup({})
    return true
end

if not load() then
    vim.api.nvim_create_autocmd("DirChanged", {
        group = vim.api.nvim_create_augroup("cmake", { clear = true }),
        -- returning true removes the autocommand
        callback = load,
    })
end
