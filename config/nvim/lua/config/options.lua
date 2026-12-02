local g = vim.g
local opt = vim.opt


--- ### APPEARANCE ### ---
opt.termguicolors = true
opt.wrap = false
opt.signcolumn = "yes:2"
opt.showtabline = 2
opt.tabline = "%!v:lua.require'config.tabline'.render()"
opt.scrolloff = 8
opt.number = true
opt.relativenumber = true
opt.cursorline = true

--- ### INDENTATION ### ---
opt.expandtab = true
opt.shiftwidth = 4
opt.tabstop = 4
opt.softtabstop = 4

opt.autoindent = true
opt.backspace = { "indent", "eol", "start" }

--- ### WHITESPACES ### ---
opt.list = true
opt.listchars = {
  trail = "·",
  nbsp = "◇",
  tab = "→ ",
  extends = "▸",
  precedes = "◂"
}

--- ### EDIT EXPERIENCE ### ---
opt.clipboard = "unnamedplus"
opt.history = 1000
opt.undofile = true

opt.ignorecase = true
opt.smartcase = true

opt.splitkeep = "screen"
opt.splitright = true
opt.splitbelow = true

opt.swapfile = true
opt.backup = false
opt.backupcopy = "yes"
opt.autoread = true

opt.smoothscroll = true

opt.inccommand = "split"
opt.confirm = true

--- ### PERFORMANCE ### ---
opt.diffopt:append("linematch:60")

opt.timeoutlen = 500
opt.updatetime = 200

--- ### LEADER KEYS ### ---
g.mapleader = " "
g.maplocalleader = " "

--- ### PROVIDERS ### ---
g.loaded_python3_provider = 0
g.loaded_node_provider = 0
g.loaded_perl_provider = 0
g.loaded_ruby_provider = 0
