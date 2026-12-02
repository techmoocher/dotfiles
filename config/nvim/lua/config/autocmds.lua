local group = vim.api.nvim_create_augroup("UserConfig", { clear = true })

-- Python indentation workaround.
-- Python uses Vim's python#GetIndent (runtime indent/python.vim), which reads
-- syntax IDs to skip strings and comments. vim.treesitter.start() (see
-- plugins/treesitter.lua) turns regex syntax off, so re-enable it afterwards.
-- Scheduled because the Treesitter FileType autocmd runs after this one.
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = "python",
  desc = "Keep regex syntax on for python#GetIndent under Treesitter",
  callback = function(ev)
    vim.schedule(function()
      if vim.api.nvim_buf_is_valid(ev.buf) then
        vim.bo[ev.buf].syntax = "ON"
      end
    end)
  end,
})

require("config.buffers").setup()
