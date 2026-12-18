-- porchr-code bufferline: 맨 위 buffer 줄 (porchr#46, 플러그인 API 3).
-- 지금 탭의 buffer(porchr.tabs()에서 current인 탭의 buffers: session buffer·canvas buffer)를 목록 차례로 보이고 지금 window의 buffer를
-- 칠한다 (BufferLineSel: 포커스가 있는 입력창 테두리 색 WinBorder, 나머지는 BufferLine). 대화를 보이는 window가 없어 숨은 지금 세션은 BufferLineHidden. 넘치면 지금 buffer 둘레만
-- 보이고 잘린 쪽에 ‹ ›. 항목은 `아이콘 이름 ×`: session buffer는 세션 트리와 같은 상태 아이콘(도는 중·쉼·답 대기·끝남·지우는 중), canvas buffer는 문서 아이콘
-- (아이콘 세트 porchr.icons의 Canvas). 이름은 17글자까지, 넘으면 17글자 + … (한글도 한 글자). 굵게는 쓰지 않는다 (색으로만 가른다). 누르면 그 buffer를 지금 window에 (porchr.action("buffer.select", { index })), ×를 누르면 목록에서 뺀다
-- (porchr.action("buffer.close", { index }): porchr-nvim <leader>bd와 같다. 세션을 지우거나 에이전트를 닫지 않는다).
-- 탭이 둘 이상이면 오른쪽 끝에 탭 번호 (지금 탭은 BufferLineTabSel, 나머지는 BufferLineTab). 누르면 그 탭 (porchr.action("tab.select", { index })).
-- 그 아래 줄은 칸 맨 위에 긋는 회색 구분선 ▔ (BufferLineSep: window 자리와의 경계, window 사이 줄과 같은 WinBorderNC). 칸 가운데 높이의 ─는
-- 항목 글과 반 칸 넘게 떠 보였다. buffer 사이 │ 바로 아래도 ▔ (│의 아래 끝과 칸 위 끝에서 만난다). 엔진은 window 사이 세로 줄이 이 구분선에 닿는
-- 칸을 │로 잇는다 (위 끝이 ▔와 만나 ┬ 모양). buffer 줄이 보이면 배치(layout)가 대화 칸 위 여백 없이 그 바로 아래에 window를 둔다.
-- 창 이름은 "bufferline" (배치 플러그인이 가운데 칸 맨 위에 두 줄로 놓는다, 모든 탭에 보인다). buffer가 하나이고 탭도 하나면 창을 닫는다
local P = porchr
local W = P.str.width

local M = {}

local function hl(name, def)
  def.default = true
  P.hl.set(name, def)
end
hl("BufferLine", { link = "Dim" })
hl("BufferLineSel", { link = "WinBorder" })
hl("BufferLineHidden", { link = "Dim", italic = true })
hl("BufferLineEdge", { link = "Dim" })
hl("BufferLineTab", { link = "Dim" })
hl("BufferLineTabSel", { link = "WinBorder", reverse = true })
hl("BufferLineSep", { link = "WinBorderNC" })

local buf = P.buf.create()
local win = nil

-- 도는 아이콘 (세션 트리와 같은 칸·80ms)
local SPIN = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }

-- buffer의 아이콘 조각 { 글, 이름표[, anim] } (이름표가 없으면 항목 색): session buffer는 세션 트리와 같은 상태 아이콘 (지우는 중 → 답 대기 →
-- 도는 중 → 쉬지만 백그라운드 작업이 남음 → 쉼 → 끝남), canvas buffer는 문서 아이콘
function M.icon(b, info)
  if b.kind ~= "session" then return { P.icons.get("Canvas", "≡") } end
  if not info then return { P.icons.get("SessionExited"), "StateExited" } end
  if info.deleting then return { P.icons.get("SessionDeleting", "✗"), "TreeDeleting" } end
  if (info.waiting or 0) > 0 then return { P.icons.get("SessionWaiting"), "StateWaiting" } end
  if info.state == "running" or info.state == "awaiting_permission" then
    return { SPIN[1], "StateRunning", anim = { frames = SPIN, ms = 80 } }
  end
  if info.state == "idle" and (info.background_task_count or 0) > 0 then return { P.icons.get("SessionBackground", "↻"), "StateIdle" } end
  if info.state == "idle" then return { P.icons.get("SessionIdle"), "StateIdle" } end
  return { P.icons.get("SessionExited"), "StateExited" }
end

-- buffer 하나의 조각들 ` 아이콘 이름 × `와 그 폭. 누르면 그 buffer, ×는 목록에서 빼기
-- 보이는 이름의 글자 수 (넘으면 이만큼 + …)
M.NAME_MAX = 17

-- 보이는 이름: NAME_MAX 글자(글자 모음 하나가 한 글자, 한글도 한 글자)까지, 넘으면 NAME_MAX 글자 + …
function M.name(name)
  name = name or "?"
  local g = P.str.graphemes(name)
  if #g <= M.NAME_MAX then return name end
  return table.concat(g, "", 1, M.NAME_MAX) .. "…"
end

local function item(b, index, group, info)
  local function select() P.action("buffer.select", { index = index }) end
  local function close() P.action("buffer.close", { index = index }) end
  local ic = M.icon(b, info)
  ic[2] = ic[2] or group
  ic.click = select
  local chunks = {
    { " ", group, click = select },
    ic,
    { " " .. M.name(b.name) .. " ", group, click = select },
    { "×", group, click = close },
    { " ", group, click = select },
  }
  local w = 0
  for _, c in ipairs(chunks) do w = w + W(c[1]) end
  return { chunks = chunks, w = w }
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
  local infos = {}
  for _, s in ipairs(P.sessions() or {}) do infos[s.session_id] = s end
  local items = {}
  for i, b in ipairs(list) do
    local group = "BufferLine"
    if i == tab.buffer then
      group = "BufferLineSel"
    elseif b.kind == "session" and b.id == tab.session_id and not tab.session_shown then
      group = "BufferLineHidden"
    end
    items[i] = item(b, i, group, b.kind == "session" and infos[b.id] or nil)
  end
  local cur = tab.buffer or 1
  local from, to = cur, cur
  local used = items[cur] and items[cur].w or 0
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
        local need = it.w + 1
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
    if i > from then chunks[#chunks + 1] = { "│", "BufferLineEdge" } end
    for _, c in ipairs(items[i].chunks) do chunks[#chunks + 1] = c end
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

-- 구분선 줄: width 칸의 ▔ (칸 맨 위 줄: 위 줄 buffer 사이 │의 아래 끝과 만나 따로 이음새가 없다)
function M.sep(width)
  if width <= 0 then return {} end
  return { { string.rep("▔", width), "BufferLineSep" } }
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
  P.buf.set_lines(buf, { line, M.sep(width) })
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
