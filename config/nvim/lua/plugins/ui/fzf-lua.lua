-- fzf-lua
-- Fuzzy file navigation and content searching.

return {
  "ibhagwan/fzf-lua",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  cmd = "FzfLua",

  keys = {
    { "<leader>ff", "<cmd>FzfLua files<CR>", desc = "Find files" },
    { "<leader>fg", "<cmd>FzfLua live_grep<CR>", desc = "Search files" },
    { "<leader>fb", "<cmd>FzfLua buffers<CR>", desc = "Find buffers" },
    { "<leader>fr", "<cmd>FzfLua oldfiles<CR>", desc = "Recent files" },
    { "<leader>fw", "<cmd>FzfLua grep_cword<CR>", desc = "Search word" },
    { "<leader>fl", "<cmd>FzfLua blines<CR>", desc = "Search buffer lines" },
    { "<leader>fs", "<cmd>FzfLua resume<CR>", desc = "Resume search" },
  },

  opts = function()
    local actions = require("fzf-lua.actions")

    -- Single selections go through config.buffers first (5-file LRU limit);
    -- multiple selections go to the quickfix list instead of opening every file.
    local function managed(action)
      return function(selected, opts)
        if #selected > 1 then
          return actions.file_sel_to_qf(selected, opts)
        end
        local entry = require("fzf-lua.path").entry_to_file(selected[1], opts)
        local file = entry.bufnr and vim.api.nvim_buf_get_name(entry.bufnr) or entry.bufname or entry.path
        if file and file ~= "" then
          file = vim.fn.expand(file)
          if not vim.startswith(file, "/") then
            file = vim.fs.joinpath(opts.cwd or vim.uv.cwd(), file)
          end
          if not require("config.buffers").prepare(file) then
            return
          end
        end
        return action(selected, opts)
      end
    end

    return {
      winopts = {
        height = 0.80,
        width = 0.90,
        border = "rounded",
      },
      fzf_colors = true,
      -- Lets files closed by the 5-file limit be reopened from Recent in the same session.
      oldfiles = {
        include_current_session = true,
      },
      actions = {
        files = {
          true, -- keep the other default bindings (alt-q, alt-i, alt-h, ...)
          ["enter"] = managed(actions.file_edit),
          ["ctrl-s"] = managed(actions.file_split),
          ["ctrl-v"] = managed(actions.file_vsplit),
          ["ctrl-t"] = managed(actions.file_tabedit),
        },
      },
    }
  end,
}
