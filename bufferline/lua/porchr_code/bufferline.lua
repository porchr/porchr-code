-- porchr-code bufferline: 맨 위 buffer 줄 (porchr#46, 플러그인 API 3).
-- 지금 탭의 buffer(porchr.tabs()에서 current인 탭의 buffers: session buffer·canvas buffer)를 목록 차례로 보이고 지금 window의 buffer를
-- 칠한다 (BufferLineSel: 포커스가 있는 입력창 테두리 색 WinBorder, 나머지는 BufferLine). 대화를 보이는 window가 없어 숨은 지금 세션은 BufferLineHidden. 넘치면 지금 buffer 둘레만
-- 보이고 잘린 쪽에 ‹ ›. 누르면 그 buffer를 지금 window에 (porchr.action("buffer.select", { index })).
-- 탭이 둘 이상이면 오른쪽 끝에 탭 번호 (지금 탭은 BufferLineTabSel, 나머지는 BufferLineTab). 누르면 그 탭 (porchr.action("tab.select", { index })).
-- 그 아래 줄은 회색 구분선 (BufferLineSep: window 자리와의 경계, window 사이 줄과 같은 WinBorderNC). buffer 사이 │ 바로 아래는 ┴로 잇는다
-- (엔진은 window 사이 세로 줄이 이 구분선에 닿는 칸을 ┬로 잇는다). buffer 줄이 보이면 배치(layout)가 대화 칸 위 여백 없이 그 바로 아래에 window를 둔다.
-- 창 이름은 "bufferline" (배치 플러그인이 가운데 칸 맨 위에 두 줄로 놓는다, 모든 탭에 보인다). buffer가 하나이고 탭도 하나면 창을 닫는다
local P = porchr
local W = P.str.width

local M = {}

local function hl(name, def)
  def.default = true
  P.hl.set(name, def)
end
hl("BufferLine", { link = "Dim" })
hl("BufferLineSel", { link = "WinBorder", bold = true })
hl("BufferLineHidden", { link = "Dim", italic = true })
hl("BufferLineEdge", { link = "Dim" })
hl("BufferLineTab", { link = "Dim" })
hl("BufferLineTabSel", { link = "WinBorder", bold = true, reverse = true })
hl("BufferLineSep", { link = "WinBorderNC" })

local buf = P.buf.create()
local win = nil

-- buffer 하나의 조각 글 (앞뒤 빈칸)
local function label(b)
  return " " .. (b.name or "?") .. " "
end

-- 지금 탭 (porchr.tabs()에서 current)
function M.current(tabs)
  for _, t in ipairs(tabs or {}) do
    if t.current then return t end
  end
  return (tabs or {})[1]
end

-- 탭 번호 조각 (탭이 둘 이상일 때): " 1 " " 2 " …, 그 폭
function M.tab_chunks(tabs)
  local chunks, w = {}, 0
  if #(tabs or {}) < 2 then return chunks, 0 end
  for i, t in ipairs(tabs) do
    local text = " " .. i .. " "
    local index = i
    chunks[#chunks + 1] = { text, t.current and "BufferLineTabSel" or "BufferLineTab", click = function() P.action("tab.select", { index = index }) end }
    w = w + W(text)
  end
  return chunks, w
end

-- 줄 하나: buffer는 넘치면 지금 buffer 둘레만, 탭이 둘 이상이면 오른쪽 끝에 탭 번호 (width 칸 안)
function M.line(tab, width, tabs)
  local right, rw = M.tab_chunks(tabs)
  local full = width
  if rw > 0 then width = math.max(full - rw - 1, 0) end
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
  if not items[cur] or (rw > 0 and used > width) then
    -- buffer가 없거나(welcome 탭) 탭 번호 옆에 지금 buffer 이름도 들어가지 않는다: 탭 번호만
    from, to, used = 1, 0, 0
  end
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
  if rw > 0 then
    local left = 0
    for _, c in ipairs(chunks) do left = left + W(c[1]) end
    chunks[#chunks + 1] = { string.rep(" ", math.max(full - left - rw, 1)) }
    for _, c in ipairs(right) do chunks[#chunks + 1] = c end
  end
  return chunks
end

-- 구분선 줄: width 칸의 ─, 위 줄(chunks)의 buffer 사이 │ 바로 아래는 ┴ (반 칸 틈 없이 잇는다)
function M.sep(chunks, width)
  local out, col, run = {}, 0, 0
  local function flush()
    if run > 0 then out[#out + 1] = { string.rep("─", run), "BufferLineSep" } end
    run = 0
  end
  for _, c in ipairs(chunks) do
    local w = W(c[1])
    if c[1] == "│" and col < width then
      flush()
      out[#out + 1] = { "┴", "BufferLineSep" }
    else
      run = run + math.max(math.min(w, width - col), 0)
    end
    col = col + w
  end
  run = run + math.max(width - col, 0)
  flush()
  return out
end

local function render()
  local tabs = P.tabs() or {}
  local tab = M.current(tabs)
  if not tab or (#(tab.buffers or {}) < 2 and #tabs < 2) then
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
  local line = M.line(tab, width, tabs)
  P.buf.set_lines(buf, { line, M.sep(line, width) })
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
