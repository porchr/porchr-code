-- porchr-code pickers: 세션 고르기 창(`session.pick`)·세션 이름 바꾸기 창(`session.rename`) (플러그인 API 3)
--
-- 세션 고르기: 모든 세션을 폴더로 묶는다 (폴더마다 머리 줄 하나·묶음 사이 빈 줄, sub는 트리처럼 main의 폴더 묶음에). 묶음 안은 답을 기다리는
--   세션 → 턴이 도는 세션 → 최근 활동 순, 묶음끼리는 각 묶음 첫 줄의 차례 (답을 기다리는 세션이 있는 폴더가 위로). 글자로 거른다(이름·폴더·
--   id에 든 글, 대소문자 무시: 거르는 중에도 묶음 그대로, 맞는 줄이 없는 묶음은 빠진다), 커서는 머리 줄·빈 줄을 건너뛴다,
--   Enter는 그 세션으로 (porchr.action("session.switch")), Ctrl+T는 그 세션을 새 탭에 (porchr.action("tab.new", { session })). 창은 화면 가운데, 폭 화면-4를 20~100, 높이는 줄 수 + 5를 화면 - 8까지,
--   테두리 ListBorder, 머리 줄은 폴더 경로(TreeFolder), 세션 줄은 ❯ 상태 이름 (지금) id 8자
-- 최근 세션 (`session.recent`, 시작 화면 r): 폴더로 묶지 않고 최근 활동 순 (맨 위가 직전 세션), 줄마다 폴더. 글자로 거르기·Enter·Ctrl+T는 세션 고르기와 같다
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
  hint = L("↑↓ 고르기 · Enter 바꾸기 · Ctrl+T 새 탭에 · 글자로 거르기 · Esc 닫기", "↑↓ choose · Enter switch · Ctrl+T in a new tab · type to filter · Esc close"),
  current_tag = L(" (지금)", " (current)"),
  rename_title = L(" 세션 이름 바꾸기 %s ", " Rename session %s "),
  rename_hint = L("Enter 바꾸기 · 비우고 Enter면 자동 이름으로 · Esc 그만두기", "Enter rename · empty Enter: back to the automatic name · Esc cancel"),
  no_sessions = L("세션이 없다", "No sessions"),
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("세션 고르기 닫기", "Close the session picker"),
  key_choose = L("세션 고르기: 커서 줄 세션으로", "Session picker: switch to the cursor line"),
  key_extra = L("세션 고르기: 커서 줄 세션을 새 탭에", "Session picker: open the cursor line in a new tab"),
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

-- 최근 세션 고르기 창의 글 (키 설명은 그 창의 것으로)
local RTEXT = setmetatable({
  title = L(" 최근 세션 (%d개) ", " Recent sessions (%d) "),
  key_close = L("최근 세션 닫기", "Close recent sessions"),
  key_choose = L("최근 세션: 커서 줄 세션으로", "Recent sessions: switch to the cursor line"),
  key_extra = L("최근 세션: 커서 줄 세션을 새 탭에", "Recent sessions: open the cursor line in a new tab"),
  key_prev = L("최근 세션: 위 줄", "Recent sessions: line above"),
  key_next = L("최근 세션: 아래 줄", "Recent sessions: line below"),
  key_half_down = L("최근 세션: 반 화면 아래", "Recent sessions: half a page down"),
  key_half_up = L("최근 세션: 반 화면 위", "Recent sessions: half a page up"),
  key_first = L("최근 세션: 맨 위", "Recent sessions: first line"),
  key_last = L("최근 세션: 맨 아래", "Recent sessions: last line"),
  key_none = L("최근 세션: 거르는 글은 끝에만 쓴다", "Recent sessions: the filter is typed at its end only"),
  key_erase = L("최근 세션: 거르는 글 한 글자 지우기", "Recent sessions: erase a filter character"),
  key_erase_word = L("최근 세션: 거르는 글 낱말 지우기", "Recent sessions: erase a filter word"),
  key_erase_all = L("최근 세션: 거르는 글 모두 지우기", "Recent sessions: clear the filter"),
}, { __index = TEXT })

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

-- 묶음의 폴더: main은 제 폴더, sub는 main의 폴더 (트리처럼. main이 목록에 없으면 제 폴더)
local function group_folder(i, by)
  local p = i.parent_session_id and by[i.parent_session_id]
  if p then return p.cwd or "" end
  return i.cwd or ""
end

-- 폴더로 묶은 줄: 묶음 목록 { { folder, rows = { 세션, … } }, … }과 고를 수 있는 세션(묶음 차례대로, 커서는 이 번호).
-- 거르는 글이 이름·제 폴더·묶음 폴더·id에 든 세션만 (대소문자 무시, 앞뒤 빈칸 무시), 맞는 세션이 없는 묶음은 빠진다
function M.groups(list, filter)
  local by = {}
  for _, i in ipairs(list) do by[i.session_id] = i end
  local f = C.lower(C.trim(filter or ""))
  local groups, at, flat = {}, {}, {}
  for _, i in ipairs(M.ordered(list)) do
    local folder = group_folder(i, by)
    if f == "" or C.lower(C.label(i) .. " " .. (i.cwd or "") .. " " .. folder .. " " .. i.session_id):find(f, 1, true) then
      local g = at[folder]
      if not g then
        g = { folder = folder, rows = {} }
        at[folder] = g
        groups[#groups + 1] = g
      end
      g.rows[#g.rows + 1] = i
    end
  end
  for _, g in ipairs(groups) do
    for _, i in ipairs(g.rows) do flat[#flat + 1] = i end
  end
  return groups, flat
end

local function rows_of(w) return M.groups(P.sessions() or {}, w:text()) end

-- 세션 한 줄: 커서 표시, 상태, 이름(출처 아이콘), (지금), id 8자 (폭에 맞춘다. 폴더는 묶음의 머리 줄에)
function M.session_line(i, selected, width)
  local current = i.current
  local c = { { selected and "❯ " or "  ", "PickerCursor" }, C.state_chunk(i) }
  local name_hl = current and "PickerCurrent" or (selected and { bold = true } or nil)
  -- 지우는 중인 세션은 흐리게 (바꾸면 엔진이 알리기만 한다)
  if i.deleting and not current then name_hl = "Dim" end
  local used = 2 + 3
  local tag = current and TEXT.current_tag or ""
  local room = math.max(sat(width - (used + W(tag))), 4)
  local name_w = math.min(math.max(math.floor(room * 3 / 5), 8), room)
  local name = trunc(C.label_with_icon(i), name_w)
  c[#c + 1] = name_hl and { name, name_hl } or { name }
  c[#c + 1] = { tag, "TreeCurrent" }
  local tail = "  " .. C.short(i.session_id)
  c[#c + 1] = { trunc(tail, sat(width - (used + W(tag) + W(name)))), "Dim" }
  return c
end

local picker
picker = pick_win.new({
  name = "session_pick",
  prefix = TEXT.filter,
  text = TEXT,
  count = function(w)
    local _, rows = rows_of(w)
    return #rows
  end,
  render = function(w)
    local sw, sh = C.screen()
    local width = math.min(math.max(sat(sw - 4), 20), 100)
    local groups, rows = rows_of(w)
    local inner_w = sat(width - 4)
    w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
    -- 화면 줄: 묶음마다 (앞 묶음 뒤 빈 줄) 머리 줄, 세션 줄. at[k + 1] = 세션 k(커서 번호, 0부터)의 화면 줄 (1부터)
    -- head_of[n] = 화면 줄 n이 든 묶음의 머리 줄
    local lines, at, head_of = {}, {}, {}
    for gi, g in ipairs(groups) do
      if gi > 1 then lines[#lines + 1] = { { "" } } end
      lines[#lines + 1] = { { C.truncate_left(C.home_short(g.folder), inner_w), "TreeFolder" } }
      local head = #lines
      head_of[head] = head
      for _, i in ipairs(g.rows) do
        at[#at + 1] = #lines + 1
        lines[#lines + 1] = i
        head_of[#lines] = head
      end
    end
    -- 화면 줄 n → 그 세션의 커서 번호 (0부터)
    local pick_of = {}
    for k, n in ipairs(at) do pick_of[n] = k - 1 end
    -- 목록 높이: 3줄까지는 남기되 낮은 화면에서는 창이 잘려 보이는 줄(화면 - 테두리 둘·거르는 줄)까지만 (커서 줄이 늘 보이게)
    local list_h = math.min(math.max(#lines, 1), math.max(sat(sh - 8), 3), math.max(sat(sh - 3), 1))
    local h = math.min(list_h + 5, sh)
    -- 커서 줄이 보이게: 넘치면 커서 줄이 맨 아래 (묶음 첫 줄이면 그 머리 줄이 바로 위에 보인다). 마우스로 누른 뒤(w.hold, 키·바퀴면 풀린다)는
    -- 맨 위 줄을 지킨다 (누른 줄이 밀리지 않게: 두 번 누르기의 둘째가 같은 세션에)
    local cur = at[w.cursor + 1] or 1
    -- 맨 위 줄 t 다음 줄이 그 묶음 머리 줄로 바뀌어 그려지나 (아래)
    local function covered(t)
      local n = t + 1
      local l = lines[n]
      return t > 0 and list_h > 1 and l ~= nil and l.session_id ~= nil and head_of[n] ~= n and head_of[n + 1] == head_of[n]
    end
    local top = sat(cur - list_h)
    if w.hold then
      top = math.max(math.min(w.top or 0, sat(#lines - list_h)), top)
      if top > cur - 1 then top = sat(cur - 1) end
      if top == cur - 1 and covered(top) then top = sat(top - 1) end
    end
    w.top = top
    local out = {}
    if #rows == 0 then out[1] = { { "  " .. TEXT.none, "Dim" } } end
    local shown = 0
    for n = top + 1, math.min(top + list_h, #lines) do
      local l = lines[n]
      -- 맨 위 줄이 묶음 가운데면 그 자리에 그 묶음의 머리 줄 (넘쳐 머리 줄이 위로 밀려나도 보이는 세션의 폴더가 보이게. 커서 줄은 늘 아래에 있다)
      -- (다음 줄도 같은 묶음일 때만: 앞 묶음의 끝 세션이면 머리 줄만 홀로 남는다)
      if n == top + 1 and top > 0 and list_h > 1 and l.session_id and head_of[n] ~= n and head_of[n + 1] == head_of[n] then
        out[#out + 1] = lines[head_of[n]]
      elseif l.session_id then
        local line = M.session_line(l, n == cur, inner_w)
        -- 마우스로 누른 줄의 세션 (pick_win의 on_click): 커서 번호
        line.data = { pick = pick_of[n] }
        out[#out + 1] = line
        shown = shown + 1
      else
        out[#out + 1] = l
      end
    end
    -- 반 화면(Ctrl+D/U)은 보이는 세션 줄 수의 절반 (커서는 세션 줄만 센다)
    w.shown = math.max(shown, 1)
    out[#out + 1] = { { "" } }
    out[#out + 1] = { { trunc(TEXT.hint, inner_w), "FloatHint" } }
    P.buf.set_lines(w.buf, out)
    P.win.set_config(w.name, {
      float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
      title = { { string.format(TEXT.title, #(P.sessions() or {})) } },
    })
  end,
  choose = function(w)
    local _, rows = rows_of(w)
    if #rows == 0 then return end
    local i = rows[math.min(w.cursor, #rows - 1) + 1]
    w:close()
    P.action("session.switch", { id = i.session_id })
  end,
  keys = {
    -- 커서 줄 세션을 새 탭에 (트리 t와 같다)
    ["<C-t>"] = function(w)
      local _, rows = rows_of(w)
      if #rows == 0 then return end
      local i = rows[math.min(w.cursor, #rows - 1) + 1]
      w:close()
      P.action("tab.new", { session = i.session_id })
    end,
  },
})
M.picker = picker

-- 세션 목록이 바뀌면 다시 그린다 (상태·이름·차례)
P.on_ui("sessions", function() picker:render() end)

P.action.register("session.pick", function()
  if picker:is_open() then return picker:close() end
  picker:open()
end, { desc = L("세션 고르기", "Pick a session"), count = false })

-- ── 최근 세션 (porchr#79 시작 화면 r) ──

-- 최근 활동 순 (updated_ts, 없으면 created_ts. 같으면 코어가 준 차례): 맨 위가 직전 세션. 글자로 거른다 (이름·폴더·id, 대소문자 무시)
function M.recent(list, filter)
  local f = C.lower(C.trim(filter or ""))
  local v = {}
  for k, i in ipairs(list) do
    if f == "" or C.lower(C.label(i) .. " " .. (i.cwd or "") .. " " .. i.session_id):find(f, 1, true) then
      v[#v + 1] = { i = i, k = k }
    end
  end
  table.sort(v, function(a, b)
    local ta, tb = a.i.updated_ts or a.i.created_ts or 0, b.i.updated_ts or b.i.created_ts or 0
    if ta ~= tb then return ta > tb end
    return a.k < b.k
  end)
  local out = {}
  for _, x in ipairs(v) do out[#out + 1] = x.i end
  return out
end

local function recent_rows(w) return M.recent(P.sessions() or {}, w:text()) end

-- 최근 세션 한 줄: 세션 고르기의 줄 뒤에 폴더 (묶음 머리 줄이 없으니)
local function recent_line(i, selected, width)
  local folder = "  " .. C.home_short(i.cwd or "")
  local line = M.session_line(i, selected, sat(width - math.min(W(folder), math.floor(width / 3))))
  line[#line + 1] = { trunc(folder, math.floor(width / 3)), "TreeFolder" }
  return line
end

local recent
recent = pick_win.new({
  name = "session_recent",
  prefix = TEXT.filter,
  text = RTEXT,
  count = function(w) return #recent_rows(w) end,
  render = function(w)
    local sw, sh = C.screen()
    local width = math.min(math.max(sat(sw - 4), 20), 100)
    local rows = recent_rows(w)
    local inner_w = sat(width - 4)
    w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
    local list_h = math.min(math.max(#rows, 1), math.max(sat(sh - 8), 3), math.max(sat(sh - 3), 1))
    local h = math.min(list_h + 5, sh)
    local top = sat(w.cursor + 1 - list_h)
    if w.hold then
      top = math.max(math.min(w.top or 0, sat(#rows - list_h)), top)
      if top > w.cursor then top = w.cursor end
    end
    w.top = top
    local out = {}
    if #rows == 0 then out[1] = { { "  " .. TEXT.none, "Dim" } } end
    for n = top + 1, math.min(top + list_h, #rows) do
      local line = recent_line(rows[n], n - 1 == w.cursor, inner_w)
      line.data = { pick = n - 1 }
      out[#out + 1] = line
    end
    w.shown = math.max(math.min(list_h, #rows), 1)
    out[#out + 1] = { { "" } }
    out[#out + 1] = { { trunc(TEXT.hint, inner_w), "FloatHint" } }
    P.buf.set_lines(w.buf, out)
    P.win.set_config(w.name, {
      float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
      title = { { string.format(RTEXT.title, #(P.sessions() or {})) } },
    })
  end,
  choose = function(w)
    local rows = recent_rows(w)
    if #rows == 0 then return end
    local i = rows[math.min(w.cursor, #rows - 1) + 1]
    w:close()
    P.action("session.switch", { id = i.session_id })
  end,
  keys = {
    ["<C-t>"] = function(w)
      local rows = recent_rows(w)
      if #rows == 0 then return end
      local i = rows[math.min(w.cursor, #rows - 1) + 1]
      w:close()
      P.action("tab.new", { session = i.session_id })
    end,
  },
})
M.recent_picker = recent

P.on_ui("sessions", function() recent:render() end)

P.action.register("session.recent", function()
  if recent:is_open() then return recent:close() end
  recent:open()
end, { desc = L("최근 세션 (최근 활동 순)", "Recent sessions (most recent activity first)"), count = false })

-- ── 이름 바꾸기 ──

local RENAME = "session_rename"
local rbuf = P.buf.create()
local editing -- { id, before, user }

-- 앞뒤 빈칸을 뗀다 (유니코드 빈칸도: 옮기기 전 엔진과 같은 Rust trim)
local trim = C.trim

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
  -- 포커스를 받지 못한 채 떠 있지 않게 (pick_win.lua와 같다): 다음 고리에도 포커스가 없으면 그만둔다
  local e = editing
  P.timer.start(0, function()
    if editing == e and (P.state() or {}).focus ~= RENAME then rename_close() end
  end)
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
  if id == nil then return P.notify(TEXT.no_sessions) end
  M.rename(id)
end, { desc = L("세션 이름 바꾸기", "Rename session"), count = false })

-- 지금 이름 바꾸기 창 (읽기만: 시험이 본다): { id, before } | nil
function M.renaming() return editing and { id = editing.id, before = editing.before } or nil end

return M
