-- nvim-autopairs
-- Automatic bracket and quote pairing.

return {
  "windwp/nvim-autopairs",
  event = "InsertEnter",
  opts = {
    enabled = function(bufnr)
      return vim.bo[bufnr].buftype == ""
    end,

    disable_in_visualblock = true,
  },
}
