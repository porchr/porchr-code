-- porchr-code pickers: 고르기 창 porchr.ui.select·글 받는 창 porchr.ui.input (플러그인 API 3, vim.ui 모양).
-- 이 플러그인이 porchr.ui에 놓고, 뒤에 읽은 플러그인이 덮을 수 있다 (목록 창들은 부를 때 porchr.ui.select를 찾는다).
--
-- porchr.ui.select(items, opts, on_choice) → 손잡이 | nil
--   opts: prompt(창 제목, 준 글 그대로: 테두리에 붙이려면 앞뒤 빈칸도), format_item(item) → 글 | { 칸, … }(마지막 칸은 폭이 모자라면 감는다), filter(기본 true: 맨 위 거르기 줄,
--   false면 j k gg G q로 움직인다), hint(아래 안내 줄, 뒤에 `k/n`), empty(줄이 없을 때), cursor(처음 커서 줄, 1부터),
--   detail(item) → Markdown | nil(커서 줄의 미리 보기를 목록 아래에), on_move(item, idx)(키를 받을 때마다 커서 줄로),
--   multi(Tab으로 여럿 고르기: 첫 칸에 ✓·, on_choice는 고른 것들의 표, 고른 것이 없으면 커서 줄 하나),
--   keys = { [키] = fn(item, idx, 손잡이) }(창 안 키를 더한다: 거르기 줄이 있으면 그 글자는 거르는 글이 아니다), col_max(마지막 칸 앞 칸의
--   폭 한도, 기본 24), key(item) → 같은 줄을 가리는 값(update가 커서를 그 줄에 둔다), tail(item) → 목록 끝의 동작 줄인가(update로 커서 줄이
--   없어졌을 때 그 줄에 커서를 두지 않는다)
--   on_choice(item, idx): Enter. Esc·Ctrl+O로 닫거나 다른 고르기 창이 뜨거나 포커스가 나가면 on_choice(nil, nil)
--   손잡이: update(items, opts)(줄과 opts 칸을 바꾼다: 거르는 글·커서는 그대로), close()(on_choice 없이 닫는다), is_open()
-- porchr.ui.input(opts, on_confirm): opts.prompt(글 앞 머리)·default(처음 글). Enter는 on_confirm(글), Esc·포커스가 나가면 on_confirm(nil)
--
-- 그리는 모양은 옮기기 전 엔진 목록 창 그대로다 (화면 가운데, 폭 화면-4를 20~110, 높이 화면-4, 테두리 ListBorder, 커서 줄 ❯ PickerCursor,
-- 첫 칸 흐리게·가운데 칸 PickerPrompt, 커서 줄 마지막 칸 굵게, 아래 안내 줄 FloatHint)
local P = porchr
local W = P.str.width

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  filter = L("거르기 › ", "Filter › "),
  hint = L("↑↓ 고르기 · 글자로 거르기 · Esc 닫기", "↑↓ select · type to filter · Esc close"),
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("고르기 창 닫기", "Close the picker"),
  key_choose = L("고르기 창: 커서 줄 고르기", "Picker: choose the cursor line"),
  key_prev = L("고르기 창: 위 줄", "Picker: line above"),
  key_next = L("고르기 창: 아래 줄", "Picker: line below"),
  key_half_down = L("고르기 창: 반 화면 아래", "Picker: half a page down"),
  key_half_up = L("고르기 창: 반 화면 위", "Picker: half a page up"),
  key_first = L("고르기 창: 맨 위", "Picker: first line"),
  key_last = L("고르기 창: 맨 아래", "Picker: last line"),
  key_none = L("고르기 창: 거르는 글은 끝에만 쓴다", "Picker: the filter is typed at its end only"),
  key_erase = L("고르기 창: 거르는 글 한 글자 지우기", "Picker: erase a filter character"),
  key_erase_word = L("고르기 창: 거르는 글 낱말 지우기", "Picker: erase a filter word"),
  key_erase_all = L("고르기 창: 거르는 글 모두 지우기", "Picker: clear the filter"),
  key_mark = L("고르기 창: 커서 줄 고르기·풀기 (여럿 고르는 창)", "Picker: mark or unmark the cursor line (multi-pick)"),
  key_gg = L("고르기 창: gg 맨 위 (거르기 줄이 없는 창)", "Picker: gg first line (no filter line)"),
  key_extra = L("고르기 창: 그 창이 더한 키", "Picker: a key added by that picker"),
  key_input_close = L("글 받는 창 그만두기", "Cancel the input box"),
}
local MARK_ON, MARK_OFF = "✓", "·"

-- 목록 창 테두리: 떠 있는 창 테두리를 굵게 (옛 엔진 목록 창과 같다)
P.hl.set("ListBorder", { link = "FloatBorder", bold = true, default = true })
-- 미리 보기 위 가름 줄: 떠 있는 창 테두리 색 그대로 (창의 FloatBorder는 ListBorder로 바꿔 그려서 따로 이름)
P.hl.set("ListSeparator", { link = "FloatBorder", default = true })

local M = { text = TEXT, MARK_ON = MARK_ON, MARK_OFF = MARK_OFF }

local NAME = "ui_select"
local INPUT = "ui_input"
-- 보통 떠 있는 창(50) 위, which-key(150)·맨 위 층(200) 밑
local Z = 100
local buf = P.buf.create()
local ibuf = P.buf.create()

-- 지금 고르기 창 (하나만): { items, opts, rows = { {cells, item, i, mark} }, cursor(0부터, 걸러진 줄), top, shown, pending_g, on_choice }
local cur
local cur_input

local function sat(n) return math.max(n, 0) end

-- 엔진의 truncate와 같다: 줄바꿈은 빈칸, 넘치면 …
local function trunc(s, w)
  s = (s or ""):gsub("\n", " ")
  if W(s) <= w then return s end
  if w <= 0 then return "…" end
  return P.str.truncate(s, w, "…")
end

local function cells_of(opts, item)
  local f = opts.format_item
  local v = f and f(item) or item
  if type(v) ~= "table" then v = { tostring(v) } end
  local out = {}
  for i, c in ipairs(v) do out[i] = tostring(c) end
  return out
end

-- 걸러진 줄: 칸을 빈칸으로 이은 글에 거르는 글이 들어 있다 (대소문자 무시, 앞뒤 빈칸 무시)
local function visible(c)
  local f = ""
  if c.opts.filter ~= false then f = P.str.lower(P.str.trim(P.win.get_prompt(NAME) or "")) end
  local out = {}
  for _, r in ipairs(c.rows) do
    local line = table.concat(r.cells, " ")
    if c.opts.multi then line = (r.mark and MARK_ON or MARK_OFF) .. " " .. line end
    if f == "" or P.str.lower(line):find(f, 1, true) then out[#out + 1] = r end
  end
  return out
end

local function build_rows(c, items)
  local old = {}
  for _, r in ipairs(c.rows or {}) do
    if r.mark and c.opts.key then old[c.opts.key(r.item)] = true end
  end
  c.rows = {}
  for i, it in ipairs(items) do
    local r = { cells = cells_of(c.opts, it), item = it, i = i }
    if c.opts.key and old[c.opts.key(it)] then r.mark = true end
    c.rows[#c.rows + 1] = r
  end
  c.items = items
end

local function screen()
  local s = (P.state() or {}).screen or {}
  return s.width or 80, s.height or 24
end

-- 그리기 (옛 엔진 draw_list와 같은 셈)
local function render()
  local c = cur
  if not c then return end
  local sw, sh = screen()
  local w = math.min(math.max(sat(sw - 4), 20), 110)
  local h = math.min(math.max(sat(sh - 4), 6), sh)
  local row, col = math.floor(sat(sh - h) / 2), math.floor(sat(sw - w) / 2)
  local inner_w = sat(w - 4)
  local rows = visible(c)
  local filter_rows = c.opts.filter ~= false and 1 or 0
  local all_h = sat(h - 4 - filter_rows)
  local n = #rows
  c.cursor = math.min(c.cursor, math.max(n - 1, 0))
  local cursor = c.cursor
  local cells = function(r)
    if c.opts.multi then
      local t = { r.mark and MARK_ON or MARK_OFF }
      for _, x in ipairs(r.cells) do t[#t + 1] = x end
      return t
    end
    return r.cells
  end
  local detail = rows[cursor + 1] and c.opts.detail and c.opts.detail(rows[cursor + 1].item) or nil
  local ncols = 1
  for _, r in ipairs(rows) do ncols = math.max(ncols, #cells(r)) end
  -- 마지막 칸 앞의 칸 폭 (화면의 절반까지, 칸마다 col_max까지)
  local widths = {}
  for k = 1, ncols - 1 do
    local m = 0
    for _, r in ipairs(rows) do
      local x = cells(r)[k]
      if x then m = math.max(m, W(x)) end
    end
    widths[k] = m
  end
  local budget = math.floor(inner_w / 2)
  local cap = c.opts.col_max or 24
  for k = 1, #widths do
    widths[k] = math.min(widths[k], sat(budget - 2), cap)
    budget = sat(budget - (widths[k] + 2))
  end
  local lead = 2
  for _, wd in ipairs(widths) do lead = lead + wd + 2 end
  local last_w = math.max(sat(inner_w - lead), 8)
  -- 줄 하나의 그린 모양 (여러 줄일 수 있다)
  local function draw_row(i, r)
    local selected = i == cursor
    local head = { selected and { "❯ ", "PickerCursor" } or { "  " } }
    local cs = cells(r)
    for k, wd in ipairs(widths) do
      local text = trunc(cs[k] or "", wd)
      head[#head + 1] = { text .. string.rep(" ", sat(wd - W(text))) .. "  ", k == 1 and "Dim" or "PickerPrompt" }
    end
    local last = cs[ncols] or ""
    local style = selected and { bold = true } or nil
    local out = {}
    for k, t in ipairs(P.str.wrap(last, last_w)) do
      local line = {}
      if k == 1 then
        for _, x in ipairs(head) do line[#line + 1] = x end
      else
        line[1] = { string.rep(" ", lead) }
      end
      line[#line + 1] = style and { t, style } or { t }
      -- 마우스로 누른 줄이 어느 줄인지 (on_click)
      line.data = { pick = i }
      out[#out + 1] = line
    end
    return out
  end
  local drawn = {}
  -- 줄 i(0부터)의 그린 줄들 (없는 줄이면 빈 표: 줄이 없는 창)
  local function lines_of(i)
    if not rows[i + 1] then return {} end
    if not drawn[i] then drawn[i] = draw_row(i, rows[i + 1]) end
    return drawn[i]
  end
  -- 미리 보기가 있으면 목록은 그린 줄 수만큼 (남는 높이의 절반까지)
  local list_h = all_h
  if detail then
    local total = 0
    for i = 0, n - 1 do total = total + #lines_of(i) end
    list_h = math.min(math.max(total, 1), math.max(math.floor(all_h / 2), 1))
  end
  c.shown = list_h
  -- 커서 줄이 보이게 맨 위 줄을 고친다
  c.top = math.min(c.top, cursor)
  while true do
    local used = 0
    for i = c.top, cursor do used = used + #lines_of(i) end
    if used <= list_h or c.top >= cursor then break end
    -- 마우스로 누른 뒤(c.hold, 키·바퀴·거르는 글이 바뀌면 풀린다)는 커서 항목의 첫 줄이 보이면 맨 위 줄을 지킨다: 반만 보이는 여러 줄 항목을
    -- 눌러도 목록이 밀리지 않게 (미리 보기가 생겨 목록이 줄어 첫 줄도 안 보이면 맞춘다)
    if c.hold and used - #lines_of(cursor) < list_h then break end
    c.top = c.top + 1
  end
  local out = {}
  if n == 0 then out[#out + 1] = { { "  " .. (c.opts.empty or ""), "Dim" } } end
  local body = {}
  for i = c.top, n - 1 do
    for _, l in ipairs(lines_of(i)) do body[#body + 1] = l end
    if #body >= list_h then break end
  end
  for k = 1, math.min(#body, list_h) do out[#out + 1] = body[k] end
  while #out < list_h do out[#out + 1] = { { "" } } end
  if detail then
    local room = sat(all_h - list_h - 1)
    out[#out + 1] = { { string.rep("─", inner_w), "ListSeparator" } }
    local md = P.markdown.lines(detail, math.max(inner_w, 1))
    for k = 1, math.min(#md, room) do out[#out + 1] = md[k] end
    while #out < all_h do out[#out + 1] = { { "" } } end
  end
  out[#out + 1] = { { "" } }
  local hint = c.opts.hint or TEXT.hint
  out[#out + 1] = { { trunc(string.format("%s · %d/%d", hint, n == 0 and 0 or cursor + 1, n), inner_w), "FloatHint" } }
  P.buf.set_lines(buf, out)
  P.win.set_config(NAME, {
    float = { relative = "screen", row = row, col = col, width = w, height = h, zindex = Z },
    title = { { c.opts.prompt or "" } },
  })
  -- 터미널 커서: 거르기 줄이 있으면 엔진이 그 줄 글 끝에 (한글 조합 자리). 없으면 커서 줄의 ❯ 자리, 줄이 없으면 빈 창 글 줄
  if filter_rows == 0 then
    local above = 0
    for i = c.top, cursor - 1 do above = above + #lines_of(i) end
    if n == 0 then above = 0 end
    P.win.set_term_cursor(NAME, math.min(above, sat(list_h - 1)), 0)
  end
end
M.render = render

local function cursor_item(c)
  local r = visible(c)[c.cursor + 1]
  if r then return r.item, r.i end
end

local function moved()
  local c = cur
  if not c then return end
  render()
  if c.opts.on_move and cur == c then
    local it, i = cursor_item(c)
    if it ~= nil then c.opts.on_move(it, i) end
  end
end

-- 닫는다 (고르기 창은 modal인 떠 있는 창: 그동안 그 창을 연 창은 porchr-ui가 포커스 모양 그대로 그린다)
local function close_win()
  if P.win.get(NAME) then P.win.close(NAME) end
end

-- 닫는다: choice가 있으면 그것으로, 없으면 그만두기 (on_choice(nil))
local function finish(choice, idx)
  local c = cur
  if not c then return end
  cur = nil
  close_win()
  if c.on_choice then c.on_choice(choice, idx) end
end

local function cancel() finish(nil, nil) end

local function choose()
  local c = cur
  if not c then return end
  local rows = visible(c)
  if #rows == 0 then return end
  local r = rows[c.cursor + 1]
  if c.opts.multi then
    local picked = {}
    for _, x in ipairs(c.rows) do
      if x.mark then picked[#picked + 1] = x.item end
    end
    if #picked == 0 then picked = { r.item } end
    return finish(picked, nil)
  end
  finish(r.item, r.i)
end

local function step(d)
  local c = cur
  if not c then return end
  local n = #visible(c)
  if n > 0 then c.cursor = math.min(math.max(c.cursor + d, 0), n - 1) end
  c.pending_g = false
  moved()
end

local function half()
  local s = cur and cur.shown or 0
  if s == 0 then return 5 end
  return math.max(math.floor(s / 2), 1)
end

-- 마우스: 왼쪽 단추로 누른 줄로 커서, 두 번 누르면 고르기 (Enter와 같다), 바퀴는 커서를 옮긴다 (끌기·떼기·다른 단추는 아무것도 하지 않는다)
local function click(ev)
  local c = cur
  if not c then return end
  -- 바퀴: 보이는 줄만 그리는 창이라 커서를 그만큼 옮긴다 (엔진은 보이는 곳을 넘기지 못한다)
  if ev.kind == "wheel" then
    c.hold = false
    return step(ev.button == "down" and (ev.lines or 1) or -(ev.lines or 1))
  end
  if ev.button ~= "left" or ev.kind ~= "press" then return end
  local k = type(ev.data) == "table" and ev.data.pick
  if type(k) ~= "number" or k >= #visible(c) then return end
  c.hold = true
  c.cursor = k
  c.pending_g = false
  moved()
  if ev.clicks == 2 then choose() end
end

-- 지금 고르기 창 (읽기만: 시험·다른 플러그인이 무엇이 떠 있는지 본다): { prompt, cursor(1부터), rows = { { 칸, … } } }(걸러진 줄, 여럿 고르기면
-- 첫 칸이 ✓·), 없으면 nil
function M.current()
  local c = cur
  if not c then return nil end
  local rows = {}
  for _, r in ipairs(visible(c)) do
    local cells = {}
    if c.opts.multi then cells[1] = r.mark and MARK_ON or MARK_OFF end
    for _, x in ipairs(r.cells) do cells[#cells + 1] = x end
    rows[#rows + 1] = cells
  end
  return { prompt = c.opts.prompt, cursor = c.cursor + 1, rows = rows }
end

-- 고르기 창 하나의 손잡이: 그 창에만 한다 (그 창이 닫혔거나 다른 고르기 창으로 바뀌었으면 아무것도 하지 않는다)
local function handle_of(c)
  local h = {}
  function h.is_open() return cur == c end
  -- on_choice 없이 닫는다
  function h.close()
    if cur ~= c then return end
    cur = nil
    close_win()
  end
  function h.update(items, opts)
    if cur ~= c then return end
    M._update(c, items, opts)
  end
  return h
end

function M._update(c, items, opts)
  local keep = c.opts.key and cursor_item(c)
  for k, v in pairs(opts or {}) do c.opts[k] = v end
  build_rows(c, items or c.items)
  if keep ~= nil then
    local want, found = c.opts.key(keep), false
    local rows = visible(c)
    for i, r in ipairs(rows) do
      if c.opts.key(r.item) == want then c.cursor, found = i - 1, true end
    end
    -- 커서가 있던 줄이 없어졌으면 그 자리의 줄로 (넘치면 맨 끝). 끝의 동작 줄(opts.tail)로는 가지 않는다
    if not found and c.opts.tail then
      c.cursor = math.min(c.cursor, math.max(#rows - 1, 0))
      while c.cursor > 0 and c.opts.tail(rows[c.cursor + 1].item) do c.cursor = c.cursor - 1 end
    end
  end
  render()
end

-- 거르는 글이 바뀌었다 (글자·BS·Ctrl+W·붙여 넣기): 커서·맨 위 줄은 처음으로
local function on_change()
  if not cur then return end
  cur.cursor, cur.top, cur.hold = 0, 0, false
  moved()
end

-- 키 표기를 porchr-ui가 묶을 때와 같게 (`<enter>`·`<cr>` → `<CR>`): 같은 키를 다른 철자로 주어도 같은 묶음 (고칠 수 없는 표기는 그대로)
local function norm(k)
  local ok, v = pcall(P.keymap.normalize, k)
  if ok and type(v) == "string" then return v end
  return k
end

-- 고르기 창이 더한 키를 고른 표기로 (열 때 한 번)
local function keys_of(opts)
  local out = {}
  for k, f in pairs(opts.keys or {}) do out[norm(k)] = f end
  return out
end

-- 지금 고르기 창이 더한 키(opts.keys)의 함수를 부른다: 있으면 true (기본 키도 그 창에서는 그것이 먼저, 다른 고르기 창에서는 기본 그대로).
-- k는 고른 표기
local function run_extra(k)
  local c = cur
  local f = c and c.keys and c.keys[k]
  if not f then return false end
  local it, i = cursor_item(c)
  f(it, i, c.handle)
  return true
end

-- 창 안 키를 더한 것 (opts.keys): 기본 키가 아닌 것만 묶는다 (한 번 묶으면 둔다). 지금 창에 그 키가 없으면 받지 않은 키 (거르기 줄 글자로)
local base = {}
local extra = {}
local function bind_extra(keys)
  for k in pairs(keys or {}) do
    if not base[k] and not extra[k] then
      extra[k] = true
      P.keymap.set("normal", k, function()
        if run_extra(k) then return true end
        -- 거르기 줄이 없으면 묶이지 않은 키처럼 아무것도 하지 않는다
        if cur and cur.opts.filter == false then return true end
        return false
      end, { win = NAME, hidden = true, desc = TEXT.key_extra })
    end
  end
end

function M.select(items, opts, on_choice)
  opts = opts or {}
  -- 다른 고르기 창이 떠 있으면 그만두고 바꾼다
  if cur then cancel() end
  cur = { opts = {}, cursor = 0, top = 0, shown = 0, on_choice = on_choice }
  cur.handle = handle_of(cur)
  cur.keys = keys_of(opts)
  for k, v in pairs(opts) do cur.opts[k] = v end
  build_rows(cur, items or {})
  cur.cursor = math.max((opts.cursor or 1) - 1, 0)
  bind_extra(cur.keys)
  local sw = screen()
  P.win.open(buf, {
    name = NAME,
    float = { relative = "screen", row = 0, col = 0, width = math.min(math.max(sat(sw - 4), 20), 110), height = 6, zindex = Z },
    border = "single",
    padding = { 0, 1, 0, 1 },
    winhl = { FloatBorder = "ListBorder" },
    cursor = "none",
    enter = true,
    modal = true,
    prompt = opts.filter ~= false and { text = "", prefix = { { TEXT.filter, "PickerPrompt" } }, on_change = on_change } or nil,
    on_click = click,
  })
  render()
  -- 포커스를 받지 못한 채 떠 있지 않게: 다음 고리에도 포커스가 이 창에 없으면 그만둔다 (사용자 키가 아닌 길로 열려 답을 기다리는 답 창이
  -- 포커스를 지켰다: 그대로 두면 이 창에 친다고 본 키가 답 창으로 간다)
  local c = cur
  P.timer.start(0, function()
    if cur == c and (P.state() or {}).focus ~= NAME then cancel() end
  end)
  return cur.handle
end

-- 키 (조작 모양과 상관없이: 옛 엔진 목록 창의 키). 창 키맵은 거르기 줄보다 먼저
local function key(lhs, f, desc)
  local k = norm(lhs)
  base[k] = true
  P.keymap.set("normal", lhs, function()
    if cur then cur.hold = false end
    -- 이 고르기 창이 그 키를 더했으면 그것이 먼저 (opts.keys)
    if run_extra(k) then return true end
    return f()
  end, { win = NAME, hidden = true, desc = desc })
end
key("<Esc>", cancel, TEXT.key_close)
key("<C-o>", cancel, TEXT.key_close)
key("<CR>", choose, TEXT.key_choose)
key("<Up>", function() step(-1) end, TEXT.key_prev)
key("<Down>", function() step(1) end, TEXT.key_next)
key("<C-p>", function() step(-1) end, TEXT.key_prev)
key("<C-n>", function() step(1) end, TEXT.key_next)
key("<C-d>", function() step(half()) end, TEXT.key_half_down)
key("<C-u>", function() step(-half()) end, TEXT.key_half_up)
key("<Home>", function() step(-math.huge) end, TEXT.key_first)
key("<End>", function() step(math.huge) end, TEXT.key_last)
-- 거르는 글은 늘 끝에 쓴다: 글 안 커서 옮기기는 하지 않는다
-- (꾸밈 키가 붙어도: 옮기기 전 엔진 목록 창은 ←→를 모두 무시했다. Home·End는 꾸밈이 붙어도 맨 위·아래)
for _, k in ipairs({ "<Left>", "<Right>", "<S-Left>", "<S-Right>", "<C-a>", "<C-e>" }) do key(k, function() end, TEXT.key_none) end
for _, m in ipairs({ "S-", "C-", "M-", "C-S-", "M-S-", "C-M-", "C-M-S-" }) do
  key("<" .. m .. "Home>", function() step(-math.huge) end, TEXT.key_first)
  key("<" .. m .. "End>", function() step(math.huge) end, TEXT.key_last)
end
-- 지우기 (BS·Alt+BS 한 글자, Ctrl+W 낱말, Ctrl+C 모두): 지울 것이 없어도 커서는 맨 위로
local function erase(how)
  return function()
    local c = cur
    if not c or c.opts.filter == false then return true end
    local t = P.win.get_prompt(NAME) or ""
    if t == "" then
      c.cursor = 0
      moved()
      return true
    end
    if how == "char" then
      -- 끝 글자 모음 하나 (NFD 한글·결합 문자도 한 덩어리)
      local g = P.str.graphemes(t)
      g[#g] = nil
      P.win.set_prompt(NAME, table.concat(g))
      on_change()
      return true
    end
    if how == "all" then
      P.win.set_prompt(NAME, "")
      on_change()
      return true
    end
    -- 낱말은 글 받는 줄이 지운다 (on_change)
    return false
  end
end
key("<BS>", erase("char"), TEXT.key_erase)
key("<M-BS>", erase("char"), TEXT.key_erase)
key("<C-w>", erase("word"), TEXT.key_erase_word)
key("<C-c>", erase("all"), TEXT.key_erase_all)
-- Tab: 여럿 고르기면 커서 줄을 고르거나 풀고 다음 줄로
key("<Tab>", function()
  local c = cur
  if not (c and c.opts.multi) then return end
  local rows = visible(c)
  local r = rows[c.cursor + 1]
  if not r then return end
  r.mark = not r.mark
  if c.cursor + 1 < #rows then c.cursor = c.cursor + 1 end
  moved()
end, TEXT.key_mark)
-- 거르기 줄이 없는 창: j k gg G로 움직이고 q로 닫는다 (두벌식 자모는 같은 자리 영문 키). 거르기 줄이 있으면 그 글자는 거르는 글
local function browse(f)
  return function()
    local c = cur
    if not c or c.opts.filter ~= false then return false end
    f(c)
    return true
  end
end
for _, k in ipairs({ "j", "ㅓ" }) do key(k, browse(function() step(1) end), TEXT.key_next) end
for _, k in ipairs({ "k", "ㅏ" }) do key(k, browse(function() step(-1) end), TEXT.key_prev) end
key("G", browse(function() step(math.huge) end), TEXT.key_last)
for _, k in ipairs({ "g", "ㅎ" }) do
  key(k, browse(function(c)
    if c.pending_g then return step(-math.huge) end
    c.pending_g = true
  end), TEXT.key_gg)
end
for _, k in ipairs({ "q", "ㅂ" }) do key(k, browse(cancel), TEXT.key_close) end

-- 화면 크기가 바뀌면 다시 그린다. 포커스가 고르기 창을 나가면(마우스로 밖을 눌렀다) 그만둔다
P.on_ui("resize", function() if cur then render() end end)

-- ── 글 받는 창 porchr.ui.input ──
local function input_frame()
  local sw, sh = screen()
  local w = math.min(math.max(sat(sw - 4), 20), 60)
  return { relative = "screen", row = math.floor(sat(sh - 3) / 2), col = math.floor(sat(sw - w) / 2), width = w, height = 3, zindex = Z }
end

local function input_finish(text)
  local c = cur_input
  if not c then return end
  cur_input = nil
  if P.win.get(INPUT) then P.win.close(INPUT) end
  c.on_confirm(text)
end

function M.input(opts, on_confirm)
  opts = opts or {}
  if cur_input then input_finish(nil) end
  cur_input = { on_confirm = on_confirm or function() end }
  P.buf.set_lines(ibuf, {})
  P.win.open(ibuf, {
    name = INPUT,
    float = input_frame(),
    border = "single",
    padding = { 0, 1, 0, 1 },
    winhl = { FloatBorder = "ListBorder" },
    cursor = "none",
    enter = true,
    modal = true,
    prompt = { text = opts.default or "", prefix = { { opts.prompt or "", "PickerPrompt" } }, on_submit = function(t) input_finish(t) end },
  })
end

P.keymap.set("normal", "<Esc>", function() input_finish(nil) end, { win = INPUT, hidden = true, desc = TEXT.key_input_close })
P.keymap.set("normal", "<C-c>", function() input_finish(nil) end, { win = INPUT, hidden = true, desc = TEXT.key_input_close })
P.on_ui("resize", function()
  if cur_input and P.win.get(INPUT) then P.win.set_config(INPUT, { float = input_frame() }) end
end)

P.on_ui("focus", function()
  local f = (P.state() or {}).focus
  if cur and f ~= NAME then cancel() end
  if cur_input and f ~= INPUT then input_finish(nil) end
end)

-- 보는 세션이 바뀌면 그만둔다 (그 창의 줄은 앞 세션 것: 세션 정보가 앞 세션 값을 복사하지 않게.
-- 옮기기 전 엔진 목록 창도 세션을 바꾸면 닫혔다)
P.on_ui("session", function()
  if cur then cancel() end
  if cur_input then input_finish(nil) end
end)

P.ui.select = M.select
P.ui.input = M.input

return M
