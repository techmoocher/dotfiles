return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",

    config = function()
      local group = vim.api.nvim_create_augroup(
        "UserTreesitter",
        { clear = true }
      )

      vim.api.nvim_create_autocmd("FileType", {
        group = group,

        callback = function(args)
          local buf = args.buf

          if vim.bo[buf].buftype ~= "" then
            return
          end

          local filename = vim.api.nvim_buf_get_name(buf)
          if filename ~= "" then
            local stats = vim.uv.fs_stat(filename)
            if stats and stats.size > 512 * 1024 then
              return
            end
          end

          pcall(vim.treesitter.start, buf)
        end,
      })
    end,
  },
}
