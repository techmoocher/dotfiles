-- buffers
-- Ordinary file buffers: tab order, navigation, safe closing and LRU replacement.

local M = {}

M.max = 5

local tick = 0
local last_used = {}
local last_buf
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

-- Tab order: ordinary listed buffers by creation order. An empty, unnamed,
-- unmodified buffer is a placeholder and gets no tab; a modified one always does.
function M.list()
  local bufs = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if M.is_file_buf(buf) and not is_placeholder(buf) then
      bufs[#bufs + 1] = buf
    end
  end
  return bufs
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

-- The highlighted tab stays on the last file even while focus is elsewhere.
function M.current()
  local buf = vim.api.nvim_get_current_buf()
  if M.is_file_buf(buf) then
    return buf
  end
  if last_buf and M.is_file_buf(last_buf) then
    return last_buf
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

function M.goto(index)
  local buf = M.list()[index]
  if buf then
    show(buf)
  end
end

function M.cycle(step)
  local bufs = M.list()
  if #bufs == 0 then
    return
  end
  local pos = 1
  for i, buf in ipairs(bufs) do
    if buf == M.current() then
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
local function resolve_modified(buf, reason)
  local win = M.editor_win()
  local prev_buf = win and vim.api.nvim_win_get_buf(win)
  local prev_cursor = win and vim.api.nvim_win_get_cursor(win)
  if win then
    set_buf(win, buf)
    vim.cmd.redraw()
  end
  local choice = vim.fn.confirm(
    ("%s has unsaved changes. %s"):format(display_name(buf), reason),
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

-- Removes a buffer without closing any window: windows showing it switch to
-- the most recently used other file, or to an empty buffer.
local function remove(buf, force)
  local alt
  for _, b in ipairs(M.list()) do
    if b ~= buf and (not alt or (last_used[b] or 0) > (last_used[alt] or 0)) then
      alt = b
    end
  end
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    set_buf(win, alt or vim.api.nvim_create_buf(true, false))
  end
  vim.cmd((force and "bdelete! " or "bdelete ") .. buf)
end

function M.close(buf)
  buf = buf or M.current()
  if not buf then
    return
  end
  local force = false
  if vim.bo[buf].modified then
    local action = resolve_modified(buf, "Close it?")
    if not action then
      return
    end
    force = action == "discard"
  end
  remove(buf, force)
end

local function find_loaded(path)
  local real = vim.uv.fs_realpath(path) or vim.fn.fnamemodify(path, ":p")
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if name ~= "" and vim.bo[buf].buflisted and (vim.uv.fs_realpath(name) or name) == real then
      return buf
    end
  end
end

-- Called before a managed open (NvimTree, fzf-lua). Makes room by closing the
-- least recently used file when 5 are open. Returns false if the open must not happen.
function M.prepare(path)
  path = vim.fn.fnamemodify(path, ":p")
  if vim.fn.isdirectory(path) == 1 or find_loaded(path) then
    return true
  end
  if vim.uv.fs_stat(path) and not vim.uv.fs_access(path, "R") then
    vim.notify("Cannot read " .. vim.fn.fnamemodify(path, ":~:."), vim.log.levels.ERROR)
    return false
  end

  local origin = vim.api.nvim_get_current_win()
  local target = M.editor_win()
  -- Normally one pass; more only if unmanaged opens (e.g. :edit) went past the limit.
  while #M.list() >= M.max do
    -- Files shown in a window other than the target editor window are protected.
    local victim
    for _, buf in ipairs(M.list()) do
      local protected = false
      for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        if win ~= target then
          protected = true
        end
      end
      if not protected and (not victim or (last_used[buf] or 0) < (last_used[victim] or 0)) then
        victim = buf
      end
    end
    if not victim then
      vim.notify(("All %d files are visible in other windows; close one first."):format(M.max), vim.log.levels.WARN)
      return false
    end

    local force = false
    if vim.bo[victim].modified then
      local action = resolve_modified(victim, ("Opening %s closes it."):format(vim.fn.fnamemodify(path, ":t")))
      if not action then
        pcall(vim.api.nvim_set_current_win, origin)
        return false
      end
      force = action == "discard"
    end
    remove(victim, force)
  end
  pcall(vim.api.nvim_set_current_win, origin)
  return true
end

function M.setup()
  vim.api.nvim_create_autocmd("BufEnter", {
    group = vim.api.nvim_create_augroup("UserBuffers", { clear = true }),
    callback = function(args)
      if not internal and M.is_file_buf(args.buf) then
        tick = tick + 1
        last_used[args.buf] = tick
        last_buf = args.buf
      end
    end,
  })
end

return M
