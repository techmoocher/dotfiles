-- matchparen
-- Lets brackets inside strings and comments match each other under Treesitter.

-- Built-in matchparen skips brackets in strings and comments, and with regex
-- syntax stops skipping when the bracket itself is in one. Its Treesitter branch
-- lacks that step, so do it here; with syntax_on unset it skips nothing.
local ok, matchparen = pcall(require, "nvim.matchparen")
if not ok then
  return
end
local highlight = matchparen.highlight_matching_pair
local skip = { "string", "character", "singlequote", "escape", "symbol", "comment" }

-- The bracket matchparen uses: under the cursor, or before it in Insert mode.
local function bracket_pos(win, buf)
  local row, col = unpack(vim.api.nvim_win_get_cursor(win))
  local mode = vim.api.nvim_get_mode().mode
  if col > 0 and (mode == "i" or mode == "R") then
    local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
    local pairs = vim.split(vim.bo[buf].matchpairs, "[:,]", { trimempty = true })
    if not vim.tbl_contains(pairs, line:sub(col + 1, col + 1)) then
      col = col - 1
    end
  end
  return row - 1, col
end

local function in_skipped(win, buf)
  local row, col = bracket_pos(win, buf)
  for _, capture in ipairs(vim.treesitter.get_captures_at_pos(buf, row, col)) do
    for _, name in ipairs(skip) do
      if capture.capture:find(name, 1, true) then
        return true
      end
    end
  end
  return false
end

function matchparen.highlight_matching_pair(win)
  win = win or vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  if vim.g.syntax_on == nil or vim.b[buf].ts_highlight == nil or not in_skipped(win, buf) then
    return highlight(win)
  end
  local syntax_on = vim.g.syntax_on
  vim.g.syntax_on = nil
  local done, err = pcall(highlight, win)
  vim.g.syntax_on = syntax_on
  if not done then
    error(err)
  end
end
