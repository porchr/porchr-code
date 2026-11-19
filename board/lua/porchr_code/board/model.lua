-- porchr-code board: 맥락 보드의 줄과 동작 규칙 (창·그리기·키는 init.lua). 화면·엔진을 모른다: 받는 것은 보드 항목(porchr.board())과
-- 칸(porchr.board_sections())뿐이고 내놓는 것은 줄·커서·결과 표다.
--
-- 줄: 칸 제목(늘 보인다) → 그 칸의 항목 (안 끝난 것 먼저, 그다음 끝난 것. 각각 파일 순서). 접은 칸은 제목 줄만.
-- 커서는 자리(번호)가 아니라 줄의 열쇠를 따라간다: 보드가 바뀌어도(Claude가 더해도) 커서가 튀지 않는다. 커서의 줄이 없어지면 그 자리에
-- 올라온 줄로 간다. 줄 번호는 1부터 (Lua)
local M = {}

-- 기본 칸 (porchr 코어가 정한 이름). 사용자 칸은 그 밖의 이름이다
M.BUILTIN = { decision = true, question = true, todo = true, note = true }

-- 끝 표시를 쓰는 칸: 할 일·정할 것, 사용자 칸 (메모·결정은 없다)
function M.has_done(kind)
  return kind == "todo" or kind == "question" or not M.BUILTIN[kind]
end

function M.new()
  return { cursor = nil, cursor_at = 1, collapsed = {} }
end

local function section_key(kind) return "s\0" .. kind end
local function item_key(id) return "i\0" .. id end
M.section_key = section_key
M.item_key = item_key

-- 줄들. 줄 = { key, kind, section = 칸 | nil, item = 항목 | nil, count, done, collapsed }
function M.rows(t, items, sections)
  local by_kind = {}
  for _, it in ipairs(items) do
    local l = by_kind[it.kind]
    if not l then
      l = {}
      by_kind[it.kind] = l
    end
    l[#l + 1] = it
  end
  local rows = {}
  for _, sec in ipairs(sections) do
    local kind = sec.kind
    local its = by_kind[kind] or {}
    local done = 0
    for _, it in ipairs(its) do
      if it.done then done = done + 1 end
    end
    local collapsed = t.collapsed[kind] == true
    rows[#rows + 1] = { key = section_key(kind), kind = kind, section = sec, count = #its, done = done, collapsed = collapsed }
    if not collapsed then
      for pass = 1, 2 do
        for _, it in ipairs(its) do
          if (pass == 1) == (not it.done) then
            rows[#rows + 1] = { key = item_key(it.id), kind = kind, item = it }
          end
        end
      end
    end
  end
  return rows
end

-- 커서 줄의 번호 (줄이 없으면 1)
function M.cursor_index(t, rows)
  local n = #rows
  if n == 0 then return 1 end
  if t.cursor then
    for i, r in ipairs(rows) do
      if r.key == t.cursor then return i end
    end
  end
  return math.min(t.cursor_at, n)
end

function M.move_to(t, rows, i)
  local r = rows[i]
  if r then
    t.cursor = r.key
    t.cursor_at = i
  end
end

-- 보드가 바뀐 뒤: 커서 줄이 없어졌으면 그 자리에 올라온 줄을 커서로 삼는다 (다음에 또 바뀌어도 그 줄을 따라가게)
function M.settle(t, rows)
  M.move_to(t, rows, M.cursor_index(t, rows))
end

-- 커서를 이 항목에 둔다 (더한 항목). 접힌 칸이면 편다. 아직 보드에 없는 항목도 커서로 삼는다 (보드는 뒤따라 온다):
-- 그 칸(kind)을 알면 그 칸도 편다
function M.reveal(t, items, sections, id, kind)
  if kind then t.collapsed[kind] = nil end
  for _, it in ipairs(items) do
    if it.id == id then t.collapsed[it.kind] = nil end
  end
  t.cursor = item_key(id)
  for i, r in ipairs(M.rows(t, items, sections)) do
    if r.key == t.cursor then t.cursor_at = i end
  end
end

-- 커서를 이 칸 제목에 둔다 (더한 칸)
function M.reveal_section(t, kind)
  t.cursor = section_key(kind)
end

-- 커서를 d만큼 옮긴다 (끝에서 멈춘다)
function M.step(t, rows, d)
  if #rows == 0 then return end
  local at = math.max(1, math.min(#rows, M.cursor_index(t, rows) + d))
  M.move_to(t, rows, at)
end

function M.first(t, rows) M.move_to(t, rows, 1) end
function M.last(t, rows) M.move_to(t, rows, #rows) end

-- n번째 줄로 (1부터, 넘치면 끝 줄). vim의 {count}G
function M.go(t, rows, n)
  M.move_to(t, rows, math.max(1, math.min(n, #rows)))
end

-- Ctrl+d·Ctrl+u: 반 화면 아래·위 (vim과 같다: 보이는 곳과 커서를 같이 반 화면씩). 항목은 여러 화면 줄일 수 있어서 화면 줄로 세고,
-- 커서는 그 줄이 든 항목으로 간다. lines = 화면 줄마다 그 줄이 든 보드 줄 번호 (안내 줄은 nil, 지난 그림), n = 화면 줄 수 (lines에 구멍이
-- 있어 #lines로 세지 않는다), view = {height, top}(top은 0부터). 아직 그린 적이 없으면 반 화면 = 5줄. 새 맨 위 줄(0부터)을 돌려준다
-- (보이는 곳을 바꾸지 않으면 nil)
function M.half_page(t, rows, lines, n, view, down)
  if #rows == 0 then return nil end
  local cur = M.cursor_index(t, rows)
  local half = math.max(math.floor(view.height / 2), 1)
  local valid = {}
  for l = 1, n do
    local r = lines[l]
    if r and r <= #rows then valid[#valid + 1] = { l - 1, r } end
  end
  if #valid == 0 then
    M.step(t, rows, down and 5 or -5)
    return nil
  end
  local first = 0
  for _, v in ipairs(valid) do
    if v[2] == cur then
      first = v[1]
      break
    end
  end
  local want = down and (first + half) or math.max(first - half, 0)
  -- 그 화면 줄에 있는(없으면 가장 가까운 앞) 보드 줄
  local to = 1
  for k = #valid, 1, -1 do
    if valid[k][1] <= want then
      to = valid[k][2]
      break
    end
  end
  if down and to <= cur then
    to = math.min(cur + 1, #rows)
  elseif not down and to >= cur then
    to = math.max(cur - 1, 1)
  end
  M.move_to(t, rows, to)
  local max_top = math.max(n - math.max(view.height, 1), 0)
  if down then return math.min(view.top + half, max_top) end
  return math.max(view.top - half, 0)
end

-- }: 다음 칸 제목으로 (없으면 끝 줄). {: 항목이면 그 칸 제목으로, 제목이면 앞 칸 제목으로 (트리의 폴더 이동과 같다)
function M.section_step(t, rows, forward)
  if #rows == 0 then return end
  local at = M.cursor_index(t, rows)
  local to
  if forward then
    to = #rows
    for i = at + 1, #rows do
      if rows[i].section then
        to = i
        break
      end
    end
  else
    to = 1
    for i = at - 1, 1, -1 do
      if rows[i].section then
        to = i
        break
      end
    end
  end
  M.move_to(t, rows, to)
end

function M.cursor_row(t, rows)
  return rows[M.cursor_index(t, rows)]
end

-- 커서가 있는 칸 (더하기가 쓸 칸). 줄이 없으면 메모
function M.cursor_kind(t, rows)
  local r = M.cursor_row(t, rows)
  return r and r.kind or "note"
end

local function toggle_section(t, kind)
  if t.collapsed[kind] then
    t.collapsed[kind] = nil
  else
    t.collapsed[kind] = true
    if t.cursor and t.cursor:sub(1, 2) == "i\0" then t.cursor = section_key(kind) end
  end
end

-- za: 커서가 있는 칸을 접거나 편다. 접힌 칸 안에 있던 커서는 그 칸 제목으로
function M.fold(t, rows)
  toggle_section(t, M.cursor_kind(t, rows))
end

-- Enter: 항목이면 { jump = seq, session = 그 메시지가 있는 세션 } (원래 메시지가 없으면 { no_source = true }), 칸 제목이면 접거나 편다 ({})
function M.open_row(t, rows)
  local r = M.cursor_row(t, rows)
  if not r then return {} end
  if r.item then
    if r.item.seq then return { jump = r.item.seq, session = r.item.seq_session } end
    return { no_source = true }
  end
  toggle_section(t, r.kind)
  return {}
end

-- 다음·앞 칸 (더하기·고치기 창의 Tab·Shift+Tab): 보드의 칸을 돈다 (사용자 칸까지). 없는 칸이면 끝 칸에 있는 것처럼
function M.cycle_kind(kinds, k, forward)
  local n = #kinds
  if n == 0 then return k end
  local i = n
  for j, x in ipairs(kinds) do
    if x == k then
      i = j
      break
    end
  end
  if forward then return kinds[i % n + 1] end
  return kinds[(i + n - 2) % n + 1]
end

-- ASCII가 아닌 빈칸 (전각 빈칸 U+3000, NBSP, U+2000~200A 등: 유니코드 White_Space)은 ASCII 빈칸으로 친다 (엔진의 Rust 글 다듬기와 같게)
local WIDE_SPACES = { "\u{3000}", "\u{00A0}", "\u{1680}", "\u{2000}", "\u{2001}", "\u{2002}", "\u{2003}", "\u{2004}", "\u{2005}", "\u{2006}",
  "\u{2007}", "\u{2008}", "\u{2009}", "\u{200A}", "\u{2028}", "\u{2029}", "\u{202F}", "\u{205F}", "\u{0085}" }
local function ascii_spaces(s)
  if not s:find("[\128-\255]") then return s end
  for _, sp in ipairs(WIDE_SPACES) do s = s:gsub(sp, " ") end
  return s
end
-- 앞뒤 빈칸만 뺀다 (가운데의 ASCII가 아닌 빈칸은 그대로: 자세히 줄 안의 전각 빈칸)
local function trim(s)
  local prev
  repeat
    prev = s
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    for _, sp in ipairs(WIDE_SPACES) do
      if s:sub(1, #sp) == sp then s = s:sub(#sp + 1) end
      if #s >= #sp and s:sub(-#sp) == sp then s = s:sub(1, -#sp - 1) end
    end
  until s == prev
  return s
end
local function words(s) return trim((ascii_spaces(s):gsub("%s+", " "))) end

-- 글을 (한 줄 글, 자세히)로 나눈다: 첫 줄이 글, 다음 줄부터 자세히 (앞뒤 빈칸을 빼고 빈 줄은 뺀다). 글이 비면 nil
function M.split(text)
  local nl = text:find("\n", 1, true)
  local head = nl and text:sub(1, nl - 1) or text
  local rest = nl and text:sub(nl + 1) or ""
  local t = words(head)
  if t == "" then return nil end
  local lines = {}
  for l in (rest .. "\n"):gmatch("(.-)\n") do
    l = trim((l:gsub("\r$", "")))
    if l ~= "" then lines[#lines + 1] = l end
  end
  return t, #lines > 0 and table.concat(lines, "\n") or nil
end

-- 더하기·고치기 창. target = { op = "add", seq } | { op = "edit", id, text, detail, kind } | { op = "section_add" } |
-- { op = "section_edit", name, desc }. kind: 지금 칸 (Tab으로 바꾼다), kinds: Tab이 도는 칸 (창을 열 때의 보드 칸)
function M.edit_add(kind, kinds, text, seq)
  return { target = { op = "add", seq = seq }, kind = kind, kinds = kinds, text = text or "" }
end

function M.edit_item(item, kinds)
  local body = item.detail and (item.text .. "\n" .. item.detail) or item.text
  return { target = { op = "edit", id = item.id, text = item.text, detail = item.detail, kind = item.kind }, kind = item.kind, kinds = kinds, text = body }
end

function M.edit_section_add()
  return { target = { op = "section_add" }, kind = "note", kinds = {}, text = "" }
end

function M.edit_section(sec)
  local body = sec.desc and (sec.title .. "\n" .. sec.desc) or sec.title
  return { target = { op = "section_edit", name = sec.kind, desc = sec.desc }, kind = sec.kind, kinds = {}, text = body }
end

function M.is_section_edit(e)
  return e.target.op == "section_add" or e.target.op == "section_edit"
end

-- Tab·Shift+Tab: 칸 바꾸기 (항목 창만)
function M.cycle(e, forward)
  if not M.is_section_edit(e) then e.kind = M.cycle_kind(e.kinds, e.kind, forward) end
end

-- Enter: 낼 것. 글이 비면 nil과 알릴 글의 이름 ("empty_add" | "empty_edit" | "empty_section").
-- { op = "add", kind, text, detail, seq } | { op = "update", id, kind?, text?, detail? } (바뀐 것만, detail의 빈 글은 자세히 지우기) |
-- { op = "section_add", name, desc } | { op = "section_update", name, new_name?, desc? } | { op = "nothing" }
function M.submit(e, text)
  local t, detail = M.split(text)
  local g = e.target
  if not t then
    if g.op == "add" then return nil, "empty_add" end
    if g.op == "edit" then return nil, "empty_edit" end
    return nil, "empty_section"
  end
  if g.op == "add" then
    return { op = "add", kind = e.kind, text = t, detail = detail, seq = g.seq }
  elseif g.op == "edit" then
    local kind = e.kind ~= g.kind and e.kind or nil
    local new_text = t ~= g.text and t or nil
    local new_detail = nil
    if detail ~= g.detail then new_detail = detail or "" end
    if not kind and not new_text and new_detail == nil then return { op = "nothing" } end
    return { op = "update", id = g.id, kind = kind, text = new_text, detail = new_detail }
  end
  -- 칸 설명은 한 줄 (여러 줄이면 이어 붙인다)
  local desc = detail and words(detail) or nil
  if g.op == "section_add" then return { op = "section_add", name = t, desc = desc } end
  local new_name = t ~= g.name and t or nil
  local new_desc = nil
  if desc ~= g.desc then new_desc = desc or "" end
  if not new_name and new_desc == nil then return { op = "nothing" } end
  return { op = "section_update", name = g.name, new_name = new_name, desc = new_desc }
end

return M
