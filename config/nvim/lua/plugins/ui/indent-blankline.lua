-- indent-blankline
-- Indentation guides with Treesitter scope.

-- Files larger than this get no guides
local max_filesize = 512 * 1024

return {
  "lukas-reineke/indent-blankline.nvim",
  main = "ibl",
  event = { "BufReadPost", "BufNewFile" },
  opts = {
    indent = {
      char = "│",
      tab_char = "│",
    },
    scope = {
      show_start = false,
      show_end = false,
    },
    exclude = {
      filetypes = { "markdown" }, -- let render-markdown.nvim handles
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
