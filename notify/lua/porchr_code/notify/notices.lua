-- porchr-code notify: 알림 창 (플러그인 API 3). porchr.notify·엔진의 알림을 대화 창 오른쪽 위에 몇 초 띄운다 (새것이 위에, 셋까지).
-- 테두리 색은 수준마다(Notify·NotifyWarn·NotifyError), 주의·오류는 테두리에 제목. 기록(debug)은 띄우지 않는다 (지난 알림에만 남는다).
--
-- 엔진(porchr-ui)과 나누는 것:
-- - 알림과 지난 알림은 엔진이 갖는다. 새 알림은 on_ui("notify")로 오고, 띄울 알림은 porchr.notify.claim으로 맡는다. 이 플러그인이 맡지 않은
--   알림(이 플러그인이 없다·고장 났다)은 엔진이 창 없이 맨 아래 줄 끝에 보인다
-- - 알림 창은 맨 위 층(zindex 200 이상)이라 고르기·목록 창 위에 뜬다 (확인 창 밑, 보이는 답 창과 겹치면 porchr-ui가 그리지 않는다). 맥락 보드가 붙어 있으면 그 왼쪽(대화 칸 오른쪽 위)에
local P = porchr

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

-- 수준 이름 (엔진의 지난 알림 목록과 같은 글)
local LEVEL = {
  info = L("정보", "Info"),
  warn = L("주의", "Warning"),
  error = L("오류", "Error"),
}
-- 수준마다 테두리 이름표와 제목 아이콘 (아이콘 세트의 이름, plain이면 빈 글)
local LOOK = {
  info = { hl = "Notify" },
  warn = { hl = "NotifyWarn", icon = "NotifyWarn" },
  error = { hl = "NotifyError", icon = "NotifyError" },
}

local M = { level = LEVEL }

-- 떠 있는 알림 (오래된 것부터): { id, level, msg }
local live = {}
local MAX = 3
-- 알림 창 셋 (새것부터 notice1·notice2·notice3)
local wins = {}
for i = 1, MAX do
  local b = P.buf.create()
  local name = "notice" .. i
  P.win.open(b, { name = name, float = { relative = "screen", row = 0, col = 0, width = 10, height = 3, zindex = 250 }, border = "single", padding = { 0, 1 }, focusable = false })
  P.win.hide(name, true)
  wins[i] = { name = name, buf = b, hidden = true }
end

-- 알림 창을 놓을 칸: 화면 왼쪽부터 붙은 맥락 보드 앞까지, 대화 창 글 칸 맨 위부터 화면 아래까지
local function area()
  local st = P.state() or {}
  local screen = st.screen or { width = 0, height = 0 }
  local width = screen.width
  local ok, b = pcall(P.win.get_view, "board")
  if ok and b and b.placed and not b.floating and b.rect and b.rect.width > 0 then
    width = width - b.rect.width
  end
  local top = 0
  local ok2, t = pcall(P.win.get_view, "transcript")
  if ok2 and t and t.inner then top = t.inner.row end
  return { x = 0, y = top, width = width, height = math.max(screen.height - top, 0) }
end

local function hide(w)
  if not w.hidden then
    P.win.hide(w.name, true)
    w.hidden = true
  end
end

local function render()
  local a = area()
  local shown = {}
  for i = #live, math.max(#live - MAX + 1, 1), -1 do shown[#shown + 1] = live[i] end
  if #shown == 0 or a.height < 6 or a.width < 24 then
    for _, w in ipairs(wins) do hide(w) end
    return
  end
  local max_w = math.min(math.max(math.floor(a.width * 2 / 3), 30), a.width - 2)
  local y = a.y + 1
  local used = 0
  for _, n in ipairs(shown) do
    local look = LOOK[n.level] or LOOK.info
    local title
    if look.icon then
      local icon = P.icons.get(look.icon) or ""
      local name = LEVEL[n.level] or n.level
      title = icon == "" and (" " .. name .. " ") or (" " .. icon .. " " .. name .. " ")
    end
    local title_w = title and P.str.width(title) or 0
    local inner = math.max(math.min(math.max(P.str.width(n.msg) + 2, title_w + 2), max_w - 2), 10)
    local rows = P.str.wrap(n.msg, inner - 2)
    if #rows > 4 then
      local last = rows[4]
      rows = { rows[1], rows[2], rows[3], P.str.truncate(last .. "…", inner - 2) }
    end
    local h = #rows + 2
    if y + h > a.y + a.height then break end
    local wd = inner + 2
    used = used + 1
    local w = wins[used]
    local lines = {}
    for _, r in ipairs(rows) do lines[#lines + 1] = { { r } } end
    P.buf.set_lines(w.buf, lines)
    P.win.set_config(w.name, {
      float = { relative = "screen", row = y, col = a.x + a.width - wd - 1, width = wd, height = h, zindex = 250 },
      winhl = { FloatBorder = look.hl },
      title = title and { { title, { bold = true } } } or {},
    })
    if w.hidden then
      P.win.hide(w.name, false)
      w.hidden = false
    end
    y = y + h
  end
  for i = used + 1, MAX do hide(wins[i]) end
end
M.render = render

local function drop(id)
  for i, n in ipairs(live) do
    if n.id == id then
      table.remove(live, i)
      return
    end
  end
end

P.on_ui("notify", function(ev)
  -- 띄울 칸이 없는 낮은·좁은 화면이면 맡지 않는다: porchr-ui가 맨 아래 줄 끝에 보인다 (아무 데도 안 보인 채 사라지지 않게)
  local a = area()
  local room = a.height >= 6 and a.width >= 24
  for _, n in ipairs(ev.new or {}) do
    local left = (n.ttl_ms or 0) - (n.age_ms or 0)
    if room and n.level ~= "debug" and left > 0 then
      live[#live + 1] = { id = n.id, level = n.level, msg = n.msg }
      -- 떠 있는 시간이 지나면 내린다
      P.timer.start(left, function()
        drop(n.id)
        render()
      end)
      P.notify.claim(n.id)
    end
  end
  -- 오래된 것은 셋 밖이라도 떠 있는 시간까지 맡은 채로 둔다 (엔진이 맨 아래 줄에 보이지 않게)
  render()
end)
-- 화면 크기·창 자리가 바뀌면 다시 놓는다 (맥락 보드를 열고 닫으면 대화 창 폭이 바뀐다)
P.on_ui("resize", render)
P.on_ui("win", function(ev)
  if ev.engine or ev.name == "board" then render() end
end)

return M
