-- porchr-code pickers: 보낸 글 찾기 창 (`search.history`, 플러그인 API 3). 사용자가 보낸 글에서 찾아 입력창에 넣는다 (보내지 않는다).
-- 목록은 porchr.fetch("prompt_history") (코어가 받은 글만: 보내지 않은 글·다른 세션이나 에이전트가 보낸 글은 없다).
--
-- - 위에 입력 줄, 아래 보낸 글 줄 (지금 세션의 글이 먼저, 그다음 다른 세션의 글, 새 것부터). 열면 바로 묻고, 치고 150ms 멈추면 그 말로
--   다시 묻는다 (늦게 온 옛 답은 버린다). 말은 세션 찾기와 같은 뜻 (띄어 쓴 말은 모두 든 것)
-- - 범위: 모든 세션(처음) → 이 폴더(지금 세션과 폴더가 같은 세션) → 이 세션, 창 안 Ctrl+T로 다음 범위 (세션 찾기 창과 같은 키)
-- - Ctrl+N/P·↑↓ 옮기기, Enter 입력창에 넣기(porchr.action("input.set"): 그 글에 붙여 보낸 그림도 같은 번호로, 붙어 있던 그림은 그것으로 통째로), Esc 닫기.
--   열 때마다 처음 범위·빈 말로 (Claude Code의 Ctrl+R 창과 같다)
-- - 줄: ❯ 시각 세션 이름 글. 여러 줄 글은 한 줄로 (줄바꿈 자리에 ↵)
local P = porchr
local C = require("porchr_code.pickers.common")
local pick_win = require("porchr_code.pickers.pick_win")
local L, W, sat, trunc = C.L, C.W, C.sat, C.trunc

local TEXT = {
  title = L(" 보낸 글 찾기 · %s (%s) ", " Sent message search · %s (%s) "),
  scopes = {
    all = L("모든 세션", "All sessions"),
    folder = L("이 폴더", "This folder"),
    session = L("이 세션", "This session"),
  },
  prompt = L("찾기 › ", "Search › "),
  loading = L("읽는 중…", "Loading…"),
  nothing = L("보낸 글이 없다", "No sent messages"),
  no_match = L("맞는 글이 없다", "No matching message"),
  more = L("· %d개보다 더 있다 (말을 더 붙여 좁힌다)", "· More than %d (add words to narrow down)"),
  indexing = L("· 코어가 색인을 따라잡는 중이라 덜 찾았을 수 있다", "· The core is still catching up on the index, so some may be missing"),
  hint = L("Enter 입력창에 넣기 · Ctrl+T 범위 (다음: %s) · Esc 닫기 · %s", "Enter put in input · Ctrl+T scope (next: %s) · Esc close · %s"),
  key_close = L("보낸 글 찾기 닫기", "Close sent message search"),
  key_choose = L("보낸 글 찾기: 커서 줄을 입력창에 넣기", "Sent message search: put the cursor line in the input box"),
  key_prev = L("보낸 글 찾기: 위 줄", "Sent message search: line above"),
  key_next = L("보낸 글 찾기: 아래 줄", "Sent message search: line below"),
  key_half_down = L("보낸 글 찾기: 반 화면 아래", "Sent message search: half a page down"),
  key_half_up = L("보낸 글 찾기: 반 화면 위", "Sent message search: half a page up"),
  key_first = L("보낸 글 찾기: 맨 위", "Sent message search: first line"),
  key_last = L("보낸 글 찾기: 맨 아래", "Sent message search: last line"),
  key_none = L("보낸 글 찾기: 찾는 말은 끝에만 쓴다", "Sent message search: the query is typed at its end only"),
  key_erase = L("보낸 글 찾기: 찾는 말 한 글자 지우기", "Sent message search: erase a query character"),
  key_erase_word = L("보낸 글 찾기: 찾는 말 낱말 지우기", "Sent message search: erase a query word"),
  key_erase_all = L("보낸 글 찾기: 찾는 말 모두 지우기", "Sent message search: clear the query"),
  key_extra = L("보낸 글 찾기: 다음 범위 (모든 세션 → 이 폴더 → 이 세션)", "Sent message search: next scope (all sessions → this folder → this session)"),
}

local M = { text = TEXT }

-- 치고 이만큼 멈추면 묻는다
M.DEBOUNCE = 150
-- 범위 차례 (Ctrl+T)
local ORDER = { "all", "folder", "session" }
local NEXT = { all = "folder", folder = "session", session = "all" }

-- 창이 열려 있는 동안의 것: 범위, 받은 글, 받았나(loaded), 물은 차례 번호(gen)
local st = { scope = "all", items = {}, more = false, indexing = false, err = nil, loaded = false, gen = 0, timer = nil }
M.state = st

local win

-- 한 줄로 (줄바꿈 자리에 ↵)
local function one_line(s)
  return ((s or ""):gsub("\r?\n", " ↵ "))
end

local function label_of(item, by)
  local s = by[item.session_id]
  if s then return C.label_with_icon(s) end
  return item.title or C.short(item.session_id)
end

local function render(w)
  local sw, sh = C.screen()
  local width = math.min(math.min(math.max(sat(sw - 4), 20), 120), sw)
  local h = math.min(math.max(sat(sh - 4), 6), sh)
  local inner_w = sat(width - 4)
  local notes = {}
  if st.more then notes[#notes + 1] = string.format(TEXT.more, #st.items) end
  if st.indexing then notes[#notes + 1] = TEXT.indexing end
  local list_h = math.max(sat(h - 5 - #notes), 1)
  w.shown = list_h
  local n = #st.items
  w.cursor = math.min(w.cursor, math.max(n - 1, 0))
  local cursor = w.cursor
  local out = {}
  if st.err then
    out[1] = { { trunc("  " .. st.err, inner_w), "Warn" } }
  elseif n == 0 then
    local msg = TEXT.loading
    if st.loaded then msg = C.trim(w:text()) == "" and TEXT.nothing or TEXT.no_match end
    out[1] = { { trunc("  " .. msg, inner_w), "Dim" } }
  else
    local by = {}
    for _, i in ipairs(P.sessions() or {}) do by[i.session_id] = i end
    local name_w = 0
    for _, it in ipairs(st.items) do name_w = math.max(name_w, W(label_of(it, by))) end
    name_w = math.min(math.max(name_w, 6), 16)
    -- 글이 20칸은 되게: 모자라면 시각을 빼고, 그래도 모자라면 세션 이름을 뺀다
    local function lead(t, nm) return 2 + (t and 13 or 0) + (nm and name_w + 2 or 0) end
    local with_time, with_name = true, true
    if sat(inner_w - lead(true, true)) < 20 then with_time = false end
    if sat(inner_w - lead(false, true)) < 16 then with_name = false end
    local room = math.max(sat(inner_w - lead(with_time, with_name)), 4)
    local top = math.max(math.min(w.top, cursor), sat(cursor - (list_h - 1)))
    for k = top, math.min(top + list_h, n) - 1 do
      local it = st.items[k + 1]
      local selected = k == cursor
      local c = { selected and { "❯ ", "PickerCursor" } or { "  " } }
      if with_time then c[#c + 1] = { C.local_time(it.ts) .. "  ", "Dim" } end
      if with_name then
        local nm = trunc(label_of(it, by), name_w)
        c[#c + 1] = { nm .. string.rep(" ", sat(name_w - W(nm))) .. "  ", "PickerPrompt" }
      end
      c[#c + 1] = selected and { trunc(one_line(it.text), room), { bold = true } } or { trunc(one_line(it.text), room) }
      -- 마우스로 누른 줄의 항목 (pick_win의 on_click)
      c.data = { pick = k }
      out[#out + 1] = c
    end
    w.top = top
  end
  while #out < list_h do out[#out + 1] = { { "" } } end
  for _, line in ipairs(notes) do out[#out + 1] = { { trunc(line, inner_w), "Dim" } } end
  out[#out + 1] = { { "" } }
  local count = n == 0 and "0/0" or string.format("%d/%d", cursor + 1, n)
  out[#out + 1] = { { trunc(string.format(TEXT.hint, TEXT.scopes[NEXT[st.scope]], count), inner_w), "FloatHint" } }
  P.buf.set_lines(w.buf, out)
  local total = st.loaded and (tostring(n) .. (st.more and "+" or "")) or "…"
  P.win.set_config(w.name, {
    float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
    title = { { string.format(TEXT.title, TEXT.scopes[st.scope], total) } },
  })
end

local function stop_timer()
  if st.timer then
    P.timer.stop(st.timer)
    st.timer = nil
  end
end

-- 묻기: 지금 범위·말로 (늦게 온 옛 답은 버린다: 물을 때마다 차례 번호를 올린다)
local function fire()
  stop_timer()
  st.gen = st.gen + 1
  local gen = st.gen
  local q = win and win:text() or ""
  P.fetch("prompt_history", { scope = st.scope, query = C.trim(q) ~= "" and q or nil }, function(ok, v)
    if gen ~= st.gen or not (win and win:is_open()) then return end
    if ok and type(v) == "table" then
      st.items, st.more, st.indexing, st.err = v.items or {}, v.more == true, v.indexing == true, nil
    else
      st.items, st.more, st.indexing, st.err = {}, false, false, tostring(v)
    end
    st.loaded = true
    win.cursor, win.top = 0, 0
    win:render()
  end)
end
M.fire = fire

-- 치고 멈추면 묻는다 (다시 치면 다시 잰다)
local function later()
  stop_timer()
  st.timer = P.timer.start(M.DEBOUNCE, function()
    st.timer = nil
    fire()
  end)
end

win = pick_win.new({
  name = "history_search",
  prefix = TEXT.prompt,
  ellipsis = true,
  text = TEXT,
  count = function() return #st.items end,
  render = render,
  on_change = function() later() end,
  choose = function(w)
    local n = #st.items
    if n == 0 then return end
    local it = st.items[math.min(w.cursor, n - 1) + 1]
    w:close()
    stop_timer()
    st.gen = st.gen + 1
    -- 고른 글의 그림으로 통째로: 그림 없이 보낸 글이면 빈 목록 (쓰던 글에 붙인 그림을 데려가지 않는다. images가 없으면 엔진은 그림을 둔다)
    P.action("input.set", { text = it.text, images = it.images or {} })
  end,
  cancel = function()
    stop_timer()
    st.gen = st.gen + 1
  end,
  keys = {
    ["<C-t>"] = function(w)
      st.scope = NEXT[st.scope]
      w.cursor, w.top = 0, 0
      fire()
      w:render()
    end,
  },
})
M.win = win
M.scopes = ORDER

-- 연다: 처음 범위(모든 세션)·빈 말로 바로 묻는다
function M.open()
  if win:is_open() then return win:render() end
  st.scope, st.items, st.more, st.indexing, st.err, st.loaded = "all", {}, false, false, nil, false
  win:open("")
  fire()
end

-- 세션 목록이 바뀌면 다시 그린다 (세션 이름)
P.on_ui("sessions", function() if win:is_open() then win:render() end end)

P.action.register("search.history", function() M.open() end, { desc = L("보낸 글 찾기", "Search sent messages"), count = false })

return M
