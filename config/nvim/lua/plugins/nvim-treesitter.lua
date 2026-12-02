-- nvim-treesitter
-- Parser installation and Treesitter highlighting.

local parsers = { "bash", "c", "comment", "cpp", "go", "java", "python", "rust" }

-- Files larger than this keep regex syntax only.
local max_filesize = 512 * 1024

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",

    config = function()
      require("nvim-treesitter").install(parsers)

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
        desc = "Start Treesitter highlighting in normal, not-too-large buffers",
        callback = function(args)
          local buf = args.buf

          if vim.bo[buf].buftype ~= "" then
            return
          end

          local filename = vim.api.nvim_buf_get_name(buf)
          if filename ~= "" then
            local stats = vim.uv.fs_stat(filename)
            if stats and stats.size > max_filesize then
              return
            end
          end

          pcall(vim.treesitter.start, buf)
        end,
      })
    end,
  },
}
