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

    -- File-opening keys go through config.buffers first (5-file LRU limit).
    on_attach = function(bufnr)
      local api = require("nvim-tree.api")
      api.config.mappings.default_on_attach(bufnr)

      local function managed(open)
        return function()
          local node = api.tree.get_node_under_cursor()
          if node and not node.nodes and not require("config.buffers").prepare(node.absolute_path) then
            return
          end
          open()
        end
      end

      for key, open in pairs({
        ["<CR>"] = api.node.open.edit,
        ["o"] = api.node.open.edit,
        ["<2-LeftMouse>"] = api.node.open.edit,
        ["O"] = api.node.open.no_window_picker,
        ["<C-e>"] = api.node.open.replace_tree_buffer,
        ["<C-v>"] = api.node.open.vertical,
        ["<C-x>"] = api.node.open.horizontal,
        ["<C-t>"] = api.node.open.tab,
        ["<Tab>"] = api.node.open.preview,
      }) do
        vim.keymap.set("n", key, managed(open), { buffer = bufnr, nowait = true, desc = "nvim-tree: Open (managed)" })
      end
    end,
  },
}
