-- porchr-code pickers: 세션 고르기 창(`session.pick`)·세션 이름 바꾸기 창(`session.rename`) (플러그인 API 3)
--
-- 세션 고르기: 모든 세션이 답을 기다리는 세션 → 턴이 도는 세션 → 최근 활동 순, 글자로 거른다(이름·폴더·id에 든 글, 대소문자 무시),
--   Enter는 그 세션으로 (porchr.action("session.switch")). 그리는 모양은 옮기기 전 엔진 고르기 창 그대로다 (화면 가운데, 폭 화면-4를 20~100,
--   높이는 줄 수 + 5를 화면 - 8까지, 테두리 ListBorder, 줄은 ❯ 상태 이름 (지금) id 8자 · 폴더)
-- 이름 바꾸기: 한 줄을 받아 porchr.action("session.title.set")으로 (그대로면 아무것도 하지 않는다, 사용자가 정한 이름을 비우면 자동 이름으로).
--   이름은 코어가 가진다: 바뀐 이름은 porchr.sessions()로 돌아온다. 인자 없이 부르면 지금 세션, `{ id }`면 그 세션
local P = porchr
local C = require("porchr_code.pickers.common")
local pick_win = require("porchr_code.pickers.pick_win")
local L, W, sat, trunc = C.L, C.W, C.sat, C.trunc

local TEXT = {
  title = L(" 세션 고르기 (%d개) ", " Pick a session (%d) "),
  filter = L("거르기 › ", "Filter › "),
  none = L("맞는 세션이 없다", "No matching sessions"),
  hint = L("↑↓ 고르기 · Enter 바꾸기 · 글자로 거르기 · Esc 닫기", "↑↓ choose · Enter switch · type to filter · Esc close"),
  current_tag = L(" (지금)", " (current)"),
  rename_title = L(" 세션 이름 바꾸기 %s ", " Rename session %s "),
  rename_hint = L("Enter 바꾸기 · 비우고 Enter면 자동 이름으로 · Esc 그만두기", "Enter rename · empty Enter: back to the automatic name · Esc cancel"),
  no_sessions = L("세션이 없다", "No sessions"),
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("세션 고르기 닫기", "Close the session picker"),
  key_choose = L("세션 고르기: 커서 줄 세션으로", "Session picker: switch to the cursor line"),
  key_prev = L("세션 고르기: 위 줄", "Session picker: line above"),
  key_next = L("세션 고르기: 아래 줄", "Session picker: line below"),
  key_half_down = L("세션 고르기: 반 화면 아래", "Session picker: half a page down"),
  key_half_up = L("세션 고르기: 반 화면 위", "Session picker: half a page up"),
  key_first = L("세션 고르기: 맨 위", "Session picker: first line"),
  key_last = L("세션 고르기: 맨 아래", "Session picker: last line"),
  key_none = L("세션 고르기: 거르는 글은 끝에만 쓴다", "Session picker: the filter is typed at its end only"),
  key_erase = L("세션 고르기: 거르는 글 한 글자 지우기", "Session picker: erase a filter character"),
  key_erase_word = L("세션 고르기: 거르는 글 낱말 지우기", "Session picker: erase a filter word"),
  key_erase_all = L("세션 고르기: 거르는 글 모두 지우기", "Session picker: clear the filter"),
  key_rename_close = L("이름 바꾸기 그만두기", "Cancel renaming"),
}

local M = { text = TEXT }

-- ── 세션 고르기 ──

-- 고르기 창의 순서: 답을 기다리는 세션 → 턴이 도는 세션 → 최근 활동 순 (같으면 코어가 준 차례)
local function rank(i)
  if (i.waiting or 0) > 0 then return 0 end
  if C.in_turn(i) then return 1 end
  return 2
end
function M.ordered(list)
  local at, v = {}, {}
  for k, i in ipairs(list) do
    at[i] = k
    v[k] = i
  end
  table.sort(v, function(a, b)
    local ra, rb = rank(a), rank(b)
    if ra ~= rb then return ra < rb end
    local ta, tb = a.updated_ts or a.created_ts or 0, b.updated_ts or b.created_ts or 0
    if ta ~= tb then return ta > tb end
    return at[a] < at[b]
  end)
  return v
end

-- 걸러진 줄: 이름·폴더·id에 거르는 글이 들어 있다 (대소문자 무시, 앞뒤 빈칸 무시)
local function rows_of(w)
  local f = w:text():match("^%s*(.-)%s*$"):lower()
  local out = {}
  for _, i in ipairs(M.ordered(P.sessions() or {})) do
    if f == "" or (C.label(i) .. " " .. (i.cwd or "") .. " " .. i.session_id):lower():find(f, 1, true) then out[#out + 1] = i end
  end
  return out
end

-- 세션 한 줄: 커서 표시, 상태, 이름(출처 아이콘), (지금), id 8자 · 폴더 (폭에 맞춘다)
function M.session_line(i, selected, width)
  local current = i.current
  local c = { { selected and "❯ " or "  ", "PickerCursor" }, C.state_chunk(i) }
  local name_hl = current and "PickerCurrent" or (selected and { bold = true } or nil)
  local used = 2 + 3
  local tag = current and TEXT.current_tag or ""
  local room = math.max(sat(width - (used + W(tag))), 4)
  local name_w = math.min(math.max(math.floor(room * 3 / 5), 8), room)
  local name = trunc(C.label_with_icon(i), name_w)
  c[#c + 1] = name_hl and { name, name_hl } or { name }
  c[#c + 1] = { tag, "TreeCurrent" }
  local tail = "  " .. C.short(i.session_id) .. " · " .. C.home_short(i.cwd or "")
  c[#c + 1] = { trunc(tail, sat(width - (used + W(tag) + W(name)))), "Dim" }
  return c
end

local picker
picker = pick_win.new({
  name = "session_pick",
  prefix = TEXT.filter,
  text = TEXT,
  count = function(w) return #rows_of(w) end,
  render = function(w)
    local sw, sh = C.screen()
    local width = math.min(math.max(sat(sw - 4), 20), 100)
    local rows = rows_of(w)
    local list_h = math.min(math.max(#rows, 1), math.max(sat(sh - 8), 3))
    w.shown = list_h
    local h = math.min(list_h + 5, sh)
    local inner_w = sat(width - 4)
    w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
    local top = sat(w.cursor - (list_h - 1))
    local out = {}
    if #rows == 0 then out[1] = { { "  " .. TEXT.none, "Dim" } } end
    for k = top, math.min(top + list_h, #rows) - 1 do out[#out + 1] = M.session_line(rows[k + 1], k == w.cursor, inner_w) end
    out[#out + 1] = { { "" } }
    out[#out + 1] = { { trunc(TEXT.hint, inner_w), "FloatHint" } }
    P.buf.set_lines(w.buf, out)
    P.win.set_config(w.name, {
      float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
      title = { { string.format(TEXT.title, #(P.sessions() or {})) } },
    })
  end,
  choose = function(w)
    local rows = rows_of(w)
    if #rows == 0 then return end
    local i = rows[math.min(w.cursor, #rows - 1) + 1]
    w:close()
    P.action("session.switch", { id = i.session_id })
  end,
})
M.picker = picker

-- 세션 목록이 바뀌면 다시 그린다 (상태·이름·차례)
P.on_ui("sessions", function() picker:render() end)

P.action.register("session.pick", function()
  if picker:is_open() then return picker:close() end
  picker:open()
end, { desc = L("세션 고르기", "Pick a session"), count = false })

-- ── 이름 바꾸기 ──

local RENAME = "session_rename"
local rbuf = P.buf.create()
local editing -- { id, before, user }

-- 앞뒤 빈칸을 뗀다 (유니코드 빈칸도: 엔진 trim과 같다)
local SPACES = { "\u{0085}", "\u{00A0}", "\u{1680}", "\u{2000}", "\u{2001}", "\u{2002}", "\u{2003}", "\u{2004}", "\u{2005}", "\u{2006}",
  "\u{2007}", "\u{2008}", "\u{2009}", "\u{200A}", "\u{2028}", "\u{2029}", "\u{202F}", "\u{205F}", "\u{3000}" }
local function trim(s)
  local again = true
  while again do
    again = false
    local t = s:match("^%s*(.-)%s*$")
    if t ~= s then s, again = t, true end
    for _, sp in ipairs(SPACES) do
      if s:sub(1, #sp) == sp then s, again = s:sub(#sp + 1), true end
      if #s >= #sp and s:sub(-#sp) == sp then s, again = s:sub(1, -#sp - 1), true end
    end
  end
  return s
end
M.trim = trim

local function rename_frame()
  local sw, sh = C.screen()
  local width = math.min(math.min(math.max(sat(sw - 4), 24), 72), sw)
  return { relative = "screen", row = math.floor(sat(sh - 3) / 3), col = math.floor(sat(sw - width) / 2), width = width, height = 3, zindex = pick_win.Z }, width
end

local function rename_close()
  editing = nil
  if P.win.get(RENAME) then P.win.close(RENAME) end
end

-- Enter: 그대로면 아무것도 하지 않는다, 사용자가 정한 이름을 비우면 자동 이름으로 (자동 이름을 비우면 아무것도 하지 않는다)
local function rename_submit(text)
  local e = editing
  if not e then return end
  rename_close()
  local t = trim(text or "")
  if t == "" then
    if e.user then P.action("session.title.set", { id = e.id }) end
    return
  end
  if t == trim(e.before) then return end
  P.action("session.title.set", { id = e.id, title = t })
end

function M.rename(id)
  local info
  for _, i in ipairs(P.sessions() or {}) do
    if i.session_id == id then info = i end
  end
  if not info then return P.notify(TEXT.no_sessions) end
  if P.win.get(RENAME) then P.win.close(RENAME) end
  editing = { id = id, before = info.title or "", user = info.title_source == "user" }
  local frame, width = rename_frame()
  P.win.open(rbuf, {
    name = RENAME,
    float = frame,
    border = "single",
    padding = { 0, 1, 0, 1 },
    winhl = { FloatBorder = "ListBorder" },
    title = { { string.format(TEXT.rename_title, C.short(id)) } },
    footer = { { trunc(TEXT.rename_hint, sat(width - 2)), "FloatHint" } },
    cursor = "none",
    enter = true,
    modal = true,
    prompt = { text = editing.before, prefix = {}, on_submit = rename_submit },
  })
end

P.keymap.set("normal", "<Esc>", rename_close, { win = RENAME, hidden = true, desc = TEXT.key_rename_close })
P.keymap.set("normal", "<C-c>", rename_close, { win = RENAME, hidden = true, desc = TEXT.key_rename_close })
P.on_ui("resize", function()
  if editing and P.win.get(RENAME) then
    local frame, width = rename_frame()
    P.win.set_config(RENAME, { float = frame, footer = { { trunc(TEXT.rename_hint, sat(width - 2)), "FloatHint" } } })
  end
end)
-- 포커스가 나가면·보는 세션이 바뀌면 그만둔다 (아무것도 바꾸지 않는다)
P.on_ui("focus", function()
  if editing and (P.state() or {}).focus ~= RENAME then rename_close() end
end)
P.on_ui("session", function() if editing then rename_close() end end)

P.action.register("session.rename", function(ctx)
  local id = ctx and ctx.args and ctx.args.id
  if id == nil then
    local cur = C.current()
    id = cur and cur.session_id or (P.state() or {}).session_id
  end
  M.rename(id)
end, { desc = L("세션 이름 바꾸기", "Rename session"), count = false })

-- 지금 이름 바꾸기 창 (읽기만: 시험이 본다): { id, before } | nil
function M.renaming() return editing and { id = editing.id, before = editing.before } or nil end

return M
