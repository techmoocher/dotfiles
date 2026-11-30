-- Indentation guides (indent-blankline.nvim v3, Lua module "ibl").
-- Colors: IblIndent / IblScope are defined in colors/cherryblossom.lua
-- (ibl only creates them when they are undefined). Toggle with :IBLToggle.

-- Files larger than this get no guides; keep in sync with plugins/treesitter.lua.
local max_filesize = 512 * 1024 -- bytes

return {
  "lukas-reineke/indent-blankline.nvim",
  version = "v3.10.1",
  main = "ibl",
  event = { "BufReadPost", "BufNewFile" },
  opts = {
    indent = {
      char = "│",
      tab_char = "│", -- also for Go's tab indentation (instead of lcs-tab "→")
    },
    scope = {
      show_start = false,
      show_end = false,
    },
    -- Merged with ibl's defaults (help, checkhealth, gitcommit, man, ... and
    -- the terminal/nofile/quickfix/prompt buftypes, which covers the Lazy UI).
    exclude = {
      filetypes = { "markdown" }, -- render-markdown.nvim draws its own layout
    },
  },
  config = function(_, opts)
    local hooks = require("ibl.hooks")

    -- Large-file policy. ACTIVE runs on every refresh, so the file size is
    -- checked once per buffer and cached in a buffer variable.
    hooks.register(hooks.type.ACTIVE, function(bufnr)
      local small = vim.b[bufnr].ibl_small_file
      if small == nil then
        local name = vim.api.nvim_buf_get_name(bufnr)
        local stat = name ~= "" and vim.uv.fs_stat(name) or nil
        small = not (stat and stat.size > max_filesize)
        vim.b[bufnr].ibl_small_file = small
      end
      return small
    end)

    require("ibl").setup(opts)
  end,
}
