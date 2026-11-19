-- 세션 트리의 줄과 동작 (화면과 상관없는 부분). 경로 > main > sub: main의 폴더(cwd)마다 묶고, 폴더는 코어의 폴더 차례 → 나머지
-- 이름순, 폴더 안은 코어의 순서 값이 큰 main이 위(처음엔 최근에 만든 것). sub는 그 main 바로 아래에 한 칸 더 들여서. sub의 폴더는
-- main의 폴더이거나 그 아래라서 main의 폴더 묶음에 그린다. sub가 있는 main 줄은 폴더 줄처럼 접는 블록이다.
-- 세션 목록은 porchr.sessions()의 표 (읽기만 한다). 커서는 자리(번호)가 아니라 줄의 열쇠를 따라간다: 목록이 바뀌어도 커서가 튀지 않는다.
-- 줄 번호는 1부터 (창 커서는 0부터라 init.lua가 바꾼다)
local M = {}

-- 줄의 열쇠: 폴더 줄 "F" .. 폴더, 세션 줄 "S" .. 세션 id
local function folder_key(cwd) return "F" .. cwd end
local function session_key(id) return "S" .. id end
M.folder_key, M.session_key = folder_key, session_key

local function waiting(i) return i.waiting or 0 end

function M.new()
  return {
    cursor = nil,    -- 커서 줄의 열쇠
    cursor_at = 1,   -- 커서 줄의 자리 (커서의 줄이 없어지면 이 자리 가까이로)
    collapsed = {},  -- 접은 폴더
    collapsed_mains = {}, -- 접은 main (세션 id)
    select = nil,    -- 여러 개 고르기 중이면 { anchor = 열쇠 | nil, marked = { [id] = true } }
    root = nil,      -- 진입 경로 (porchr-ui를 띄운 폴더). 없으면 늘 모든 세션
    all = false,     -- 모든 세션을 보나 (tree.scope, 기본은 진입 경로 아래만)
    main_only = false, -- 지금 main만 보나 (tree.scope_main)
    current = nil,   -- 지금 보는 세션 (범위 밖이어도 늘 보인다)
    wide = false,    -- 넓게 보나 (tree.toggle_width)
  }
end

-- path가 root이거나 그 아래인가 (경로 마디로: /w/pq는 /w/p 아래가 아니다)
local function under(path, root)
  if root == "/" then return path:sub(1, 1) == "/" end
  root = root:gsub("/+$", "")
  return path == root or path:sub(1, #root + 1) == root .. "/"
end

-- 이 세션이 트리에 보이나: 모든 세션 보기면 다, 아니면 진입 경로와 그 아래 폴더의 세션. 지금 세션은 늘 보인다
function M.in_scope(t, i)
  return t.all or t.current == i.session_id or t.root == nil or under(i.cwd, t.root)
end

-- 진입 경로 아래만 보는 중인가 (진입 경로가 없으면 늘 모든 세션이다)
function M.under_root(t)
  return not t.all and t.root ~= nil
end

local function find(list, id)
  for _, i in ipairs(list) do
    if i.session_id == id then return i end
  end
end

-- 지금 main만 보는 중인가 (지금 세션이 목록에 있을 때만)
function M.main_only_shown(t, list)
  return t.main_only and t.current ~= nil and find(list, t.current) ~= nil
end

-- 순서 값이 큰 것이 위 (처음엔 만든 시각이라 새것이 위. 같으면 id가 큰 것이 위)
local function newest_first(a, b)
  local oa, ob = a.order or a.created_ts, b.order or b.created_ts
  if oa ~= ob then return oa > ob end
  return a.session_id > b.session_id
end

-- 같은 세션 목록 표(porchr.sessions()는 목록이 바뀌어야 새 표다)와 같은 보기 상태면 앞서 만든 것을 그대로 쓴다
-- (세션이 많을 때 키 하나마다 묶고 정렬하지 않게). 돌려준 표는 읽기만 한다
local fam_cache = setmetatable({}, { __mode = "k" })
local rows_cache = { list = nil, sig = nil, rows = nil }

local function set_sig(set)
  local keys = {}
  for k, v in pairs(set) do
    if v then keys[#keys + 1] = k end
  end
  table.sort(keys)
  return table.concat(keys, "\0")
end

local function view_sig(t)
  return table.concat({ tostring(t.all), tostring(t.main_only), t.current or "", t.root or "", set_sig(t.collapsed), set_sig(t.collapsed_mains) }, "\1")
end

-- main과 그 sub로 묶는다. 부모가 목록에 없거나 부모가 sub인 세션은 main으로 (코어가 뜰 때 고치지만 그사이에 올 수 있다)
function M.families(list)
  local cached = fam_cache[list]
  if cached then return cached end
  local by_id = {}
  for _, i in ipairs(list) do by_id[i.session_id] = i end
  local function main_of(i)
    local p = i.parent_session_id
    if p == nil or p == i.session_id then return nil end
    local parent = by_id[p]
    if parent == nil then return nil end
    local g = parent.parent_session_id
    if g == nil or by_id[g] == nil then return p end
    return nil
  end
  local subs, mains = {}, {}
  for _, i in ipairs(list) do
    local m = main_of(i)
    if m then
      subs[m] = subs[m] or {}
      table.insert(subs[m], i)
    else
      table.insert(mains, i)
    end
  end
  table.sort(mains, newest_first)
  local fams = {}
  for _, main in ipairs(mains) do
    local s = subs[main.session_id] or {}
    table.sort(s, newest_first)
    table.insert(fams, { main = main, subs = s })
  end
  fam_cache[list] = fams
  return fams
end

local function has(f, id)
  if f.main.session_id == id then return true end
  for _, s in ipairs(f.subs) do
    if s.session_id == id then return true end
  end
  return false
end

-- 보이는 가족들: 지금 main만 보기면 지금 세션의 가족, 아니면 main이나 sub 하나라도 범위 안인 가족 (통째로 보인다)
function M.shown(t, list)
  local fams = M.families(list)
  local out = {}
  if M.main_only_shown(t, list) then
    for _, f in ipairs(fams) do
      if has(f, t.current) then table.insert(out, f) end
    end
    return out
  end
  for _, f in ipairs(fams) do
    local ok = M.in_scope(t, f.main)
    for _, s in ipairs(f.subs) do
      ok = ok or M.in_scope(t, s)
    end
    if ok then table.insert(out, f) end
  end
  return out
end

-- (보이는 세션 수, 모든 세션 수)
function M.counts(t, list)
  local n = 0
  for _, f in ipairs(M.shown(t, list)) do n = n + 1 + #f.subs end
  return n, #list
end

-- 줄: { key, kind = "folder" | "session", cwd(폴더 줄은 그 폴더, 세션 줄은 묶인 폴더: sub면 main의 폴더), s(세션 줄이면 그 세션),
-- count(폴더 줄: 세션 수(sub까지), main 줄: sub 수), collapsed, waiting(폴더·main 줄은 안쪽까지 합), parent(sub 줄이면 그 main id) }
function M.rows(t, list)
  local sig = view_sig(t)
  if rows_cache.list == list and rows_cache.sig == sig then return rows_cache.rows end
  local rows = M.build_rows(t, list)
  rows_cache.list, rows_cache.sig, rows_cache.rows = list, sig, rows
  return rows
end

function M.build_rows(t, list)
  local by_name, order_of, names = {}, {}, {}
  for _, f in ipairs(M.shown(t, list)) do
    local cwd = f.main.cwd
    if not by_name[cwd] then
      by_name[cwd] = {}
      table.insert(names, cwd)
    end
    table.insert(by_name[cwd], f)
    -- 코어의 폴더 차례 (porchr.sessions()의 folder_order: 그 세션 폴더의 자리, 없으면 nil)
    if f.main.folder_order ~= nil then order_of[cwd] = f.main.folder_order end
  end
  -- 폴더 차례: 코어의 폴더 차례가 있는 것 먼저(그 차례), 나머지는 이름순
  table.sort(names, function(a, b)
    local oa, ob = order_of[a], order_of[b]
    if oa ~= nil and ob ~= nil then return oa < ob end
    if oa ~= nil or ob ~= nil then return oa ~= nil end
    return a < b
  end)
  local rows = {}
  for _, cwd in ipairs(names) do
    local fams = by_name[cwd]
    local count, wait = 0, 0
    for _, f in ipairs(fams) do
      count = count + 1 + #f.subs
      wait = wait + waiting(f.main)
      for _, s in ipairs(f.subs) do wait = wait + waiting(s) end
    end
    local collapsed = t.collapsed[cwd] == true
    table.insert(rows, { key = folder_key(cwd), kind = "folder", cwd = cwd, count = count, collapsed = collapsed, waiting = wait })
    if not collapsed then
      for _, f in ipairs(fams) do
        local main_collapsed = #f.subs > 0 and t.collapsed_mains[f.main.session_id] == true
        local mw = waiting(f.main)
        for _, s in ipairs(f.subs) do mw = mw + waiting(s) end
        table.insert(rows, { key = session_key(f.main.session_id), kind = "session", cwd = cwd, s = f.main, count = #f.subs, collapsed = main_collapsed, waiting = mw })
        if not main_collapsed then
          for _, sub in ipairs(f.subs) do
            table.insert(rows, { key = session_key(sub.session_id), kind = "session", cwd = cwd, s = sub, count = 0, collapsed = false, waiting = waiting(sub), parent = f.main.session_id })
          end
        end
      end
    end
  end
  return rows
end

-- 접는 블록 줄인가 (폴더 줄, sub가 있는 main 줄)
function M.is_block(r)
  return r.kind == "folder" or (r.parent == nil and r.count > 0)
end

local function index_of(rows, key)
  if key == nil then return nil end
  for i, r in ipairs(rows) do
    if r.key == key then return i end
  end
end
M.index_of = index_of

-- 커서 줄의 자리
function M.cursor_index(t, rows)
  if #rows == 0 then return 1 end
  return index_of(rows, t.cursor) or math.min(t.cursor_at, #rows)
end

function M.move_to(t, rows, i)
  local r = rows[i]
  if r then
    t.cursor = r.key
    t.cursor_at = i
  end
end

-- 커서를 그 세션에 둔다 (트리를 열 때: neo-tree가 지금 파일을 보여 주는 것처럼). 접힌 폴더·main이면 편다
function M.reveal(t, list, id)
  for _, f in ipairs(M.families(list)) do
    if has(f, id) then
      t.collapsed[f.main.cwd] = nil
      if f.main.session_id ~= id then t.collapsed_mains[f.main.session_id] = nil end
      break
    end
  end
  local rows = M.rows(t, list)
  local at = index_of(rows, session_key(id))
  if at then M.move_to(t, rows, at) end
end

-- 커서를 d만큼 옮긴다 (끝에서 멈춘다)
function M.step(t, list, d)
  local rows = M.rows(t, list)
  if #rows == 0 then return end
  M.move_to(t, rows, math.max(1, math.min(#rows, M.cursor_index(t, rows) + d)))
end

function M.first(t, list)
  M.move_to(t, M.rows(t, list), 1)
end

function M.last(t, list)
  local rows = M.rows(t, list)
  M.move_to(t, rows, math.max(#rows, 1))
end

-- n번째 줄로 (1부터, 넘치면 끝 줄). vim의 {count}G
function M.go(t, list, n)
  local rows = M.rows(t, list)
  M.move_to(t, rows, math.max(1, math.min(n, #rows)))
end

-- }: 다음 폴더 줄로 (없으면 끝 줄). {: 세션 줄이면 그 폴더 줄로, 폴더 줄이면 앞 폴더 줄로 (없으면 맨 위). 폴더 하나가 문단 하나
function M.folder_step(t, list, forward)
  local rows = M.rows(t, list)
  if #rows == 0 then return end
  local at = M.cursor_index(t, rows)
  local to
  if forward then
    to = #rows
    for i = at + 1, #rows do
      if rows[i].kind == "folder" then to = i break end
    end
  else
    to = 1
    for i = at - 1, 1, -1 do
      if rows[i].kind == "folder" then to = i break end
    end
  end
  M.move_to(t, rows, to)
end

-- 범위 (시작, 끝) 자리. 범위가 없거나 시작 줄이 없어졌으면 nil
function M.range(t, rows)
  if not t.select or not t.select.anchor then return nil end
  local a = index_of(rows, t.select.anchor)
  if not a then return nil end
  local c = M.cursor_index(t, rows)
  return math.min(a, c), math.max(a, c)
end

-- 이 줄이 골라졌나 (고른 것이거나 지금 범위 안의 세션 줄)
function M.is_selected(t, rows, i, a, b)
  if not t.select then return false end
  local r = rows[i]
  if not r or r.kind ~= "session" then return false end
  if t.select.marked[r.s.session_id] then return true end
  if a == nil then a, b = M.range(t, rows) end
  return a ~= nil and i >= a and i <= b
end

-- 고른 세션들 (줄 순서). 고르기 중이 아니면 비어 있다
function M.selected_ids(t, rows)
  local out = {}
  if not t.select then return out end
  local a, b = M.range(t, rows)
  for i, r in ipairs(rows) do
    if M.is_selected(t, rows, i, a, b) then table.insert(out, r.s.session_id) end
  end
  return out
end

function M.toggle_folder(t, list, cwd)
  if t.collapsed[cwd] then
    t.collapsed[cwd] = nil
    return
  end
  -- 접힌 폴더 안에 있던 커서는 폴더 줄로 (커서가 따라가던 세션이 없어졌으면 보이는 커서 줄로 본다)
  local rows = M.rows(t, list)
  local r = rows[M.cursor_index(t, rows)]
  local inside = r ~= nil and r.cwd == cwd
  t.collapsed[cwd] = true
  if inside then M.put(t, list, folder_key(cwd)) end
end

function M.toggle_main(t, list, main)
  if t.collapsed_mains[main] then
    t.collapsed_mains[main] = nil
    return
  end
  local rows = M.rows(t, list)
  local r = rows[M.cursor_index(t, rows)]
  local inside = r ~= nil and r.parent == main
  t.collapsed_mains[main] = true
  if inside then M.put(t, list, session_key(main)) end
end

-- 커서를 그 줄에 둔다 (없으면 그대로)
function M.put(t, list, key)
  local rows = M.rows(t, list)
  local at = index_of(rows, key)
  if at then M.move_to(t, rows, at) end
end

-- Enter. 고르기 중이면 범위(없으면 커서 줄)를 고르거나 풀고 범위를 닫는다.
-- 아니면 세션 줄은 그 세션으로 ({ open = id }), 폴더 줄은 접거나 편다 (main 줄의 Enter도 그 세션으로: 접기는 h·l·za)
function M.open_row(t, list)
  local rows = M.rows(t, list)
  local row = rows[M.cursor_index(t, rows)]
  if not row then return {} end
  if t.select then
    local a, b = M.range(t, rows)
    local ids = {}
    if a then
      for i = a, b do
        if rows[i].kind == "session" then table.insert(ids, rows[i].s.session_id) end
      end
    elseif row.kind == "session" then
      ids = { row.s.session_id }
    end
    local folder = row.kind == "folder" and a == nil
    t.select.anchor = nil
    if folder then
      M.toggle_folder(t, list, row.cwd)
      return {}
    end
    -- 모두 골라져 있으면 풀고, 아니면 모두 고른다
    local all = true
    for _, id in ipairs(ids) do
      if not t.select.marked[id] then all = false end
    end
    for _, id in ipairs(ids) do
      t.select.marked[id] = (not all) or nil
    end
    return {}
  end
  if row.kind == "session" then return { open = row.s.session_id } end
  M.toggle_folder(t, list, row.cwd)
  return {}
end

-- h: 펼친 블록 줄(폴더, sub가 있는 main)이면 접는다. 이미 접혔거나 블록 안의 줄이면 그 블록 줄로 올라가 접는다
-- (sub 줄 → 그 main, main 줄 → 그 폴더). 접힌 폴더 줄은 그대로다 (올라갈 블록이 없다). neo-tree·nvim-tree와 같다
function M.collapse(t, list)
  local rows = M.rows(t, list)
  local row = rows[M.cursor_index(t, rows)]
  if not row then return end
  if row.kind == "session" and row.parent then
    t.collapsed_mains[row.parent] = true
    M.put(t, list, session_key(row.parent))
  elseif row.kind == "session" and M.is_block(row) and not row.collapsed then
    t.collapsed_mains[row.s.session_id] = true
  else
    t.collapsed[row.cwd] = true
    M.put(t, list, folder_key(row.cwd))
  end
end

-- l: 접힌 블록 줄(폴더, sub가 있는 main)이면 편다. 펼친 블록 줄이면 첫 자식 줄로. 블록이 아닌 줄은 아무것도 하지 않는다 (열기는 Enter)
function M.expand(t, list)
  local rows = M.rows(t, list)
  local at = M.cursor_index(t, rows)
  local row = rows[at]
  if not row or not M.is_block(row) then return end
  if row.collapsed then
    if row.kind == "session" then
      t.collapsed_mains[row.s.session_id] = nil
    else
      t.collapsed[row.cwd] = nil
    end
  elseif rows[at + 1] and rows[at + 1].kind == "session" and rows[at + 1].cwd == row.cwd then
    M.move_to(t, rows, at + 1)
  end
end

-- za: 커서 줄의 블록을 접거나 편다: 폴더 줄은 폴더, sub가 있는 main 줄은 그 main, sub 줄은 그 main(커서는 main 줄로),
-- sub가 없는 main 줄은 그 폴더(커서는 폴더 줄로)
function M.fold(t, list)
  local rows = M.rows(t, list)
  local row = rows[M.cursor_index(t, rows)]
  if not row then return end
  local main
  if row.kind == "session" and row.parent then
    main = row.parent
  elseif row.kind == "session" and M.is_block(row) then
    main = row.s.session_id
  end
  if main then
    M.toggle_main(t, list, main)
  else
    M.toggle_folder(t, list, row.cwd)
  end
end

-- a: 커서가 있는 폴더에 새 세션 ({ new = 폴더 } | { notify = 글 키 })
function M.new_here(t, list)
  local rows = M.rows(t, list)
  local r = rows[M.cursor_index(t, rows)]
  if r then return { new = r.cwd } end
  return { notify = "no_sessions", level = "info" }
end

-- s: 커서 줄의 main 아래에 sub (sub 줄이면 그 main). 폴더는 main의 폴더. 폴더 줄에서는 알리기만
function M.new_sub_here(t, list)
  local rows = M.rows(t, list)
  local r = rows[M.cursor_index(t, rows)]
  if not r then return { notify = "no_sessions", level = "info" } end
  if r.kind == "session" and r.parent then return { new_sub = r.parent } end
  if r.kind == "session" then return { new_sub = r.s.session_id } end
  return { notify = "sub_needs_session_row", level = "warn" }
end

-- y·r·c: 커서 줄 (보이는 커서 줄로 본다)
function M.cursor_row(t, list)
  local rows = M.rows(t, list)
  return rows[M.cursor_index(t, rows)]
end

-- <A-j> <A-k>: 커서 줄과 자리를 맞바꿀, 화면에서 바로 아래·위의 같은 묶음 줄 (폴더끼리, 같은 폴더의 main끼리, 같은 main의 sub끼리).
-- 차례는 코어가 가진다. { session = id, with = id } | { folder = 폴더, with = 폴더 } | nil (끝이거나 고르기 중)
function M.move_target(t, list, down)
  if t.select then return nil end
  local rows = M.rows(t, list)
  local at = M.cursor_index(t, rows)
  local me = rows[at]
  if not me then return nil end
  -- 코어의 main은 부모가 없는 세션이다: 부모가 목록에 없어 main으로 그린 세션은 옮기지 않는다 (코어가 거절한다)
  local function core_main(r) return r.kind == "session" and r.s.parent_session_id == nil end
  if me.kind == "session" and me.parent == nil and not core_main(me) then return nil end
  local function same(r)
    if me.kind == "folder" then return r.kind == "folder" end
    if r.kind ~= "session" or r.parent ~= me.parent then return false end
    return me.parent ~= nil or (r.cwd == me.cwd and core_main(r))
  end
  -- 다른 묶음(다른 폴더·다른 main)을 건너가지 않는다
  local function crosses(r)
    if me.kind == "folder" then return false end
    if me.parent then return r.parent == nil end
    return r.kind == "folder"
  end
  local from, to, step = at + 1, #rows, 1
  if not down then from, to, step = at - 1, 1, -1 end
  for i = from, to, step do
    local r = rows[i]
    if same(r) then
      if me.kind == "folder" then return { folder = me.cwd, with = r.cwd } end
      return { session = me.s.session_id, with = r.s.session_id }
    end
    if crosses(r) then return nil end
  end
  return nil
end

-- d: 고르기 중이면 고른 것 + 범위, 아니면 커서의 세션 ({ delete = ids } | { notify, level })
function M.delete(t, list)
  local rows = M.rows(t, list)
  local ids
  if t.select then
    ids = M.selected_ids(t, rows)
  else
    local r = rows[M.cursor_index(t, rows)]
    ids = (r and r.kind == "session") and { r.s.session_id } or {}
  end
  if #ids == 0 then
    if t.select then return { notify = "none_selected", level = "info" } end
    return { notify = "folder_row_not_deleted", level = "warn" }
  end
  return { delete = ids }
end

-- V: 고르기를 시작하거나, 범위를 새로 시작한다. 범위가 있으면 (고르지 않고) 범위만 닫는다
function M.start_select(t)
  if not t.select then
    t.select = { anchor = t.cursor, marked = {} }
  elseif t.select.anchor then
    t.select.anchor = nil
  else
    t.select.anchor = t.cursor
  end
end

-- Esc: 고르기를 그만둔다
function M.cancel(t)
  t.select = nil
end

-- 고르기 중이면 (고른 수, 범위가 있나)
function M.select_status(t, rows)
  if not t.select then return nil end
  return #M.selected_ids(t, rows), t.select.anchor ~= nil
end

local function keep_cursor_shown(t, list)
  local rows = M.rows(t, list)
  if t.cursor and not index_of(rows, t.cursor) then
    if t.current then
      M.reveal(t, list, t.current)
    else
      M.first(t, list)
    end
  end
end

-- H: 모든 세션 ↔ 진입 경로 아래 (지금 main만 보기는 끈다). 커서 줄이 숨으면 지금 세션으로
function M.toggle_scope(t, list)
  t.all = not t.all
  t.main_only = false
  keep_cursor_shown(t, list)
end

-- M: 지금 main만 ↔ 그 전 범위. 커서 줄이 숨으면 지금 세션으로
function M.toggle_main_only(t, list)
  t.main_only = not t.main_only
  keep_cursor_shown(t, list)
end

-- 목록이 바뀌었다 (지움 등): 커서가 따라가던 줄이 없어졌으면 그 자리에 올라오는 줄(아래 줄, 끝이면 윗줄)로 (vim에서 줄을 지웠을 때처럼).
-- old는 바뀌기 전의 줄들
function M.follow(t, old, rows)
  if t.cursor == nil or index_of(rows, t.cursor) then return end
  local at = index_of(old, t.cursor) or t.cursor_at
  local keep = {}
  for _, r in ipairs(rows) do keep[r.key] = true end
  local n = 0
  for i = 1, math.min(at - 1, #old) do
    if keep[old[i].key] then n = n + 1 end
  end
  M.move_to(t, rows, math.max(1, math.min(n + 1, #rows)))
  -- 고른 것에서 없어진 세션을 뺀다
  if t.select then
    for id in pairs(t.select.marked) do
      if not keep[session_key(id)] then t.select.marked[id] = nil end
    end
    if t.select.anchor and not keep[t.select.anchor] then t.select.anchor = nil end
  end
end

return M
