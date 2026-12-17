-- buffers
-- File buffers: five visible tab slots, navigation and safe closing.

local M = {}

M.max = 5

local tick = 0
local last_used = {}
local slots = {}
-- Set while this module switches buffers itself (revealing, restoring), which
-- fires BufEnter but must not count as using the file.
local internal = false

local function set_buf(win, buf)
  internal = true
  pcall(vim.api.nvim_win_set_buf, win, buf)
  internal = false
end

local function is_placeholder(buf)
  return vim.api.nvim_buf_get_name(buf) == ""
    and not vim.bo[buf].modified
    and vim.api.nvim_buf_line_count(buf) == 1
    and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
end

function M.is_file_buf(buf)
  return vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buflisted and vim.bo[buf].buftype == ""
end

-- An empty, unnamed, unmodified buffer is a placeholder, not an open file;
-- a modified one always counts.
function M.is_open(buf)
  return M.is_file_buf(buf) and not is_placeholder(buf)
end

-- All open files, in creation order.
function M.list()
  local bufs = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if M.is_open(buf) then
      bufs[#bufs + 1] = buf
    end
  end
  return bufs
end

-- Most recently used first; never-entered files (e.g. startup arguments) in creation order.
local function by_recency(a, b)
  local ta, tb = last_used[a] or 0, last_used[b] or 0
  if ta ~= tb then
    return ta > tb
  end
  return a < b
end

-- Visible tabs: up to M.max files in fixed positions, plus the number of open
-- files without a tab. A closed file's slot goes to the most recently used
-- hidden file, so the other numbers don't move.
function M.slots()
  local list = M.list()
  local open, kept, hidden, free = {}, {}, {}, M.max
  for _, buf in ipairs(list) do
    open[buf] = true
  end
  for _, buf in ipairs(slots) do
    if open[buf] then
      kept[buf], free = true, free - 1
    end
  end
  for _, buf in ipairs(list) do
    if not kept[buf] then
      hidden[#hidden + 1] = buf
    end
  end
  if free > 0 then
    table.sort(hidden, by_recency)
  end

  local result = {}
  for _, buf in ipairs(slots) do
    if open[buf] then
      result[#result + 1] = buf
    elseif #hidden > 0 then
      result[#result + 1] = table.remove(hidden, 1)
    end
  end
  while #result < M.max and #hidden > 0 do
    result[#result + 1] = table.remove(hidden, 1)
  end
  slots = result
  return slots, #list - #slots
end

-- A file without a tab replaces the least recently used visible one.
local function take_slot(buf)
  local visible = M.slots()
  if vim.tbl_contains(visible, buf) or is_placeholder(buf) then
    return
  end
  if #visible < M.max then
    visible[#visible + 1] = buf
    return
  end
  local oldest = 1
  for i, b in ipairs(visible) do
    if (last_used[b] or 0) < (last_used[visible[oldest]] or 0) then
      oldest = i
    end
  end
  visible[oldest] = buf
end

local function is_editor_win(win)
  local buf = vim.api.nvim_win_get_buf(win)
  return vim.api.nvim_win_get_config(win).relative == "" and vim.bo[buf].buftype == ""
end

-- Window that file actions target: the current one if it's an editor window,
-- otherwise (e.g. focus in NvimTree) the previous or first editor window.
function M.editor_win()
  local cur = vim.api.nvim_get_current_win()
  if is_editor_win(cur) then
    return cur
  end
  local prev = vim.fn.win_getid(vim.fn.winnr("#"))
  if prev ~= 0 and is_editor_win(prev) then
    return prev
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if is_editor_win(win) then
      return win
    end
  end
end

-- The file in the editor window, so the highlighted tab and closing follow it
-- even while focus is in NvimTree or another non-file window.
function M.current()
  local win = M.editor_win()
  local buf = win and vim.api.nvim_win_get_buf(win)
  if buf and M.is_file_buf(buf) then
    return buf
  end
end

local function show(buf)
  local win = M.editor_win()
  if not win then
    vim.cmd("botright vsplit")
    win = vim.api.nvim_get_current_win()
  end
  vim.api.nvim_set_current_win(win)
  vim.api.nvim_win_set_buf(win, buf)
end

function M.goto(slot)
  local buf = M.slots()[slot]
  if buf then
    show(buf)
  end
end

-- Cycles through all open files, including ones without a visible tab.
function M.cycle(step)
  local bufs = M.list()
  if #bufs == 0 then
    return
  end
  local pos, current = 1, M.current()
  for i, buf in ipairs(bufs) do
    if buf == current then
      pos = i
    end
  end
  show(bufs[(pos - 1 + step) % #bufs + 1])
end

local function display_name(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  return name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~:.")
end

local function save(buf)
  local ok = pcall(vim.api.nvim_buf_call, buf, function()
    if vim.api.nvim_buf_get_name(buf) == "" then
      local path = vim.fn.input("Save as: ", "", "file")
      if path == "" then
        return
      end
      vim.cmd("silent saveas " .. vim.fn.fnameescape(path))
    else
      vim.cmd("silent write")
    end
  end)
  return ok and not vim.bo[buf].modified
end

-- Shows a modified buffer and asks what to do with it. Returns "save", "discard" or nil (cancel).
local function resolve_modified(buf)
  local win = M.editor_win()
  local prev_buf = win and vim.api.nvim_win_get_buf(win)
  local prev_cursor = win and vim.api.nvim_win_get_cursor(win)
  if win then
    set_buf(win, buf)
    vim.cmd.redraw()
  end
  local choice = vim.fn.confirm(
    ("%s has unsaved changes. Close it?"):format(display_name(buf)),
    "&Save and close\n&Discard and close\n&Cancel",
    3,
    "Question"
  )
  local result
  if choice == 1 then
    local saved = save(buf)
    vim.cmd.redraw() -- clear the dialog so the notice below doesn't cause a hit-enter prompt
    if saved then
      result = "save"
    else
      vim.notify("Not saved; nothing was closed.", vim.log.levels.WARN)
    end
  elseif choice == 2 then
    result = "discard"
  end
  if not result and win and vim.api.nvim_buf_is_valid(prev_buf) then
    set_buf(win, prev_buf)
    pcall(vim.api.nvim_win_set_cursor, win, prev_cursor)
  end
  return result
end

-- Closes a file without closing any window: windows showing it switch to the
-- most recently used other file, or to an empty buffer.
function M.close(buf)
  buf = buf or M.current()
  if not buf then
    return
  end
  local force = false
  if vim.bo[buf].modified then
    local action = resolve_modified(buf)
    if not action then
      return
    end
    force = action == "discard"
  end
  local alt
  for _, b in ipairs(M.list()) do
    if b ~= buf and (not alt or by_recency(b, alt)) then
      alt = b
    end
  end
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    set_buf(win, alt or vim.api.nvim_create_buf(true, false))
  end
  vim.cmd((force and "bdelete! " or "bdelete ") .. buf)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("UserBuffers", { clear = true })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function(args)
      if not internal and M.is_file_buf(args.buf) then
        tick = tick + 1
        last_used[args.buf] = tick
        take_slot(args.buf)
      end
    end,
  })
  -- A new unnamed buffer becomes a file, and takes a tab, once it has changes.
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    group = group,
    callback = function(args)
      if vim.api.nvim_buf_get_name(args.buf) == "" and not vim.tbl_contains(slots, args.buf) and M.is_open(args.buf) then
        tick = tick + 1
        last_used[args.buf] = tick
        take_slot(args.buf)
      end
    end,
  })
end

return M
