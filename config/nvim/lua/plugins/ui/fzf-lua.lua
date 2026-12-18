-- fzf-lua
-- Fuzzy file navigation, content searching, command palette and file comparison.

local warn = vim.log.levels.WARN

-- Picks a file and diffs it against the editor window's file in a vertical split.
local function compare()
  local buffers = require("config.buffers")
  local win = buffers.editor_win()
  local buf = win and vim.api.nvim_win_get_buf(win)
  if not buf or not buffers.is_open(buf) then
    return vim.notify("No file to compare.", warn)
  end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.wo[w].diff then
      return vim.notify("Already comparing; end it with :diffoff! first.", warn)
    end
  end
  require("fzf-lua").files({
    winopts = { title = " Compare with " },
    fzf_opts = { ["--no-multi"] = true },
    actions = {
      enter = function(selected, opts)
        local entry = selected[1] and require("fzf-lua").path.entry_to_file(selected[1], opts)
        local path = entry and vim.fn.fnamemodify(entry.path, ":p")
        if not path or vim.fn.filereadable(path) == 0 or not vim.api.nvim_win_is_valid(win) then
          return vim.notify("Nothing to compare.", warn)
        end
        if vim.fn.resolve(path) == vim.fn.resolve(vim.api.nvim_buf_get_name(buf)) then
          return vim.notify("Can't compare a file with itself.", warn)
        end
        vim.api.nvim_set_current_win(win)
        -- An already-open buffer is reused, so unsaved changes are compared.
        local ok, err = pcall(vim.cmd, "vsplit " .. vim.fn.fnameescape(path))
        if not ok then
          return vim.notify(err, vim.log.levels.ERROR)
        end
        vim.cmd("diffthis")
        vim.api.nvim_win_call(win, vim.cmd.diffthis)
      end,
    },
  })
end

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
    { "<leader>fc", "<cmd>FzfLua commands<CR>", desc = "Command palette" },
    { "<leader>fd", compare, desc = "Compare with file" },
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
    commands = {
      winopts = { preview = { hidden = true } },
    },
  },
}
