-- nvim-tree
-- Persistent file explorer sidebar.

return {
  "nvim-tree/nvim-tree.lua",
  dependencies = { "nvim-tree/nvim-web-devicons" },

  cmd = {
    "NvimTreeToggle",
    "NvimTreeFindFile",
    "NvimTreeFocus",
  },

  keys = {
    { "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "Toggle file explorer" },
    { "<leader>E", "<cmd>NvimTreeFindFile<CR>", desc = "Reveal current file" },
  },

  opts = {
    -- Lazy-loaded on demand, so netrw keeps handling `nvim .` and directory buffers.
    hijack_netrw = false,
    hijack_directories = {
      enable = false,
    },

    renderer = {
      indent_markers = {
        enable = true,
      },
    },

    update_focused_file = {
      enable = true,
    },

    filters = {
      custom = { "^\\.git$" },
    },
  },
}
