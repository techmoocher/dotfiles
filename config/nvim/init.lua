require("config.options")
require("config.keymaps")
require("config.autocmds")

-- Apply the theme before lazy.nvim so plugins that read highlights at setup
-- (e.g. lualine's "auto" theme) see Cherry Blossom colors.
vim.cmd.colorscheme("cherryblossom")

require("config.lazy")
