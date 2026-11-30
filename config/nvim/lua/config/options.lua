local g = vim.g
local opt = vim.opt


--- ### APPEARANCE ### ---
opt.termguicolors = true
opt.wrap = false
opt.signcolumn = "yes:2"
opt.scrolloff = 8
opt.number = true
opt.relativenumber = true
opt.cursorline = true
-- Line-number colors are owned by colors/cherryblossom.lua.

--- ### INDENTATION ### ---
-- Global defaults. Neovim's runtime ftplugins may override per language
-- (e.g. Go uses tabs, per gofmt); use after/ftplugin/<ft>.lua to override those.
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
-- 'writebackup' stays on (default): a temporary backup protects the file if a
-- write fails. "yes" copies to the backup and overwrites in place, so the
-- file keeps its inode (file watchers, hard links, bind mounts).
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
-- No remote plugins are used. Disabling the providers skips the slow host
-- probes (the python3 one cost ~190 ms when opening Python files) and their
-- :checkhealth warnings.
g.loaded_python3_provider = 0
g.loaded_node_provider = 0
g.loaded_perl_provider = 0
g.loaded_ruby_provider = 0
