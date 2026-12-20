-- matchparen
-- Lets brackets inside strings and comments match each other under Treesitter.

-- Built-in matchparen skips brackets in strings and comments, and with regex
-- syntax stops skipping when the bracket itself is in one. Its Treesitter branch
-- lacks that step, so do it here; with syntax_on unset it skips nothing.
-- Upstream fix: https://github.com/neovim/neovim/pull/42478
local ok, matchparen = pcall(require, "nvim.matchparen")
if not ok or type(matchparen.highlight_matching_pair) ~= "function" then
  return
end
local highlight = matchparen.highlight_matching_pair
local skip = { "string", "character", "singlequote", "escape", "symbol", "comment" }

-- 0-based position of the bracket matchparen uses: under the cursor, or before
-- it in Insert mode. Nil when the cursor isn't on a 'matchpairs' character.
local function bracket_pos(win, buf)
  local row, col = unpack(vim.api.nvim_win_get_cursor(win))
  local text = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
  local pairs = vim.split(vim.bo[buf].matchpairs, "[:,]", { trimempty = true })
  if col < #text and vim.tbl_contains(pairs, text:sub(col + 1, col + 1 + vim.str_utf_end(text, col + 1))) then
    return row - 1, col
  end
  local mode = vim.api.nvim_get_mode().mode
  if col > 0 and (mode == "i" or mode == "R") then
    local start = col + vim.str_utf_start(text, col)
    if vim.tbl_contains(pairs, text:sub(start, col)) then
      return row - 1, start - 1
    end
  end
end

local function in_skipped(buf, row, col)
  for _, capture in ipairs(vim.treesitter.get_captures(buf, { row, col })) do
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
  if vim.g.syntax_on ~= nil and vim.b[buf].ts_highlight ~= nil then
    local row, col = bracket_pos(win, buf)
    if row and in_skipped(buf, row, col) then
      local syntax_on = vim.g.syntax_on
      vim.g.syntax_on = nil
      local done, err = pcall(highlight, win)
      vim.g.syntax_on = syntax_on
      if not done then
        error(err)
      end
      return
    end
  end
  return highlight(win)
end
