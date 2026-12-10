-- porchr-code bufferline: 맨 위 buffer 줄 (porchr#46, 플러그인 API 3).
-- 이 탭의 buffer(porchr.tabs()[1].buffers: session buffer·canvas buffer)가 둘 이상이면 목록 차례로 이름을 보이고 지금 window의 buffer를
-- 칠한다 (BufferLineSel, 나머지는 BufferLine). 대화를 보이는 window가 없어 숨은 지금 세션은 BufferLineHidden. 넘치면 지금 buffer 둘레만
-- 보이고 잘린 쪽에 ‹ ›. 누르면 그 buffer를 지금 window에 (porchr.action("buffer.select", { index })).
-- 창 이름은 "bufferline" (배치 플러그인이 가운데 칸 맨 위에 한 줄로 놓는다). buffer가 하나면 창을 닫는다
local P = porchr
local W = P.str.width

local M = {}

local function hl(name, def)
  def.default = true
  P.hl.set(name, def)
end
hl("BufferLine", { link = "Dim" })
hl("BufferLineSel", { link = "TreeCurrent", bold = true })
hl("BufferLineHidden", { link = "Dim", italic = true })
hl("BufferLineEdge", { link = "Dim" })

local buf = P.buf.create()
local win = nil

-- buffer 하나의 조각 글 (앞뒤 빈칸)
local function label(b)
  return " " .. (b.name or "?") .. " "
end

-- 줄 하나: 넘치면 지금 buffer 둘레만 (width 칸 안)
function M.line(tab, width)
  local list = tab.buffers or {}
  local items = {}
  for i, b in ipairs(list) do
    local group = "BufferLine"
    if i == tab.buffer then
      group = "BufferLineSel"
    elseif b.kind == "session" and b.id == tab.session_id and not tab.session_shown then
      group = "BufferLineHidden"
    end
    items[i] = { text = label(b), group = group, index = i }
  end
  local cur = tab.buffer or 1
  local from, to = cur, cur
  local used = items[cur] and W(items[cur].text) or 0
  -- 지금 것에서 양옆으로 넓힌다 (오른쪽 먼저)
  local grew = true
  while grew do
    grew = false
    for _, side in ipairs({ 1, -1 }) do
      local j = side == 1 and to + 1 or from - 1
      local it = items[j]
      if it then
        local need = W(it.text) + 1
        -- 잘린 쪽 표시 칸을 남긴다
        local edge = ((side == 1 and j < #items) or (side == -1 and j > 1)) and 1 or 0
        if used + need + edge <= width then
          used = used + need
          if side == 1 then to = j else from = j end
          grew = true
        end
      end
    end
  end
  local chunks = {}
  if from > 1 then chunks[#chunks + 1] = { "‹", "BufferLineEdge" } end
  for i = from, to do
    local it = items[i]
    if i > from then chunks[#chunks + 1] = { "│", "BufferLineEdge" } end
    local index = it.index
    chunks[#chunks + 1] = { it.text, it.group, click = function() P.action("buffer.select", { index = index }) end }
  end
  if to < #items then chunks[#chunks + 1] = { "›", "BufferLineEdge" } end
  return chunks
end

local function render()
  local tab = (P.tabs() or {})[1]
  if not tab or #(tab.buffers or {}) < 2 then
    if win then
      P.win.close(win)
      win = nil
    end
    return
  end
  local width = 0
  if win then
    local ok, v = pcall(P.win.get_view, win)
    if ok and v then width = v.width or 0 end
  end
  if width <= 0 then width = ((P.state() or {}).screen or {}).width or 80 end
  P.buf.set_lines(buf, { M.line(tab, width) })
  if not win then
    win = P.win.open(buf, { name = "bufferline", focusable = false, cursor = "none", tab = false })
  end
end

for _, kind in ipairs({ "tabs", "sessions", "resize", "win" }) do
  P.on_ui(kind, function(ev)
    if kind == "win" and ev.name ~= "bufferline" then return end
    render()
  end)
end

return M
