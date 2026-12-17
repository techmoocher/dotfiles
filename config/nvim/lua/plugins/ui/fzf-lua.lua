-- fzf-lua
-- Fuzzy file navigation and content searching.

return {
  "ibhagwan/fzf-lua",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  cmd = "FzfLua",

  keys = {
    { "<C-p>", "<cmd>FzfLua files<CR>", desc = "Find files" },
    {
      "<leader><Tab>",
      function()
        local buffers = require("config.buffers")
        local from_file = buffers.is_open(vim.api.nvim_get_current_buf())
        require("fzf-lua").buffers({
          previewer = false,
          winopts = { height = 0.45, width = 0.65 },
          -- Open files only: no terminals, explorer, help, quickfix or empty placeholders.
          filter = buffers.is_open,
          -- The first line is reserved for the current buffer; if that isn't a
          -- file, the first file would take its place and be unselectable.
          fzf_opts = not from_file and { ["--header-lines"] = false } or nil,
        })
      end,
      desc = "Switch file",
    },
    { "<leader>ff", "<cmd>FzfLua files<CR>", desc = "Find files" },
    { "<leader>fg", "<cmd>FzfLua live_grep<CR>", desc = "Search files" },
    { "<leader>fb", "<cmd>FzfLua buffers<CR>", desc = "Find buffers" },
    { "<leader>fr", "<cmd>FzfLua oldfiles<CR>", desc = "Recent files" },
    { "<leader>fw", "<cmd>FzfLua grep_cword<CR>", desc = "Search word" },
    { "<leader>fl", "<cmd>FzfLua blines<CR>", desc = "Search buffer lines" },
    { "<leader>fs", "<cmd>FzfLua resume<CR>", desc = "Resume search" },
  },

  opts = {
    winopts = {
      height = 0.80,
      width = 0.90,
      border = "rounded",
    },
    fzf_colors = true,
    oldfiles = {
      include_current_session = true,
    },
  },
}
