-- porchr-code pickers: canvas 고르기 창(`canvas.pick`)·buffer 고르기 창(`buffer.pick`) (porchr#46, 플러그인 API 3, porchr.ui.select 위에)
--
-- canvas 고르기: Markdown 파일을 canvas buffer(읽기 전용, 파일이 바뀌면 다시 그린다)로 연다.
-- - 맨 위에 캔버스: main 세션 폴더의 `.porchr/canvas/` 아래 `.md` (하위 폴더까지, sub 세션은 그 main의 것). 숨은 폴더라 따로 읽는다.
--   줄은 그 폴더에서 상대 경로
-- - 그 아래 세션 폴더 아래 `.md` (숨은 폴더와 node_modules·target 같은 큰 폴더는 건너뛴다, 깊이·수 한도). 줄은 세션 폴더에서 상대 경로
-- - 그다음 이 porchr-ui에서 앞서 연 것 가운데 위에 없는 것 (최근 것부터)
-- - Enter: porchr.action("canvas.open", { path, where }). where는 이 창을 부른 쪽이 준 것 (`canvas.pick{ where = "below" }`처럼),
--   없으면 엔진이 정한다 (지금 window가 canvas면 그 window에, 대화를 보이면 오른쪽에 나눠서). Ctrl+T는 새 탭에 (where = "tab")
-- - 파일은 엔진 읽기 porchr.fs로 읽는다 (열 때 한 번)
-- buffer 고르기: 지금 탭의 buffer 목록 (porchr.tabs()에서 current인 탭의 buffers) 차례대로, 커서는 지금 buffer. Enter는
-- porchr.action("buffer.select", { index })
local P = porchr
local C = require("porchr_code.pickers.common")
local lists = require("porchr_code.pickers.lists")
local L = C.L

local TEXT = {
  title = L(" 캔버스 열기 ", " Open canvas "),
  canvas = L("캔버스", "canvas"),
  doc = L("문서", "doc"),
  recent = L("최근", "recent"),
  empty = L("열 Markdown 파일이 없다 (.porchr/canvas/ 아래나 세션 폴더 아래 .md)", "No Markdown files (.md under .porchr/canvas/ or the session folder)"),
  hint = L("Enter 열기 · Ctrl+T 새 탭에 · 글자로 거르기 · Esc 닫기", "Enter open · Ctrl+T in a new tab · type to filter · Esc close"),
  buffers_title = L(" buffer 고르기 (%d개) ", " Pick a buffer (%d) "),
  buffers_hint = L("Enter 지금 window에 · 글자로 거르기 · Esc 닫기", "Enter show in this window · type to filter · Esc close"),
  session = L("세션", "session"),
  hidden = L(" (숨음)", " (hidden)"),
}

local M = { text = TEXT }

-- 한도: 세션 폴더 아래를 너무 깊게·많이 읽지 않는다 (큰 저장소에서 창이 늦게 뜨지 않게)
M.MAX_DEPTH = 6
M.MAX_FILES = 400
M.MAX_DIRS = 2000
-- 건너뛰는 폴더 (숨은 폴더는 늘)
M.SKIP = { node_modules = true, target = true, dist = true, build = true, vendor = true, __pycache__ = true }

-- 앞서 연 canvas (최근 것이 뒤)
local recent = {}

local function is_md(name)
  local lower = name:lower()
  return lower:sub(-3) == ".md" or lower:sub(-9) == ".markdown"
end

-- 폴더 아래 .md (상대 경로). hidden이면 숨은 폴더도 들어간다
function M.scan(root, hidden)
  local out, dirs = {}, 0
  local function walk(dir, rel, depth)
    if depth > M.MAX_DEPTH or #out >= M.MAX_FILES or dirs >= M.MAX_DIRS then return end
    dirs = dirs + 1
    local list = P.fs.dir(dir)
    if not list then return end
    local subdirs = {}
    for _, e in ipairs(list) do
      local skip = (not hidden and e.name:sub(1, 1) == ".") or M.SKIP[e.name]
      if e.dir then
        if not skip then subdirs[#subdirs + 1] = e.name end
      elseif is_md(e.name) and #out < M.MAX_FILES then
        out[#out + 1] = (rel == "" and e.name) or (rel .. "/" .. e.name)
      end
    end
    for _, name in ipairs(subdirs) do
      walk(dir .. "/" .. name, (rel == "" and name) or (rel .. "/" .. name), depth + 1)
    end
  end
  walk(root, "", 0)
  return out
end

-- 지금 세션과 그 main의 폴더
local function folders()
  local st = P.state() or {}
  local cwd = st.cwd
  local main_cwd = cwd
  local by = {}
  for _, s in ipairs(P.sessions() or {}) do by[s.session_id] = s end
  local me = by[st.session_id or ""]
  if me and me.parent_session_id and by[me.parent_session_id] then main_cwd = by[me.parent_session_id].cwd end
  return cwd, main_cwd
end

-- 줄들: { tag, shown, path }
function M.items()
  local cwd, main_cwd = folders()
  local items, seen = {}, {}
  local function add(tag, shown, path)
    local real = P.fs.realpath(path) or path
    if seen[real] then return end
    seen[real] = true
    items[#items + 1] = { tag = tag, shown = shown, path = real }
  end
  if main_cwd then
    local root = main_cwd .. "/.porchr/canvas"
    if P.fs.is_dir(root) then
      for _, rel in ipairs(M.scan(root, true)) do add(TEXT.canvas, rel, root .. "/" .. rel) end
    end
  end
  if cwd and P.fs.is_dir(cwd) then
    for _, rel in ipairs(M.scan(cwd, false)) do add(TEXT.doc, rel, cwd .. "/" .. rel) end
  end
  for i = #recent, 1, -1 do
    local p = recent[i]
    if P.fs.realpath(p) then add(TEXT.recent, p, p) end
  end
  return items
end

local function remember(path)
  for i = #recent, 1, -1 do
    if recent[i] == path then table.remove(recent, i) end
  end
  recent[#recent + 1] = path
  if #recent > 50 then table.remove(recent, 1) end
end

P.action.register("canvas.pick", function(ctx)
  local where = ctx.args and ctx.args.where or nil
  local items = M.items()
  lists.select(items, {
    prompt = TEXT.title,
    hint = TEXT.hint,
    empty = TEXT.empty,
    col_max = 8,
    format_item = function(it) return { it.tag, it.shown } end,
    keys = {
      ["<C-t>"] = function(it, _, h)
        if not it then return end
        h.close()
        remember(it.path)
        P.action("canvas.open", { path = it.path, where = "tab" })
      end,
    },
  }, function(it)
    if not it then return end
    remember(it.path)
    P.action("canvas.open", { path = it.path, where = where })
  end)
end, { desc = L("canvas 열기 (고르기 창)", "Open canvas (picker)"), count = false })

-- 지금 탭 (porchr.tabs()에서 current)
local function current_tab()
  for _, t in ipairs(P.tabs() or {}) do
    if t.current then return t end
  end
end

P.action.register("buffer.pick", function()
  local tab = current_tab()
  if not tab then return end
  local items = {}
  for i, b in ipairs(tab.buffers or {}) do
    local tag = b.kind == "session" and TEXT.session or TEXT.canvas
    local name = b.name or "?"
    if b.kind == "session" and b.id == tab.session_id and not tab.session_shown then name = name .. TEXT.hidden end
    items[#items + 1] = { index = i, tag = tag, name = name, path = b.path }
  end
  lists.select(items, {
    prompt = string.format(TEXT.buffers_title, #items),
    hint = TEXT.buffers_hint,
    cursor = tab.buffer,
    col_max = 8,
    format_item = function(it) return { it.tag, it.name } end,
  }, function(it)
    if it then P.action("buffer.select", { index = it.index }) end
  end)
end, { desc = L("buffer 고르기 (이 탭)", "Pick a buffer (this tab)"), count = false })

return M
