-- Sign and number column: one sign, then "<line> ▏<distance>".
local pack = require("pack")

pack.add({ "https://github.com/luukvbaal/statuscol.nvim" })

local function numbers()
    if vim.v.relnum == 0 then
        return ("%3d ▏ ←   "):format(vim.v.lnum)
    end
    return ("%3d ▏%2d  "):format(vim.v.lnum, vim.v.relnum)
end

-- Drawn in the windows that show line numbers.
local function shown(args) return vim.wo[args.win].number end

require("statuscol").setup({
    setopt = true,
    segments = {
        -- left margin
        { text = { "  " }, condition = { shown } },
        { sign = { namespace = { ".*" }, name = { ".*" }, auto = true }, condition = { shown } },
        { text = { numbers }, condition = { shown }, click = "v:lua.ScLa" },
    },
})
