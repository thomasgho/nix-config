vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.markdown_recommended_style = 0

-- no plugin runs in a remote-plugin host
for _, host in ipairs({ "python3", "ruby", "node", "perl" }) do
    vim.g["loaded_" .. host .. "_provider"] = 0
end

local o = vim.opt

-- colours are terminal palette slots, so the terminal's theme applies
o.termguicolors = false

o.autowrite = true
-- empty over SSH: neovim then copies through the terminal on "+y
o.clipboard = vim.env.SSH_CONNECTION and "" or "unnamedplus"
o.completeopt = "menu,menuone,noselect"
o.conceallevel = 2
o.confirm = true
o.cursorline = true
o.expandtab = true
o.fillchars = { foldopen = "\u{f47c}", foldclose = "\u{f460}", fold = " ", foldsep = " ", diff = "╱", eob = " " }
o.foldlevel = 99
o.foldmethod = "indent"
o.foldtext = ""
o.formatoptions = "jcroqlnt"
o.grepformat = "%f:%l:%c:%m"
o.grepprg = "rg --vimgrep"
o.ignorecase = true
o.jumpoptions = "view"
o.laststatus = 3
o.linebreak = true
o.list = true
o.mouse = "a"
o.number = true
o.pumheight = 10
o.relativenumber = true
o.ruler = false
o.scrolloff = 12
o.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "help", "globals", "skiprtp", "folds" }
o.shiftround = true
o.shiftwidth = 2
o.shortmess:append({ W = true, I = true, c = true, C = true })
o.showmode = false
o.sidescrolloff = 12
o.signcolumn = "yes"
o.smartcase = true
o.smartindent = true
o.smoothscroll = true
o.splitbelow = true
o.splitkeep = "screen"
o.splitright = true
o.tabstop = 2
o.timeoutlen = 300
o.undofile = true
o.undolevels = 10000
o.updatetime = 200
o.virtualedit = "block"
o.wildmode = "longest:full,full"
o.winminwidth = 5
o.wrap = false
