-- tabline
-- File-buffer tabs drawn from config.buffers (native 'tabline', no plugin).

local buffers = require("config.buffers")

local M = {}

local max_label = 18
local min_label = 4

local function width(s)
  return vim.fn.strdisplaywidth(s)
end

-- "configuration_manager.py" -> "configuration...py" (by display width, keeps the extension)
local function truncate(name, max)
  if width(name) <= max then
    return name
  end
  local ext = name:match("^.+%.([^./]+)$") or ""
  if width(ext) > math.floor(max / 3) then
    ext = ""
  end
  local room = max - 3 - width(ext)
  local head, used = "", 0
  for _, ch in ipairs(vim.fn.split(name, "\\zs")) do
    local w = width(ch)
    if used + w > room then
      break
    end
    head, used = head .. ch, used + w
  end
  return head .. "..." .. ext
end

-- Basenames, with just enough parent directories to tell duplicates apart.
local function labels(bufs)
  local parts, depth = {}, {}
  for _, buf in ipairs(bufs) do
    local name = vim.api.nvim_buf_get_name(buf)
    parts[buf] = name == "" and { "[No Name]" } or vim.split(vim.fn.fnamemodify(name, ":~:."), "/", { trimempty = true })
    depth[buf] = 1
  end
  local function label(buf)
    local p = parts[buf]
    return table.concat(p, "/", math.max(1, #p - depth[buf] + 1))
  end
  for _ = 1, 10 do
    local seen, clash = {}, false
    for _, buf in ipairs(bufs) do
      local l = label(buf)
      seen[l] = seen[l] or {}
      table.insert(seen[l], buf)
    end
    for _, group in pairs(seen) do
      if #group > 1 then
        for _, buf in ipairs(group) do
          if depth[buf] < #parts[buf] then
            depth[buf] = depth[buf] + 1
            clash = true
          end
        end
      end
    end
    if not clash then
      break
    end
  end
  local out = {}
  for _, buf in ipairs(bufs) do
    out[buf] = label(buf)
  end
  return out
end

function M.render()
  local bufs = buffers.slots()
  local hidden = buffers.hidden_count()
  local more = hidden > 0 and (" +%d "):format(hidden) or ""
  local current = buffers.current()
  local names = labels(bufs)
  -- Each tab is " N label ● " = label + number + 5 columns; shrink labels to fit all tabs.
  local overhead = #more
  for i in ipairs(bufs) do
    overhead = overhead + #tostring(i) + 5
  end
  local fit = #bufs > 0 and math.floor((vim.o.columns - overhead) / #bufs) or max_label
  local limit = math.max(min_label, math.min(max_label, fit))

  local s = {}
  for i, buf in ipairs(bufs) do
    local hl = buf == current and "%#TabLineSel#" or "%#TabLine#"
    local mark = vim.bo[buf].modified and " ●" or "  "
    local label = truncate(names[buf], limit):gsub("%%", "%%%%")
    s[#s + 1] = ("%s%%%d@v:lua.require'config.tabline'.click@ %d %s%s %%T"):format(hl, buf, i, label, mark)
  end
  return table.concat(s) .. "%#TabLineFill#" .. more
end

function M.click(buf, _, button)
  if button == "l" and vim.api.nvim_buf_is_valid(buf) then
    for i, b in ipairs(buffers.slots()) do
      if b == buf then
        buffers.goto(i)
      end
    end
  end
end

return M
