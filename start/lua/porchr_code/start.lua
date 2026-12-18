-- porchr-code start: porchr-ui를 세션 없이 켰을 때의 시작 화면 (LazyVim 첫 화면처럼 제목과 메뉴만, 입력창 없음). 대화 창 꾸미기 고리 "start"
-- (플러그인 API 3): 엔진이 준 제목 줄(ctx.title: 고리 "start_title", 테마 플러그인이 바꾼다. 없으면 porchr)과 메뉴 항목(ctx.items: 시작 화면
-- window에 묶인 키와 짧은 이름, 차례는 엔진이 정한다)을 받아 줄을 만든다. 엔진이 줄 묶음을 가운데에 놓는다.
-- 메뉴 한 줄은 이름 왼쪽, 키 오른쪽 열 (LazyVim dashboard처럼). 지금 할 수 없는 항목(되살릴 화면이 없는 Restore)은 흐리게, 코어와 끊겼으면 맨 아래에 한 줄
local P = porchr
local W = P.str.width

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local M = {}

M.TEXT = {
  disconnected = L("코어와 끊겨 있다 (다시 붙는 중)", "Not connected to the core (reconnecting)"),
}

-- 이름과 키 사이 가장 좁은 칸 수, 메뉴 가장 좁은 폭 (이름이 짧아도 키 열이 너무 붙지 않게)
M.GAP = 6
M.MIN_WIDTH = 32

-- 조각 줄 하나의 폭 (줄은 글 하나이거나 조각 { 글, 이름표 }의 목록)
local function line_width(l)
  if type(l) == "string" then return W(l) end
  local n = 0
  for _, c in ipairs(l) do n = n + W(type(c) == "table" and (c[1] or "") or tostring(c)) end
  return n
end

-- 시작 화면 줄들 (조각 목록의 목록). title: 제목 줄들 (메뉴 폭 가운데에), items: { key, label, action, available }, connected: 코어와 붙어 있나
function M.lines(title, items, connected)
  local out = {}
  local lw, kw = 0, 0
  for _, i in ipairs(items or {}) do
    lw = math.max(lw, W(i.label or ""))
    kw = math.max(kw, W(i.key or ""))
  end
  local width = math.max(lw + M.GAP + kw, M.MIN_WIDTH)
  for _, l in ipairs(title or {}) do
    local pad = math.floor(math.max(width - line_width(l), 0) / 2)
    if type(l) == "string" then
      out[#out + 1] = string.rep(" ", pad) .. l
    else
      local line = { { string.rep(" ", pad) } }
      for _, c in ipairs(l) do line[#line + 1] = c end
      out[#out + 1] = line
    end
  end
  out[#out + 1] = ""
  for _, i in ipairs(items or {}) do
    local label, key = i.label or "", i.key or ""
    local pad = string.rep(" ", width - W(label) - W(key))
    local dim = i.available == false
    out[#out + 1] = { { label .. pad, dim and "Dim" or nil }, { key, dim and "Dim" or "Info" } }
  end
  if connected == false then
    out[#out + 1] = ""
    out[#out + 1] = { { M.TEXT.disconnected, "Warn" } }
  end
  return out
end

P.transcript.decorate("start", function(ctx)
  return M.lines(ctx.title, ctx.items, ctx.connected)
end)

return M
