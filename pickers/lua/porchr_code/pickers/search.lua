-- porchr-code pickers: 세션 찾기 창 (`search.sessions`, 플러그인 API 3). 세션을 넘어 코어 색인에서 찾는다 (porchr.fetch("search")).
-- 세션 안 찾기(/)는 엔진 찾기 줄이다.
--
-- - 위에 입력 줄, 아래 결과 줄. 치고 150ms 멈추면 묻는다 (빈 말이면 묻지 않고 비운다). 늦게 온 옛 답은 버린다
-- - Ctrl+N/P·↑↓ 옮기기, Enter 가기(porchr.action("search.go")), Esc 닫기, Ctrl+T 이 폴더 아래만 ↔ 모든 세션 (처음은 모든 세션)
-- - 닫아도 말·결과·커서는 남는다: 다시 열면 그대로다 (다시 묻지 않는다. 오류였거나 색인 중이라 덜 찾았거나, 이 폴더 아래만인데 지금 세션의
--   폴더가 지난 결과의 폴더와 다르면 다시 묻는다). porchr-ui를 끄면 사라진다
-- - 세션 id로: 말이 세션 id의 앞 4글자 이상이면 그 세션 줄을 결과 맨 위에 (`porchr ui <id 앞자리>`와 같은 규칙, Ctrl+T 범위를 따른다).
--   Enter로 그 세션으로. 코어에 묻지 않고 치는 대로 바로 보인다 (기록 찾기는 그대로 같이 한다)
-- - `search.sessions{ text }`(엔진 동작 search.sessions_word가 커서 낱말로 부른다): 그 말로 바로 찾는다
-- 그리는 모양은 옮기기 전 엔진 세션 찾기 창 그대로다 (화면 가운데, 폭 화면-4를 20~120, 높이 화면-4, 줄은 ❯ 시각 이름 종류 앞뒤 글, 찾은 말 Search)
local P = porchr
local C = require("porchr_code.pickers.common")
local pick_win = require("porchr_code.pickers.pick_win")
local L, W, sat, trunc = C.L, C.W, C.sat, C.trunc

local TEXT = {
  title = L(" 세션 찾기 · %s ", " Session search · %s "),
  scope_all = L("모든 세션", "All sessions"),
  scope_under = L("%s 아래", "Under %s"),
  scope_only_here = L("이 폴더 아래만", "Only under this folder"),
  prompt = L("찾기 › ", "Search › "),
  more = L("· %d개보다 더 있다 (말을 더 붙여 좁힌다)", "· More than %d (add words to narrow down)"),
  indexing = L("· 코어가 색인을 따라잡는 중이라 덜 찾았을 수 있다", "· The core is still catching up on the index, so some may be missing"),
  kind_session = L("세션", "Session"),
  type = L("찾을 말을 친다 (띄어 쓴 말은 모두 든 것, \"…\"로 묶으면 한 말)", "Type what to find (words separated by spaces must all appear, \"…\" makes a phrase)"),
  searching = L("찾는 중…", "Searching…"),
  nothing = L("찾은 것 없음", "Nothing found"),
  hint = L("Enter 가기 · Ctrl+T %s · Esc 닫기 · %s", "Enter go · Ctrl+T %s · Esc close · %s"),
  kinds = {
    user = L("질문", "user"),
    agent = L("답", "agent"),
    thought = L("생각", "thought"),
    tool = L("도구", "tool"),
    ask = L("질문 창", "ask"),
    board = L("보드", "board"),
    output = L("출력", "output"),
    message = L("받은 글", "message"),
  },
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("세션 찾기 닫기", "Close session search"),
  key_choose = L("세션 찾기: 커서 줄로 가기", "Session search: go to the cursor line"),
  key_prev = L("세션 찾기: 위 줄", "Session search: line above"),
  key_next = L("세션 찾기: 아래 줄", "Session search: line below"),
  key_half_down = L("세션 찾기: 반 화면 아래", "Session search: half a page down"),
  key_half_up = L("세션 찾기: 반 화면 위", "Session search: half a page up"),
  key_first = L("세션 찾기: 맨 위", "Session search: first line"),
  key_last = L("세션 찾기: 맨 아래", "Session search: last line"),
  key_none = L("세션 찾기: 찾는 말은 끝에만 쓴다", "Session search: the query is typed at its end only"),
  key_erase = L("세션 찾기: 찾는 말 한 글자 지우기", "Session search: erase a query character"),
  key_erase_word = L("세션 찾기: 찾는 말 낱말 지우기", "Session search: erase a query word"),
  key_erase_all = L("세션 찾기: 찾는 말 모두 지우기", "Session search: clear the query"),
  key_extra = L("세션 찾기: 이 폴더 아래만 ↔ 모든 세션", "Session search: only under this folder ↔ all sessions"),
}

local M = { text = TEXT }

-- 치고 이만큼 멈추면 묻는다
M.DEBOUNCE = 150
-- 세션 id 앞자리로 볼 최소 글자 수 (코어 resolve와 같다)
local ID_MIN = 4

-- 닫아도 남는 것: 범위, 결과, 보이는 결과가 무엇으로 찾은 것인가(shown), 마지막으로 물은 것(asked)과 차례 번호(gen)
local st = { scope = "all", hits = {}, more = false, indexing = false, err = nil, shown = nil, asked = nil, gen = 0, text = "", timer = nil }
M.state = st

local win

local function query()
  if win and win:is_open() then return win:text() end
  return st.text
end

-- 지금 세션의 폴더
local function cwd_now()
  local c = C.current()
  return c and c.cwd or (P.state() or {}).cwd or "/"
end

-- 지금 말·범위로 물으면 무엇으로 찾은 결과가 되나
local function wanted(cwd)
  return { query = query(), scope = st.scope, cwd = st.scope == "here" and cwd or nil }
end
local function same(a, b) return a ~= nil and b ~= nil and a.query == b.query and a.scope == b.scope and a.cwd == b.cwd end

-- 폴더가 그 폴더와 같거나 그 아래 (경로 조각 단위)
local function under(path, base)
  if path == base then return true end
  local pre = base:sub(-1) == "/" and base or (base .. "/")
  return path:sub(1, #pre) == pre
end

-- 말이 세션 id 앞자리면 그 세션들: 빈칸 없는 한 말, 4글자 이상, 대소문자 무시, 이 폴더 아래만이면 그 아래 세션만, 최근에 움직인 것이 위
function M.id_matches(q, cwd)
  q = C.lower(C.trim(q))
  if (utf8.len(q) or #q) < ID_MIN or C.has_space(q) then return {} end
  local list = P.sessions() or {}
  local at, v = {}, {}
  for k, i in ipairs(list) do
    at[i] = k
    if C.lower(i.session_id):sub(1, #q) == q and (st.scope == "all" or under(i.cwd or "", cwd)) then v[#v + 1] = i end
  end
  table.sort(v, function(a, b)
    local ta, tb = a.updated_ts or a.created_ts or 0, b.updated_ts or b.created_ts or 0
    if ta ~= tb then return ta > tb end
    return at[a] < at[b]
  end)
  return v
end

-- 결과의 종류 글 (서브에이전트 안쪽이면 ↳)
function M.kind_label(h)
  local name = TEXT.kinds[h.kind] or "?"
  if h.parent_tool_call_id ~= nil then return "↳" .. name end
  return name
end

-- 줄: 세션 id 줄 → 기록 결과. 줄마다 { name, kind, hit, session = id 줄의 세션 id }
local function rows_now()
  local cwd = cwd_now()
  local typed = utf8.len(C.trim(query())) or 0
  local out = {}
  for _, i in ipairs(M.id_matches(query(), cwd)) do
    out[#out + 1] = {
      name = C.label_with_icon(i),
      kind = TEXT.kind_session,
      session = i.session_id,
      hit = { ts = i.updated_ts or i.created_ts or 0, snippet = i.session_id .. "  " .. C.home_short(i.cwd or ""), matches = { { start = 0, ["end"] = typed } } },
    }
  end
  local ids = #out
  local by = {}
  for _, i in ipairs(P.sessions() or {}) do by[i.session_id] = i end
  for _, h in ipairs(st.hits) do
    local s = by[h.session_id]
    out[#out + 1] = { name = s and C.label_with_icon(s) or h.title or C.short(h.session_id), kind = M.kind_label(h), hit = h }
  end
  return out, ids
end

-- 앞뒤 글 조각: 찾은 말은 Search로 칠한다. 처음 찾은 곳의 끝까지가 칸을 넘으면 앞을 자른다 (…)
function M.snippet_chunks(hit, room, base)
  local chars = {}
  for _, c in utf8.codes(hit.snippet or "") do chars[#chars + 1] = utf8.char(c) end
  local matches = hit.matches or {}
  local function painted(i)
    for _, m in ipairs(matches) do
      if m.start <= i and i < m["end"] then return true end
    end
    return false
  end
  local function width(a, b)
    local n = 0
    for k = a + 1, math.min(b, #chars) do n = n + W(chars[k]) end
    return n
  end
  local out = {}
  local function push(t, hl) out[#out + 1] = hl and { t, hl } or { t } end
  local from = 0
  local first
  for _, m in ipairs(matches) do
    if not first or m.start < first.start then first = m end
  end
  if first then
    if width(0, first["end"]) + 1 > room then
      local before = width(0, first.start)
      local skip_w = 0
      while from < first.start and before - skip_w > 10 do
        skip_w = skip_w + W(chars[from + 1])
        from = from + 1
      end
      push("…", base)
    end
  end
  local lead = from > 0 and 1 or 0
  local total = width(from, #chars) + lead
  local limit = sat((total > room and sat(room - 1) or room) - lead)
  local used, cur, cur_painted = 0, "", false
  for k = from, #chars - 1 do
    local cw = W(chars[k + 1])
    if used + cw > limit then break end
    used = used + cw
    local p = painted(k)
    if p ~= cur_painted and cur ~= "" then
      push(cur, cur_painted and "Search" or base)
      cur = ""
    end
    cur_painted = p
    cur = cur .. chars[k + 1]
  end
  if cur ~= "" then push(cur, cur_painted and "Search" or base) end
  if total > room then push("…", base) end
  return out
end

local function render(w)
  local sw, sh = C.screen()
  local width = math.min(math.min(math.max(sat(sw - 4), 20), 120), sw)
  local h = math.min(math.max(sat(sh - 4), 6), sh)
  local inner_w = sat(width - 4)
  local scope
  if st.scope == "all" then
    scope = TEXT.scope_all
  else
    local rest = string.format(TEXT.title, string.format(TEXT.scope_under, ""))
    local room = math.max(sat(inner_w + 2 - W(rest)), 8)
    scope = string.format(TEXT.scope_under, C.truncate_left(C.home_short(cwd_now()), room))
  end
  local notes = {}
  if st.more then notes[#notes + 1] = string.format(TEXT.more, #st.hits) end
  if st.indexing then notes[#notes + 1] = TEXT.indexing end
  local list_h = math.max(sat(h - 5 - #notes), 1)
  w.shown = list_h
  local rows, ids = rows_now()
  local n = #rows
  w.cursor = math.min(w.cursor, math.max(n - 1, 0))
  local cursor = w.cursor
  local out = {}
  local q = query()
  if st.err and ids == 0 then
    out[1] = { { trunc("  " .. st.err, inner_w), "Warn" } }
  elseif n == 0 then
    local msg
    if C.trim(q) == "" then
      msg = TEXT.type
    elseif st.shown == nil then
      msg = TEXT.searching
    else
      msg = TEXT.nothing
    end
    out[1] = { { trunc("  " .. msg, inner_w), "Dim" } }
  else
    local name_w, kind_w = 0, 0
    for _, r in ipairs(rows) do
      name_w = math.max(name_w, W(r.name))
      kind_w = math.max(kind_w, W(r.kind))
    end
    name_w = math.min(math.max(name_w, 6), 16)
    -- 앞뒤 글이 20칸은 되게: 모자라면 시각을 빼고, 그래도 모자라면 세션 이름을 뺀다
    local function lead(t, nm) return 2 + (t and 13 or 0) + (nm and name_w + 2 or 0) + kind_w + 2 end
    local with_time, with_name = true, true
    if sat(inner_w - lead(true, true)) < 20 then with_time = false end
    if sat(inner_w - lead(false, true)) < 16 then with_name = false end
    local room = math.max(sat(inner_w - lead(with_time, with_name)), 4)
    local top = math.max(math.min(w.top, cursor), sat(cursor - (list_h - 1)))
    for k = top, math.min(top + list_h, n) - 1 do
      local r = rows[k + 1]
      local selected = k == cursor
      local c = { selected and { "❯ ", "PickerCursor" } or { "  " } }
      if with_time then c[#c + 1] = { C.local_time(r.hit.ts) .. "  ", "Dim" } end
      if with_name then
        local nm = trunc(r.name, name_w)
        c[#c + 1] = { nm .. string.rep(" ", sat(name_w - W(nm))) .. "  ", "PickerPrompt" }
      end
      c[#c + 1] = { r.kind .. string.rep(" ", sat(kind_w - W(r.kind))) .. "  ", "Dim" }
      for _, x in ipairs(M.snippet_chunks(r.hit, room, selected and { bold = true } or nil)) do c[#c + 1] = x end
      -- 마우스로 누른 줄의 항목 (pick_win의 on_click)
      c.data = { pick = k }
      out[#out + 1] = c
    end
    w.top = top
  end
  while #out < list_h do out[#out + 1] = { { "" } } end
  for _, line in ipairs(notes) do out[#out + 1] = { { trunc(line, inner_w), "Dim" } } end
  out[#out + 1] = { { "" } }
  local other = st.scope == "all" and TEXT.scope_only_here or TEXT.scope_all
  local count = n == 0 and "0/0" or string.format("%d/%d", cursor + 1, n)
  out[#out + 1] = { { trunc(string.format(TEXT.hint, other, count), inner_w), "FloatHint" } }
  P.buf.set_lines(w.buf, out)
  P.win.set_config(w.name, {
    float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
    title = { { string.format(TEXT.title, scope) } },
  })
end

-- 묻기 (늦게 온 옛 답은 버린다: 물을 때마다 차례 번호를 올린다). 빈 말이면 묻지 않고 비운다
local function fire()
  if st.timer then
    P.timer.stop(st.timer)
    st.timer = nil
  end
  st.gen = st.gen + 1
  local q = query()
  if C.trim(q) == "" then
    st.hits, st.more, st.indexing, st.err, st.shown, st.asked = {}, false, false, nil, nil, nil
    if win then win.cursor, win.top = 0, 0 end
    if win then win:render() end
    return
  end
  local want = wanted(cwd_now())
  st.asked = want
  local gen = st.gen
  P.fetch("search", { query = want.query, cwd = want.cwd }, function(ok, v)
    if gen ~= st.gen or not st.asked then return end
    if ok and type(v) == "table" then
      st.hits, st.more, st.indexing, st.err = v.hits or {}, v.more == true, v.indexing == true, nil
    else
      st.hits, st.more, st.indexing, st.err = {}, false, false, tostring(v)
    end
    st.shown = st.asked
    if win then
      win.cursor, win.top = 0, 0
      win:render()
    end
  end)
end
M.fire = fire

-- 치고 멈추면 묻는다 (다시 치면 다시 잰다)
local function later()
  if st.timer then P.timer.stop(st.timer) end
  st.timer = P.timer.start(M.DEBOUNCE, function()
    st.timer = nil
    fire()
  end)
end

local function stop_timer()
  if st.timer then
    P.timer.stop(st.timer)
    st.timer = nil
  end
end

win = pick_win.new({
  name = "session_search",
  prefix = TEXT.prompt,
  -- 창보다 긴 말은 앞을 …로 잘라 끝(커서 쪽)이 보이게 (옮기기 전 엔진 창과 같다)
  ellipsis = true,
  text = TEXT,
  count = function() return #(rows_now()) end,
  render = render,
  on_change = function() later() end,
  choose = function(w)
    local rows, ids = rows_now()
    if #rows == 0 then return end
    local k = math.min(w.cursor, #rows - 1) + 1
    local r = rows[k]
    w:close()
    st.text = w.last_text or ""
    stop_timer()
    if k <= ids then return P.action("session.switch", { id = r.session }) end
    P.action("search.go", { hit = r.hit })
  end,
  -- 닫는다 (말·결과·커서는 남는다). 아직 묻지 않은 말은 묻지 않는다
  cancel = function(w)
    st.text = w.last_text or ""
    stop_timer()
  end,
  keys = {
    ["<C-t>"] = function(w)
      st.scope = st.scope == "all" and "here" or "all"
      w.cursor = 0
      fire()
      w:render()
    end,
  },
})
M.win = win

-- 연다. text가 있으면 그 말로 바로 찾고, 없으면 지난 것 그대로다 (아직 묻지 않은 말이 있거나 오류·색인 중이었거나, 이 폴더 아래만인데
-- 지금 폴더가 지난 결과의 폴더와 다르면 바로 묻는다)
function M.open(text)
  if text then
    local one = tostring(text):gsub("[\r\n]", " ")
    if win:is_open() then
      win:set_text(one)
    else
      win:open(one)
    end
    return fire()
  end
  if win:is_open() then return win:render() end
  win:open(st.text, true)
  local stale
  if C.trim(st.text) == "" then
    stale = st.shown ~= nil
  else
    stale = not same(st.shown, wanted(cwd_now())) or st.err ~= nil or st.indexing
  end
  if stale then fire() end
end

-- 세션 목록이 바뀌면 다시 그린다 (세션 id 줄·이름)
P.on_ui("sessions", function() if win:is_open() then win:render() end end)

P.action.register("search.sessions", function(ctx)
  local text = ctx and ctx.args and ctx.args.text
  M.open(text)
end, { desc = L("세션 찾기 (모든 세션)", "Search sessions (all sessions)"), count = false })

return M
