-- porchr-code pickers: canvas 고르기 창(`canvas.pick`)·buffer 고르기 창(`buffer.pick`) (porchr#46, 플러그인 API 3, porchr.ui.select 위에)
--
-- canvas 고르기: 캔버스를 canvas buffer(읽기 전용, 파일이 바뀌면 다시 그린다)로 연다 (porchr#47).
-- - 캔버스만: 지금 세션의 main 폴더 `.porchr/canvas/` 아래 `.md` (하위 폴더까지, 숨은 폴더라 따로 읽는다, sub 세션은 그 main의 것).
--   줄은 그 폴더에서 상대 경로. 세션 폴더의 다른 `.md`나 앞서 연 것은 보이지 않는다 (porchr-ui도 캔버스 밖은 열지 않는다)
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
  empty = L("캔버스가 없다 (%s 아래 .md)", "No canvases (.md under %s)"),
  hint = L("Enter 열기 · Ctrl+T 새 탭에 · 글자로 거르기 · Esc 닫기", "Enter open · Ctrl+T in a new tab · type to filter · Esc close"),
  buffers_title = L(" buffer 고르기 (%d개) ", " Pick a buffer (%d) "),
  buffers_hint = L("Enter 지금 window에 · 글자로 거르기 · Esc 닫기", "Enter show in this window · type to filter · Esc close"),
  session = L("세션", "session"),
  hidden = L(" (숨음)", " (hidden)"),
}

local M = { text = TEXT }

-- 한도: 캔버스 폴더 아래를 너무 깊게·많이 읽지 않는다
M.MAX_DEPTH = 8
M.MAX_FILES = 400
M.MAX_DIRS = 2000
-- 캔버스 폴더 (main 폴더 아래, porchr 코어와 같은 자리)
M.DIR = ".porchr/canvas"

-- 캔버스 파일인가 (코어와 같이 끝이 .md)
local function is_md(name)
  return name:sub(-3) == ".md"
end

-- 폴더 아래 .md (상대 경로, 숨은 폴더까지)
function M.scan(root)
  local out, dirs = {}, 0
  local function walk(dir, rel, depth)
    if depth > M.MAX_DEPTH or #out >= M.MAX_FILES or dirs >= M.MAX_DIRS then return end
    dirs = dirs + 1
    local list = P.fs.dir(dir)
    if not list then return end
    local subdirs = {}
    for _, e in ipairs(list) do
      if e.dir then
        subdirs[#subdirs + 1] = e.name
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

-- 지금 세션의 main 폴더: sub면 부모 세션의 폴더, 부모가 목록에 없으면 자기 폴더 (porchr 코어와 같은 규칙)
local function main_folder()
  local st = P.state() or {}
  local by = {}
  for _, s in ipairs(P.sessions() or {}) do by[s.session_id] = s end
  local me = by[st.session_id or ""]
  if me and me.parent_session_id and by[me.parent_session_id] then return by[me.parent_session_id].cwd end
  return st.cwd
end

-- 줄들: { shown, path }, 캔버스 폴더
function M.items()
  local main = main_folder()
  local items, seen = {}, {}
  if not main then return items, nil end
  local root = main .. "/" .. M.DIR
  if P.fs.is_dir(root) then
    for _, rel in ipairs(M.scan(root)) do
      local path = root .. "/" .. rel
      local real = P.fs.realpath(path) or path
      if not seen[real] then
        seen[real] = true
        items[#items + 1] = { shown = rel, path = real }
      end
    end
  end
  return items, root
end

P.action.register("canvas.pick", function(ctx)
  local where = ctx.args and ctx.args.where or nil
  local items, root = M.items()
  lists.select(items, {
    prompt = TEXT.title,
    hint = TEXT.hint,
    empty = string.format(TEXT.empty, root or M.DIR),
    format_item = function(it) return { it.shown } end,
    keys = {
      ["<C-t>"] = function(it, _, h)
        if not it then return end
        h.close()
        P.action("canvas.open", { path = it.path, where = "tab" })
      end,
    },
  }, function(it)
    if not it then return end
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
