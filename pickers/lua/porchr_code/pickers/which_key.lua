-- porchr-code pickers: which-key 창 "which_key" (플러그인 API 3). 앞 키(leader 등)를 누르고 timeoutlen이 지나면 엔진이 정한 다음 키 목록
-- (porchr.keys.pending(): 키·설명·묶음인가, 마크를 기다리면 마크 목록)을 화면 아래 오른쪽(바닥 안내 줄 위)에 그린다. 높이가 모자라면 여러
-- 칸으로 나눈다. 키(Esc 그만두기·BS 뒤로·다음 키)는 엔진이 받는다. 마우스로 눌러도 밑의 창으로 가지 않는다 (이 창이 받고 아무것도 하지 않는다)
local P = porchr
local W = P.str.width

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  bottom = L(" Esc 그만두기 · BS 뒤로 ", " Esc cancel · BS back "),
  empty = L("묶인 키가 없다", "No keys bound"),
}

local M = { text = TEXT }

local NAME = "which_key"
-- 보통 떠 있는 창(50) 위, 맨 위 층(200: 알림 창) 밑
local Z = 150
local buf = P.buf.create()
P.win.open(buf, { name = NAME, float = { relative = "screen", row = 0, col = 0, width = 10, height = 3, zindex = Z }, border = "single", focusable = false, cursor = "none" })
P.win.hide(NAME, true)
local hidden = true

local function hide()
  if not hidden then
    P.win.hide(NAME, true)
    hidden = true
  end
end

-- 놓을 칸: 화면에서 붙은 바닥 안내 줄을 뺀 곳. 답 창에 포커스가 있으면 그 위까지 (porchr-ui는 포커스가 있는 답 창을 떠 있는 창 위에 다시
-- 그린다: 답 창을 가리지 않게. 그 밑에 숨지 않고 답 창 위에 뜬다)
local function area()
  local st = P.state() or {}
  local screen = st.screen or { width = 0, height = 0 }
  local h = screen.height
  local ok, f = pcall(P.win.get_view, "footer")
  if ok and f and f.placed and not f.floating and f.rect and f.rect.width > 0 and f.rect.height > 0 then
    h = math.max(h - f.rect.height, 0)
  end
  if st.focus == "permission" then
    local ok2, a = pcall(P.win.get_view, "permission")
    if ok2 and a and a.rect and a.rect.height > 0 then h = math.min(h, a.rect.row) end
  end
  return { x = 0, y = 0, width = screen.width, height = h }
end

-- 창의 자리·크기와 줄 (엔진이 그리던 것과 같은 셈). 그릴 수 없으면 nil
function M.layout(pending, a)
  if a.height < 5 or a.width < 20 then return nil end
  local items = pending.items or {}
  local key_w = 1
  if #items > 0 then
    key_w = 0
    for _, e in ipairs(items) do key_w = math.max(key_w, W(e.key)) end
  end
  local cell_w = 10
  if #items > 0 then
    cell_w = 0
    for _, e in ipairs(items) do cell_w = math.max(cell_w, key_w + 3 + W(e.desc) + (e.group and 1 or 0)) end
  end
  cell_w = math.min(cell_w, 40)
  local max_rows = math.max(a.height - 4, 1)
  local n = math.max(#items, 1)
  local max_cols = math.max(math.floor(math.max(a.width - 4, 0) / (cell_w + 2)), 1)
  local cols = math.min(math.max(math.ceil(n / max_rows), 1), max_cols)
  local rows = math.ceil(n / cols)
  local w = math.min(math.max((cell_w + 2) * cols + 2, W(pending.prefix) + 6, W(TEXT.bottom) + 2), a.width)
  local shown_rows = math.min(rows, max_rows)
  local h = shown_rows + 2
  local lines = {}
  -- 묶인 키가 없으면 그 말 한 줄 (옛 엔진은 빈 줄 뒤에 두어 창 밖으로 잘렸다)
  if #items == 0 then shown_rows = 0 end
  for r = 0, shown_rows - 1 do
    local line = { { " " } }
    for c = 0, cols - 1 do
      local e = items[c * rows + r + 1]
      if not e then break end
      local desc = e.group and ("+" .. e.desc) or e.desc
      local used = key_w + 3 + W(desc)
      line[#line + 1] = { e.key .. string.rep(" ", key_w - W(e.key)), "WhichKey" }
      line[#line + 1] = { " → ", "Dim" }
      line[#line + 1] = { desc, e.group and "WhichKeyGroup" or "WhichKeyDesc" }
      line[#line + 1] = { string.rep(" ", math.max(cell_w + 2 - used, 0)) }
    end
    lines[#lines + 1] = line
  end
  if #items == 0 then lines[#lines + 1] = { { " " .. TEXT.empty, "Dim" } } end
  return { row = a.y + a.height - h, col = a.x + a.width - w, width = w, height = h, lines = lines }
end

local function render()
  local pending = P.keys.pending()
  if not pending then return hide() end
  local l = M.layout(pending, area())
  if not l then return hide() end
  P.buf.set_lines(buf, l.lines)
  P.win.set_config(NAME, {
    float = { relative = "screen", row = l.row, col = l.col, width = l.width, height = l.height, zindex = Z },
    title = { { " " .. pending.prefix .. " " } },
    footer = { { TEXT.bottom } },
    footer_pos = "left",
  })
  if hidden then
    P.win.hide(NAME, false)
    hidden = false
  end
end
M.render = render

P.on_ui("keys", render)
P.on_ui("resize", render)
-- 바닥 안내 줄·답 창이 뜨고 지거나 포커스가 옮기면 자리가 바뀐다
P.on_ui("win", function(ev)
  if ev and (ev.name == "footer" or ev.name == "permission") then render() end
end)
P.on_ui("focus", render)

return M
