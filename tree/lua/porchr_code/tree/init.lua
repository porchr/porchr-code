-- porchr-code tree: 세션 트리 창 (플러그인 API 3). 창 이름 "tree", 왼쪽 위아래 끝까지 (자리는 layout 플러그인이, 좁으면 떠 있는 창).
-- 줄과 동작은 model.lua, 여기는 창·그리기·동작 등록·키·이벤트. 동작 이름은 tree.* (조작 플러그인이 다른 키에 묶을 수 있다,
-- 내장 키맵의 Ctrl+T·트리 안 화살표도 이 동작을 부른다). 키는 조작 모양마다: 지금은 "nvim"(porchr-nvim)
--
-- 옵션 (porchr.opt, 사용자 init.lua에서): tree_width (기본 32, 16~80), tree_open (기본 false: 띄울 때·새 탭에 열어 두기, 트리로 가지는
-- 않는다), tree_scope (기본 "under": 띄운 폴더와 그 아래 폴더의 세션, "all": 모든 세션. 그 뒤로는 tree.scope가 탭마다 바꾸고 porchr-ui를 닫을
-- 때까지).
-- 탭마다 (porchr#46): 열림·폭(넓게 보기)·커서·접힘·보기 범위·고르기는 탭마다 따로다. 창은 연 탭에 속한다 (엔진이 다른 탭의 붙은 창을
-- 치워 두고 돌아오면 되살린다). 탭이 바뀌면(on_ui "tabs") 그 탭의 상태로 바꾸고, 처음 가는 탭은 새 상태(닫힌 트리)로 시작한다
local P = porchr
local model = require("porchr_code.tree.model")

local M = {}

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  empty = L("세션이 없다", "No sessions"),
  title = L(" 세션 %d개 ", " Sessions (%d) "),
  title_all = L(" 모든 세션 %d개 ", " All sessions (%d) "),
  title_under = L(" %s 아래 %d/%d ", " Under %s %d/%d "),
  title_main = L(" 지금 main만 %d/%d ", " Current main only %d/%d "),
  selecting = L(" 고르기 %d개 ", " %d selected "),
  hint_pick = L("고르기/풀기", "select/unselect"),
  hint_delete = L("지우기", "delete"),
  hint_cancel = L("그만", "cancel"),
  no_sessions = L("세션이 없다", "No sessions"),
  sub_needs_session_row = L("sub는 main 줄(이나 그 sub 줄)에서 만든다", "Put the cursor on a main (or one of its subs) to make a sub"),
  none_selected = L("고른 세션이 없다", "No sessions selected"),
  folder_row_not_deleted = L("폴더 줄은 지우지 않는다 (세션 줄에서, 여러 개는 V로 고른다)", "Folder rows aren't deleted (use a session row, or V to select several)"),
  yanked = L("%s를 복사했다: %s", "Copied the %s: %s"),
  yanked_register = L("%s를 porchr 레지스터에만 넣었다: %s (시스템 클립보드에도 넣으려면 porchr.opt.clipboard = \"unnamedplus\")",
    "Put the %s in the porchr register only: %s (for the system clipboard too: porchr.opt.clipboard = \"unnamedplus\")"),
  session_id = L("세션 id", "session id"),
  folder_path = L("폴더 경로", "folder path"),
  rename_folder = L("폴더 줄은 바꿀 이름이 없다", "A folder row has no name to change"),
  tab_folder = L("새 탭에는 세션 줄을 연다 (폴더 줄이다)", "A new tab opens a session row (this is a folder)"),
  fork_folder = L("fork는 세션 줄에서 한다 (폴더 줄이다)", "Fork works on a session row (this is a folder)"),
  close_folder = L("에이전트 프로세스 닫기는 세션 줄에서 한다 (폴더 줄이다)", "Closing the agent process works on a session row (this is a folder)"),
  scope_unknown = L("진입 경로를 몰라서 늘 모든 세션을 보인다", "The folder porchr-ui was opened in is unknown, so all sessions are always shown"),
  scope_bad = L("porchr.opt.tree_scope는 under나 all이다: %s", "porchr.opt.tree_scope must be under or all: %s"),
  no_place = L("세션 트리를 놓을 자리가 없다: 배치에 \"tree\" 칸이 없다 (porchr-code.layout을 껐나?)",
    "No place for the session tree: the layout has no \"tree\" slot (is porchr-code.layout turned off?)"),
}

-- 옵션 기본값 (엔진이 아니라 이 플러그인의 옵션이다. 사용자 init.lua가 나중에 바꾸면 그것을 쓴다: 쓸 때 읽는다)
if P.opt.tree_width == nil then P.opt.tree_width = 32 end
if P.opt.tree_open == nil then P.opt.tree_open = false end
if P.opt.tree_scope == nil then P.opt.tree_scope = "under" end

-- 이름표 기본값 (테마 파일·사용자가 정한 것을 덮지 않는다). TreeFolder·TreeCurrent·TreeCursorLine은 엔진도 쓴다 (고르기 창·머리줄)
P.hl.set("TreeCursor", { link = "Attention", bold = true, default = true }) -- 커서 ❯
P.hl.set("TreePicked", { link = "Ok", default = true })                     -- 여러 개 고르기: 고른 줄 이름
P.hl.set("TreePickedBold", { link = "TreePicked", bold = true, default = true }) -- 고른 줄 표시, 고르기 중 테두리
P.hl.set("TreeFolderBold", { link = "TreeFolder", bold = true, default = true }) -- 커서 줄의 폴더 이름 (트리에 있을 때)
P.hl.set("TreeCurrentBold", { link = "TreeCurrent", bold = true, default = true })
P.hl.set("TreeWaiting", { link = "StateWaiting", bold = true, default = true }) -- 답 대기 수
P.hl.set("TreeDeleting", { link = "Error", default = true })                 -- 지우는 중인 세션의 지우기 아이콘 (세션 고르기 창도)
-- 지금 연 세션 줄 바탕 (포커스와 상관없이 줄 끝까지, 커서 줄과 다른 색). 기본값은 바탕 없이: 테마가 정한다 (밝은·어두운 바탕을 모르는 채로
-- 한 색을 칠하지 않게). 내장 테마 셋은 정한다
P.hl.set("TreeCurrentLine", { default = true })

-- 글 폭 (한글 두 칸). ASCII만이면 바이트 수 (세션이 많을 때 그리기마다 엔진을 부르지 않게)
local str_width = P.str.width
local function W(s)
  if not s:find("[\128-\255]") then return #s end
  return str_width(s)
end
local function sat(n) return n > 0 and n or 0 end
local function clamp(v, lo, hi, def)
  v = tonumber(v) or def
  return math.max(lo, math.min(hi, math.floor(v)))
end
-- 아이콘은 그리기 한 번 동안 한 번만 읽는다 (세트는 그동안 바뀌지 않는다)
local icon_cache = nil
local function icon(name, def)
  if icon_cache then
    local key = name .. "\0" .. (def or "")
    local g = icon_cache[key]
    if g == nil then
      g = P.icons.get(name, def)
      icon_cache[key] = g
    end
    return g
  end
  return P.icons.get(name, def)
end

-- 도는 아이콘 (점자 스피너·80ms, 엔진의 도는 아이콘과 같은 칸·같은 시각으로 돈다). 상태 칸은 세 글자 폭으로
local SPINNER = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local function pad3(s)
  local n = utf8.len(s) or #s
  if n < 3 then return s .. string.rep(" ", 3 - n) end
  return s
end
local SPIN = {}
for k, f in ipairs(SPINNER) do SPIN[k] = pad3(f) end

-- 홈 폴더는 ~로 줄인다 (홈이 /Users/a면 /Users/ab는 그대로)
local function home_short(path)
  local home = (os.getenv("HOME") or ""):gsub("/+$", "")
  if home ~= "" and (path == home or path:sub(1, #home + 1) == home .. "/") then
    return "~" .. path:sub(#home + 1)
  end
  return path
end

-- 앞을 잘라 폭에 맞춘다 (…로 시작)
local function truncate_left(s, width)
  if W(s) <= width then return s end
  local chars = {}
  for _, c in utf8.codes(s) do chars[#chars + 1] = utf8.char(c) end
  local out, w = {}, 1
  for k = #chars, 1, -1 do
    local cw = W(chars[k])
    if w + cw > width then break end
    w = w + cw
    table.insert(out, 1, chars[k])
  end
  return "…" .. table.concat(out)
end

local function truncate(s, width) return P.str.truncate(s, width, "…") end

-- 세션의 보이는 이름 (이름이 없으면 세션 id 8자), 앞에 출처 아이콘 (fork ⑂, 이어받기 ⤷)
local function label(i)
  local name = (i.title or i.session_id:sub(1, 8)):gsub("\n", " ")
  local a = i.adopted_from
  local ic
  if type(a) == "table" then
    ic = a.fork and icon("Forked") or icon("Adopted")
  elseif i.forked_from ~= nil then
    ic = icon("Forked")
  end
  if ic then return ic .. " " .. name end
  return name
end

-- 흐름의 단계 (② 분석)
local function step_badge(i)
  local f = i.flow_step
  if type(f) ~= "table" or f.index == nil then return "" end
  local n = math.floor(f.index)
  local c = (n >= 1 and n <= 20) and utf8.char(0x2460 + n - 1) or (n .. ".")
  return " " .. c .. " " .. (f.name or "")
end

-- 상태 칸: (글, 이름표, 도나). 지우는 중이 먼저 (코어가 뒤에서 지우고, 다 지우면 줄이 없어진다), 그다음 답 대기 수. 쉬지만 백그라운드
-- 작업(백그라운드 명령·하위 에이전트)이 남은 세션은 쉼과 같은 색의 다른 아이콘 (글은 칠 수 있지만 안에서 일이 남았다)
local function state_mark(i)
  if i.deleting then return icon("SessionDeleting", "✗"), "TreeDeleting", false end
  if (i.waiting or 0) > 0 then return icon("SessionWaiting") .. i.waiting, "TreeWaiting", false end
  if i.state == "running" or i.state == "awaiting_permission" then return nil, "StateRunning", true end
  if i.state == "idle" and (i.background_task_count or 0) > 0 then return icon("SessionBackground", "↻"), "StateIdle", false end
  if i.state == "idle" then return icon("SessionIdle"), "StateIdle", false end
  return icon("SessionExited"), "StateExited", false
end

-- sub의 폴더가 main 폴더 아래면 그 상대 경로 (같으면 "", 아래가 아니면 nil)
local function rel_path(cwd, base)
  if cwd == base then return "" end
  local pre = base == "/" and "/" or (base .. "/")
  if cwd:sub(1, #pre) == pre then return cwd:sub(#pre + 1) end
  return nil
end

-- 트리 sub 줄에서 상대 경로가 넘칠 때 세션 이름에 남기는 칸
local NAME_MIN = 10

-- ── 상태 ──
local t = model.new()
local list = {}     -- porchr.sessions()
local rows = {}     -- 지금 줄
local buf = P.buf.create()
local win = nil     -- 열린 창
local focused = false
local back = nil    -- 트리에 들어오기 전 창 (Enter·닫기로 돌아갈 곳)
local screen_w = 0
local view_w = 0    -- 창의 글 칸 폭 (on_ui "win")
local started = false
local last_width = nil
-- 지금 상태가 속한 탭 (porchr.tabs()의 id)과 다른 탭들의 상태 ([탭 id] = { t, rows, win, focused, back, view_w, last_width })
local tab_id = nil
local saved = {}

-- 한 줄을 자르지 않고 그릴 폭 (넓게 보기)
local function row_width(r)
  local function wait(n) return (r.collapsed and n > 0) and (1 + W(icon("SessionWaiting")) + #tostring(n)) or 0 end
  local function count(n) return (r.collapsed or r.kind == "folder") and (3 + #tostring(n)) or 0 end
  if r.kind == "folder" then
    local g = icon(r.collapsed and "FolderClosed" or "FolderOpen", "")
    local folder = g == "" and 0 or (W(g) + 1)
    return 2 + 2 + folder + W(home_short(r.cwd)) + count(r.count) + wait(r.waiting)
  end
  local i = r.s
  local lead = r.parent and 4 or 2
  local step = step_badge(i)
  local relw = 0
  if r.parent then
    local p = rel_path(i.cwd, r.cwd)
    if p and p ~= "" then relw = 3 + W(p) end
  end
  local q = i.queued_messages or 0
  local mail = q > 0 and (1 + W(icon("Mail")) + #tostring(q)) or 0
  return 2 + lead + 3 + W(label(i)) + W(step) + relw + count(r.count) + wait(r.waiting) + mail
end

-- 트리 폭 (layout 플러그인이 묻는다): porchr.opt.tree_width, 넓게 보기면 보이는 줄 중 가장 긴 것을 자르지 않는 폭
-- (화면 폭의 60%까지, 옵션 폭보다 좁아지지 않는다)
function M.width(screen_width)
  local base = clamp(P.opt.tree_width, 16, 80, 32)
  if not t.wide then return base end
  local need = 0
  for _, r in ipairs(rows) do need = math.max(need, row_width(r)) end
  need = need + 2
  local cap = math.max(math.floor((screen_width or 0) * 60 / 100), base)
  return math.max(base, math.min(need, cap))
end

-- 트리가 떠 있는 창인가: 엔진이 마지막으로 푼 배치에서 (사용자가 배치를 바꿨어도 맞다). 아직 풀지 않았으면 layout 플러그인의 규칙
local function floating()
  if win then
    local ok, v = pcall(P.win.get_view, win)
    if ok and v and v.placed ~= nil then return v.floating == true end
  end
  local ok, layout = pcall(require, "porchr_code.layout")
  if ok and type(layout) == "table" and layout.tree_floating then return layout.tree_floating(screen_w) end
  return screen_w < 100
end

-- 동작을 시작할 때 세션 목록·지금 세션·포커스를 다시 맞춘다 (이벤트를 놓친 때에도 낡은 줄을 겨누지 않게)
local start, sync
local function in_tree()
  sync()
  local s = P.state()
  return s ~= nil and s.focus == "tree"
end

-- ── 그리기 ──
local function line_for(r, here, picked, w)
  local c = {}
  local function add(text, hl) c[#c + 1] = { text, hl } end
  local strong = here and focused
  -- 커서 ❯는 트리에 포커스가 있을 때만 (없으면 지금 세션 줄 바탕만 남는다)
  add(strong and "❯" or " ", "TreeCursor")
  add(picked and icon("Picked", "●") or " ", "TreePickedBold")
  if r.kind == "folder" then
    local g = icon(r.collapsed and "FolderClosed" or "FolderOpen", "")
    local folder = g == "" and "" or (g .. " ")
    local count = " (" .. r.count .. ")"
    local wait = (r.collapsed and r.waiting > 0) and (" " .. icon("SessionWaiting") .. r.waiting) or ""
    local room = math.max(w - (2 + 2 + W(folder) + W(count) + W(wait)), 4)
    add(r.collapsed and "▸ " or "▾ ", "Dim")
    add(folder, "TreeFolder")
    add(truncate_left(home_short(r.cwd), room), strong and "TreeFolderBold" or "TreeFolder")
    add(count, "Dim")
    add(wait, "TreeWaiting")
    return c
  end
  local i = r.s
  local mark, mark_hl, spinning = state_mark(i)
  local name_hl
  if picked then
    name_hl = strong and "TreePickedBold" or "TreePicked"
  elseif i.session_id == t.current then
    name_hl = strong and "TreeCurrentBold" or "TreeCurrent"
  elseif strong then
    name_hl = { bold = true }
  end
  -- 지우는 중인 세션은 이름을 흐리게 (고른 줄은 고른 색 그대로)
  if i.deleting and not picked then name_hl = "Dim" end
  -- main·sub: sub가 있는 main은 접기 표시(폴더 줄과 같은 자리), sub는 한 칸 더 들여서. sub의 폴더가 main의 폴더와 다르면 그 상대 경로를 흐리게.
  -- 접힌 main에는 sub 수와 안쪽까지 합한 답 대기 수
  local lead = "  "
  if r.parent then
    lead = "    "
  elseif model.is_block(r) then
    lead = r.collapsed and "▸ " or "▾ "
  end
  local count = r.collapsed and (" (" .. r.count .. ")") or ""
  local wait = (r.collapsed and r.waiting > 0) and (" " .. icon("SessionWaiting") .. r.waiting) or ""
  -- 우편함에 전하기를 기다리는 글 수 (턴이 끝나면 전한다)
  local q = i.queued_messages or 0
  local mail = q > 0 and (" " .. icon("Mail") .. q) or ""
  local avail = sat(w - (2 + W(lead) + 3 + W(count) + W(mail) + W(wait)))
  local name = label(i)
  -- 흐름의 단계: 좁으면 이름 몫(NAME_MIN칸까지)을 남기고 단계 이름을 줄인다
  local step = truncate(step_badge(i), math.max(sat(avail - math.min(W(name), NAME_MIN)), 3))
  avail = sat(avail - W(step))
  -- 상대 경로는 이름 몫을 남기고 남는 칸에, 넘치면 앞을 자른다. 6칸도 없으면 뺀다
  local rel_room = sat(avail - NAME_MIN)
  local rel = ""
  if r.parent then
    local p = rel_path(i.cwd, r.cwd)
    if p and p ~= "" and rel_room >= 6 then rel = " · " .. truncate_left(p, rel_room - 3) end
  end
  local room = math.max(sat(avail - W(rel)), 4)
  add(lead, "Dim")
  if spinning then
    c[#c + 1] = { SPIN[1], mark_hl, anim = { frames = SPIN, ms = 80 } }
  else
    add(pad3(mark), mark_hl)
  end
  add(truncate(name, room), name_hl)
  add(step, "Info")
  add(rel .. count, "Dim")
  -- 좁으면 뒤가 잘린다: 답 대기 수를 먼저
  add(wait, "TreeWaiting")
  add(mail, "Info")
  -- 지금 연 세션 줄은 포커스와 상관없이 줄 끝까지 바탕 (커서가 이 줄 위면 엔진이 커서 줄 바탕을 덮는다)
  if i.session_id == t.current then c.line_hl = "TreeCurrentLine" end
  return c
end

local function inner_width()
  if view_w > 0 then return view_w end
  return math.max(M.width(screen_w) - 2, 1)
end

local function title_text(w)
  local shown, all = model.counts(t, list)
  if model.main_only_shown(t, list) then return string.format(TEXT.title_main, shown, all) end
  if t.root and model.under_root(t) and shown < all then
    -- 경로 말고 나머지 글의 폭을 빼고 남는 칸에 경로 (언어마다 경로 자리가 다르다)
    local rest = string.format(TEXT.title_under, "", shown, all)
    local path = truncate_left(home_short(t.root), math.max(w - W(rest), 4))
    return string.format(TEXT.title_under, path, shown, all)
  end
  if t.root and not model.under_root(t) then return string.format(TEXT.title_all, all) end
  return string.format(TEXT.title, all)
end

-- 제목·테두리 (고르기 중이면 고른 수와 쓸 키를 아래 테두리에)
local function set_frame()
  if not win then return end
  local w = inner_width()
  local n = model.select_status(t, rows)
  if n then
    local hint = {}
    for _, h in ipairs({ { "tree.open", TEXT.hint_pick }, { "tree.delete", TEXT.hint_delete }, { "tree.cancel", TEXT.hint_cancel } }) do
      local k = P.keymap.lookup(h[1])
      if k then hint[#hint + 1] = k .. " " .. h[2] end
    end
    local footer = {}
    if #hint > 0 then footer = { { truncate(" " .. table.concat(hint, " · ") .. " ", w), "TreePicked" } } end
    P.win.set_config(win, {
      title = { { string.format(TEXT.selecting, n) } },
      footer = footer,
      winhl = { CursorLine = "TreeCursorLine", WinBorder = "TreePickedBold", WinBorderNC = "TreePickedBold" },
    })
  else
    P.win.set_config(win, { title = { { title_text(w) } }, footer = {}, winhl = { CursorLine = "TreeCursorLine" } })
  end
end

local function sync_cursor()
  if win and #rows > 0 then P.win.set_cursor(win, model.cursor_index(t, rows) - 1) end
end

-- 줄을 다시 만든다 (목록·접기·범위가 바뀌었다). 넓게 보기면 폭이 바뀔 수 있다: 배치를 다시
local function rebuild(old)
  local before = old or rows
  rows = model.rows(t, list)
  model.follow(t, before, rows)
  local width = M.width(screen_w)
  if win and width ~= last_width then
    last_width = width
    P.layout.refresh()
  end
end

local function render()
  if not win then return end
  icon_cache = {}
  local w = inner_width()
  local lines = {}
  if #rows == 0 then
    lines[1] = { { "  " .. TEXT.empty, "Dim" } }
  else
    local a, b = model.range(t, rows)
    local cur = model.cursor_index(t, rows)
    for k, r in ipairs(rows) do
      lines[k] = line_for(r, k == cur, model.is_selected(t, rows, k, a, b), w)
    end
  end
  P.buf.set_lines(buf, lines)
  icon_cache = nil
  sync_cursor()
  set_frame()
end

-- 커서만 옮겼다: 고르기 중이 아니면 두 줄만 다시
local function cursor_moved(old_index)
  if not win then return end
  if t.select or #rows == 0 then
    render()
    return
  end
  local w = inner_width()
  local cur = model.cursor_index(t, rows)
  for _, k in ipairs({ old_index, cur }) do
    if k and rows[k] then
      P.buf.set_lines(buf, { line_for(rows[k], k == cur, false, w) }, { start = k - 1, stop = k })
    end
  end
  sync_cursor()
end

-- 상태를 바꾼 뒤: 줄을 다시 만들고 그린다
local function refresh()
  rebuild()
  render()
end

-- ── 창 ──
local function open()
  rebuild()
  if t.current then model.reveal(t, list, t.current) end
  rows = model.rows(t, list)
  last_width = M.width(screen_w)
  win = P.win.open(buf, {
    name = "tree",
    -- 연 탭에 속한다 (탭마다 따로 여닫는다): 다른 탭에 있는 동안 porchr-ui가 치워 둔다
    tab_local = true,
    border = "single",
    title = { { title_text(inner_width()) } },
    cursor = "engine",
    cursorline = false,
    winhl = { CursorLine = "TreeCursorLine" },
    tab = 4,
    on_click = function(ev)
      -- 왼쪽 단추로 누른 줄로 커서 (그 창으로 포커스는 엔진이 먼저 옮긴다), 두 번 누르면 열기 (Enter와 같다). 끌기·떼기·다른 단추는 아무것도 하지 않는다
      if ev.button ~= "left" or ev.kind ~= "press" then return end
      if rows[ev.row + 1] then
        local old = model.cursor_index(t, rows)
        model.move_to(t, rows, ev.row + 1)
        cursor_moved(old)
        if ev.clicks == 2 then P.action("tree.open") end
      end
    end,
  })
  render()
end

local function close()
  if win then
    P.win.close(win)
    win = nil
  end
end

-- 트리에서 대화 쪽(들어오기 전 창)으로 나간다
local function leave()
  local to = back
  if to == nil or to == "tree" then to = "transcript" end
  -- 그 창이 닫혔으면 대화 창 (내장 창이 지금 없으면 엔진이 대화 창으로)
  if not pcall(P.win.focus, to) then P.win.focus("transcript") end
end

-- ── 동작 ──
local function notify(key, level, ...)
  P.notify(select("#", ...) > 0 and string.format(TEXT[key], ...) or TEXT[key], level or "info")
end

local function result(out)
  if out.notify then notify(out.notify, out.level) end
end

local function moving(f)
  return function(ctx)
    if not in_tree() then return end
    local old = model.cursor_index(t, rows)
    local before_rows = rows
    f(ctx.count)
    rows = model.rows(t, list)
    if #rows == #before_rows and not t.select then
      cursor_moved(old)
    else
      render()
    end
  end
end

local function changing(f)
  return function(ctx)
    if not in_tree() then return end
    f(ctx.count)
    refresh()
  end
end

local actions = {}

actions["tree.toggle"] = { function()
  sync()
  if not win then
    open()
    P.win.focus("tree")
  elseif in_tree() then
    leave()
    close()
  elseif floating() then
    P.win.focus("tree")
  else
    close()
  end
end, L("세션 트리", "Session tree"), false }
-- 닫기만 (엔진의 window.only: 지금 window만 남길 때 트리도). 트리에 있었으면 들어오기 전 창으로
actions["tree.close"] = { function()
  if not win then return end
  if in_tree() then leave() end
  close()
end, L("세션 트리 닫기", "Close session tree"), false }
-- 열기만, 포커스는 그대로 (porchr-ui가 되살린 탭에 처음 들어올 때 부른다: 남길 때 그 탭의 트리가 열려 있었다, porchr#79). 이미 열렸거나 좁은 화면
-- (떠 있는 트리는 트리에 있을 때만 보인다)이면 아무것도 하지 않는다
actions["tree.show"] = { function()
  sync()
  if win or floating() then return end
  open()
end, L("세션 트리 열기 (포커스는 그대로)", "Open the session tree (focus stays)"), false }
actions["tree.down"] = { moving(function(n) model.step(t, list, n or 1) end), L("아래", "Down"), true }
actions["tree.up"] = { moving(function(n) model.step(t, list, -(n or 1)) end), L("위", "Up"), true }
actions["tree.first"] = { moving(function(n)
  if n then model.go(t, list, n) else model.first(t, list) end
end), L("맨 위", "Top"), true }
actions["tree.last"] = { moving(function(n)
  if n then model.go(t, list, n) else model.last(t, list) end
end), L("맨 아래", "Bottom"), true }
actions["tree.prev_folder"] = { moving(function(n)
  for _ = 1, n or 1 do model.folder_step(t, list, false) end
end), L("앞 폴더", "Previous folder"), true }
actions["tree.next_folder"] = { moving(function(n)
  for _ = 1, n or 1 do model.folder_step(t, list, true) end
end), L("다음 폴더", "Next folder"), true }
-- 그 세션을 코어가 지우는 중인가 (porchr.sessions()의 deleting)
local function deleting(id)
  for _, i in ipairs(P.sessions() or {}) do
    if i.session_id == id then return i.deleting == true end
  end
  return false
end
actions["tree.open"] = { function()
  if not in_tree() then return end
  local out = model.open_row(t, list)
  if out.open and deleting(out.open) then
    -- 지우는 중인 세션: 엔진이 바꾸지 않고 알리기만 한다. 트리에 머문다
    P.action("session.switch", { id = out.open })
    return
  end
  if out.open then
    -- 대화 쪽으로 먼저 옮겨 둔다 (neo-tree처럼 연 세션으로 간다. 트리는 열린 채, 떠 있는 창이면 닫힌다)
    leave()
    if out.open ~= t.current then P.action("session.switch", { id = out.open }) end
    return
  end
  refresh()
end, L("열기 · 폴더 접기/펴기", "Open · toggle folder"), false }
-- t: 커서 줄 세션을 새 탭에 (neo-tree t 자리: 지금 탭은 그대로, 새 탭의 트리는 닫혀 있다)
actions["tree.open_tab"] = { function()
  if not in_tree() then return end
  local r = model.cursor_row(t, list)
  if not r then return notify("no_sessions") end
  if r.kind ~= "session" then return notify("tab_folder") end
  P.action("tab.new", { session = r.s.session_id })
end, L("새 탭에 열기 (커서 세션)", "Open in a new tab (cursor session)"), false }
actions["tree.new"] = { function()
  if not in_tree() then return end
  local out = model.new_here(t, list)
  if out.new then P.action("session.new", { cwd = out.new }) else result(out) end
end, L("새 세션 (이 폴더)", "New session (this folder)"), false }
actions["tree.new_sub"] = { function()
  if not in_tree() then return end
  local out = model.new_sub_here(t, list)
  if out.new_sub then P.action("session.new_sub", { parent = out.new_sub }) else result(out) end
end, L("sub 세션 (이 main 아래)", "Sub session (under this main)"), false }
actions["tree.delete"] = { function()
  if not in_tree() then return end
  local out = model.delete(t, list)
  if not out.delete then return result(out) end
  -- 엔진의 확인 창 (sub가 딸린 main이면 같이 / main만). 지우기로 했으면 고르기를 끝낸다
  P.action("session.delete", { ids = out.delete }, function(ok)
    if ok and t.select then
      model.cancel(t)
      refresh()
    end
  end)
end, L("지우기", "Delete"), false }
actions["tree.select"] = { changing(function() model.start_select(t) end), L("여러 개 고르기", "Select multiple"), false }
actions["tree.cancel"] = { changing(function() model.cancel(t) end), L("고르기 그만", "Stop selecting"), false }
actions["tree.collapse"] = { changing(function() model.collapse(t, list) end), L("폴더 접기 (세션 줄이면 그 폴더로)", "Close folder (on a session: go to its folder)"), false }
actions["tree.expand"] = { changing(function() model.expand(t, list) end), L("폴더 펴기 (펼쳤으면 첫 세션으로)", "Open folder (if open: go to its first session)"), false }
actions["tree.fold"] = { changing(function() model.fold(t, list) end), L("폴더 접기/펴기", "Toggle folder"), false }
-- 반 화면: 보이는 곳과 커서를 같이 (엔진 커서, vim Ctrl+d·Ctrl+u). 옮긴 커서는 on_ui("cursor")로 받는다
actions["tree.half_down"] = { function()
  if in_tree() then P.action("win.cursor_half_down") end
end, L("반 화면 아래", "Half page down"), false }
actions["tree.half_up"] = { function()
  if in_tree() then P.action("win.cursor_half_up") end
end, L("반 화면 위", "Half page up"), false }
actions["tree.scope"] = { changing(function()
  if t.root == nil then
    notify("scope_unknown", "warn")
  else
    model.toggle_scope(t, list)
  end
end), L("모든 세션 ↔ 띄운 폴더 아래", "All sessions ↔ under the launch folder"), false }
actions["tree.scope_main"] = { changing(function() model.toggle_main_only(t, list) end), L("지금 main만 ↔ 되돌리기", "Current main only ↔ back"), false }
-- y: 커서 줄의 세션 id 전체(폴더 줄이면 폴더 경로)를 레지스터에 (클립보드 옵션이면 시스템 클립보드에도). 입력창에 p로 붙는다
actions["tree.yank"] = { function()
  if not in_tree() then return end
  local r = model.cursor_row(t, list)
  if not r then return notify("no_sessions") end
  local what, text = TEXT.folder_path, r.cwd
  if r.kind == "session" then what, text = TEXT.session_id, r.s.session_id end
  P.register.set(text)
  local st = P.state() or {}
  notify(st.clipboard and "yanked" or "yanked_register", "info", what, text)
end, L("세션 id 복사 (폴더 줄이면 경로)", "Copy session id (on a folder: its path)"), false }
actions["tree.toggle_width"] = { function()
  if not in_tree() then return end
  t.wide = not t.wide
  last_width = M.width(screen_w)
  P.layout.refresh()
  render()
end, L("가장 긴 줄만큼 넓게 ↔ 되돌리기", "Widen to the longest row ↔ back"), false }
actions["tree.rename"] = { function()
  if not in_tree() then return end
  local r = model.cursor_row(t, list)
  if r and r.kind == "session" then
    P.action("session.rename", { id = r.s.session_id })
  elseif r then
    notify("rename_folder")
  end
end, L("세션 이름 바꾸기", "Rename session"), false }
actions["tree.fork"] = { function()
  if not in_tree() then return end
  local r = model.cursor_row(t, list)
  if r and r.kind == "session" then
    P.action("session.fork", { id = r.s.session_id })
  elseif r then
    notify("fork_folder")
  end
end, L("세션 fork", "Fork session"), false }
-- 커서 세션의 에이전트 프로세스 닫기 (기록은 남고 다음 글이 다시 띄운다): 턴 중·백그라운드 작업이 남았으면 엔진의 확인 창
actions["tree.close_agent"] = { function()
  if not in_tree() then return end
  local r = model.cursor_row(t, list)
  if r and r.kind == "session" then
    P.action("session.close_agent", { id = r.s.session_id })
  elseif r then
    notify("close_folder")
  end
end, L("에이전트 프로세스 닫기 (턴 중·백그라운드 작업이 남았으면 묻는다)", "Close the agent process (asks during a turn or with background tasks)"), false }
local function move(down)
  return function()
    if not in_tree() then return end
    local m = model.move_target(t, list, down)
    if m and m.session then
      P.action("session.order.move", { id = m.session, with = m.with })
    elseif m then
      P.action("folder.order.move", { cwd = m.folder, with = m.with })
    end
  end
end
actions["tree.move_down"] = { move(true), L("아래로 옮기기 (같은 폴더·main 안에서)", "Move down (within its folder or main)"), false }
actions["tree.move_up"] = { move(false), L("위로 옮기기 (같은 폴더·main 안에서)", "Move up (within its folder or main)"), false }

-- 등록 차례는 이름순이 아니라 위 차례 그대로 (키맵 목록에 그 차례로 보인다)
local ORDER = { "tree.toggle", "tree.close", "tree.show", "tree.down", "tree.up", "tree.first", "tree.last", "tree.open", "tree.open_tab", "tree.new", "tree.new_sub", "tree.delete",
  "tree.select", "tree.cancel", "tree.prev_folder", "tree.next_folder", "tree.collapse", "tree.expand", "tree.fold", "tree.half_down",
  "tree.half_up", "tree.scope", "tree.scope_main", "tree.yank", "tree.toggle_width", "tree.rename", "tree.fork", "tree.close_agent", "tree.move_down", "tree.move_up" }
for _, name in ipairs(ORDER) do
  local a = actions[name]
  P.action.register(name, a[1], { desc = a[2], count = a[3] })
end

-- ── 이벤트 ──
-- 새 상태 (켤 때·처음 가는 탭): 띄운 폴더, 지금 세션, 옵션의 보기 범위
local function fresh_model()
  local m = model.new()
  local s = P.state() or {}
  m.root = s.launch_cwd
  m.current = s.session_id
  if P.opt.tree_scope == "all" then m.all = true end
  return m
end

start = function()
  if started then return end
  started = true
  t = fresh_model()
  local scope = P.opt.tree_scope
  if scope ~= "all" and scope ~= "under" and scope ~= nil then
    notify("scope_bad", "warn", tostring(scope))
  end
  list = P.sessions() or {}
  rows = model.rows(t, list)
  if P.opt.tree_open == true and not win then open() end
end

-- 지금 탭 (porchr.tabs()에서 current)의 id
local function current_tab_id()
  for _, x in ipairs(P.tabs() or {}) do
    if x.current then return x.id end
  end
end

-- 탭이 바뀌었으면 그 탭의 상태로 (다른 탭의 창은 엔진이 치워 두었다). 처음 가는 탭은 새 상태: 닫힌 트리, tree_open이면 연다. 닫힌 탭의
-- 상태는 버린다
local function follow_tab()
  local id = current_tab_id()
  if id == nil or id == tab_id then return end
  local first = tab_id == nil
  if not first then
    saved[tab_id] = { t = t, rows = rows, win = win, focused = focused, back = back, view_w = view_w, last_width = last_width }
  end
  tab_id = id
  local alive = {}
  for _, x in ipairs(P.tabs() or {}) do alive[x.id] = true end
  for k in pairs(saved) do
    if not alive[k] then saved[k] = nil end
  end
  -- 켤 때: 지금 상태가 그 탭의 것
  if first then return end
  local s = saved[id]
  saved[id] = nil
  if s then
    t, rows, win, focused, back, view_w, last_width = s.t, s.rows, s.win, s.focused, s.back, s.view_w, s.last_width
    t.current = (P.state() or {}).session_id
    -- 버퍼는 탭들이 같이 쓴다: 이 탭의 줄로 다시 그린다
    if win then refresh() end
  else
    t = fresh_model()
    list = P.sessions() or {}
    rows = model.rows(t, list)
    win, focused, back, view_w, last_width = nil, false, nil, 0, nil
    if P.opt.tree_open == true then open() end
  end
end

sync = function()
  start()
  follow_tab()
  local l = P.sessions() or {}
  if l ~= list then
    list = l
    if win then rebuild() end
  end
  local s = P.state() or {}
  if s.session_id ~= nil and s.session_id ~= t.current then
    t.current = s.session_id
    model.cancel(t)
  end
  -- 포커스 이벤트를 놓쳤으면 (지난 이벤트를 다시 받는 동안) 커서 줄 바탕도 맞춘다
  local f = s.focus == "tree"
  if f ~= focused then
    focused = f
    if win then
      P.win.set_config(win, { cursorline = focused })
      render()
    end
  end
end

P.on_ui("resize", function(ev)
  screen_w = ev.width
  start()
end)

P.on_ui("tabs", function()
  start()
  follow_tab()
end)

P.on_ui("session", function(ev)
  start()
  follow_tab()
  t.current = ev.to
  -- 세션을 바꾸면 고르기는 그만 (커서는 그대로: 지운 뒤에는 지운 자리 가까이에 있어야 이어서 지우기 편하다)
  model.cancel(t)
  render()
end)

P.on_ui("sessions", function()
  start()
  list = P.sessions() or {}
  -- 닫혀 있으면 줄은 열 때 만든다
  if not win then return end
  rebuild()
  render()
end)

P.on_ui("win", function(ev)
  if ev.name ~= "tree" then return end
  -- 배치에 자리가 없다 (layout 플러그인을 껐거나 사용자 배치에 "tree" 칸이 없다): 보이지 않는 창으로 두지 않고 알리고 닫는다
  if ev.width == 0 and ev.height == 0 and win then
    local ok, v = pcall(P.win.get_view, win)
    if ok and v and v.placed == false then
      notify("no_place", "warn")
      close()
      return
    end
  end
  if ev.width ~= view_w then
    view_w = ev.width
    render()
  end
end)

-- 닫힌 Lua 창(목록 창·글 받는 창)인가: 거기서 돌아왔으면 돌아갈 곳으로 적지 않는다 (트리에서 연 ? 도움말을 닫은 뒤 q가 닫힌 창으로 가지 않게)
local function closed_win(name)
  return name ~= "input" and name ~= "transcript" and name ~= "permission" and P.win.get(name) == nil
end

P.on_ui("focus", function(ev)
  start()
  follow_tab()
  -- 탭을 바꾸며 옮겼다: from은 앞 탭의 창이다 (이 탭의 들어오기 전 창이 아니고, "tree"여도 앞 탭의 트리). 이 탭의 포커스 모양만 맞춘다
  if ev.tab_changed then
    if ev.to_modal then return end
    focused = ev.to == "tree"
    if win then
      P.win.set_config(win, { cursorline = focused })
      render()
    end
    return
  end
  if ev.to == "tree" then
    if ev.from ~= nil and ev.from ~= "tree" and not closed_win(ev.from) then back = ev.from end
    focused = true
  elseif ev.to_modal then
    -- 떠 있는 modal 창(목록 창·? 도움말)으로 간 것은 트리를 나간 것이 아니다: 떠 있는 트리도 닫지 않고, 트리에서 열었으면 포커스 모양 그대로
    -- (porchr-ui도 그 창을 연 창을 포커스 모양으로 그린다)
    return
  elseif ev.from == "tree" or (focused and ev.from_modal) then
    -- 트리를 나갔다 (트리에서 연 목록 창을 닫고 다른 창으로 갔어도)
    focused = false
    -- 떠 있는 트리는 나가면 닫는다 (neo-tree float와 같다)
    if win and floating() then close() end
  end
  if win then
    -- 커서 줄 바탕·❯ 색·굵은 이름은 트리에 있을 때만
    P.win.set_config(win, { cursorline = focused })
    render()
  end
end)

P.on_ui("cursor", function(ev)
  if ev.win ~= "tree" or not rows[ev.row + 1] then return end
  local old = model.cursor_index(t, rows)
  if old == ev.row + 1 then return end
  model.move_to(t, rows, ev.row + 1)
  cursor_moved(old)
end)

-- ── 키 (조작 모양마다) ──
local style = P.style()
if style == "nvim" then
  local n = "normal"
  local map = P.keymap.set
  map(n, "<leader>e", "tree.toggle", L("세션 트리", "Session tree"))
  -- 트리 창에서만 먹는 키 (win = "tree"): 트리에 있으면 같은 키로 시작하는 보통 키보다 먼저 찾는다 (j는 블록 이동 대신 줄 이동).
  -- Ctrl+h/j/k/l은 그대로 창 이동. 숫자 접두가 된다 (3j, 2}, 5G = 다섯째 줄). ?는 이 창의 키 도움말 (기본 vim 이동은 hidden)
  -- 여러 개 고르기: V로 범위를 시작하고 j k gg G로 늘린다. Enter는 범위(없으면 커서 줄)를 고르거나 풀고, d는 고른 것을 지운다.
  -- 접기 (neo-tree와 같다): h 접기(블록 안이면 그 폴더·main 줄로 올라가 접기), l 펴기(펼친 블록이면 첫 줄로), za 접기/펴기.
  -- 보기 범위: 기본은 porchr ui를 띄운 폴더와 그 아래 세션만 (지금 세션은 늘 보인다). H로 모든 세션 ↔ 아래, M으로 지금 main과 그 sub만
  local function tmap(keys, target, desc, hidden)
    map(n, keys, target, { desc = desc, win = "tree", hidden = hidden })
  end
  tmap("j", "tree.down", L("아래", "Down"), true)
  tmap("k", "tree.up", L("위", "Up"), true)
  tmap("<Down>", "tree.down", L("아래", "Down"), true)
  tmap("<Up>", "tree.up", L("위", "Up"), true)
  tmap("gg", "tree.first", L("맨 위", "Top"), true)
  tmap("G", "tree.last", L("맨 아래", "Bottom"), true)
  tmap("{", "tree.prev_folder", L("앞 폴더", "Previous folder"), true)
  tmap("}", "tree.next_folder", L("다음 폴더", "Next folder"), true)
  tmap("<C-d>", "tree.half_down", L("반 화면 아래", "Half page down"))
  tmap("<C-u>", "tree.half_up", L("반 화면 위", "Half page up"))
  tmap("<CR>", "tree.open", L("열기 · 폴더 접기/펴기 · 고르기 중이면 고르기/풀기", "Open · toggle folder · while selecting: select/unselect"))
  tmap("t", "tree.open_tab", L("새 탭에 열기 (커서 세션)", "Open in a new tab (cursor session)"))
  tmap("h", "tree.collapse", L("접기 (블록 안이면 그 폴더·main으로 올라가 접기)", "Close (inside a block: go up to its folder or main and close it)"))
  tmap("l", "tree.expand", L("펴기 (펼친 폴더·main이면 첫 줄로)", "Open (if open: go to its first row)"))
  tmap("<Left>", "tree.collapse", L("폴더 접기", "Close folder"), true)
  tmap("<Right>", "tree.expand", L("폴더 펴기", "Open folder"), true)
  tmap("za", "tree.fold", L("접기/펴기 (폴더·main)", "Toggle (folder or main)"))
  tmap("H", "tree.scope", L("모든 세션 ↔ 띄운 폴더 아래", "All sessions ↔ under the launch folder"))
  tmap("M", "tree.scope_main", L("지금 main만 ↔ 되돌리기", "Current main only ↔ back"))
  tmap("a", "tree.new", L("새 세션 (이 폴더)", "New session (this folder)"))
  tmap("s", "tree.new_sub", L("sub 세션 (이 main 아래)", "Sub session (under this main)"))
  tmap("A", "session.new_folder", L("새 세션 (폴더 고르기)", "New session (pick folder)"))
  -- y: 커서 세션의 id 전체를 복사 (폴더 줄이면 폴더 경로, neo-tree y 자리)
  tmap("y", "tree.yank", L("세션 id 복사 (폴더 줄이면 경로)", "Copy session id (on a folder: its path)"))
  -- r: 이름 바꾸기 (neo-tree r 자리, 한 줄 창. 비우고 Enter면 자동 이름으로), e: 가장 긴 줄만큼 넓게 ↔ 되돌리기 (neo-tree e 자리)
  tmap("r", "tree.rename", L("이름 바꾸기", "Rename"))
  tmap("e", "tree.toggle_width", L("넓게 ↔ 되돌리기", "Widen ↔ back"))
  -- c: 커서 줄 세션을 fork (neo-tree c copy 자리). 폴더 줄이면 알리기만
  tmap("c", "tree.fork", L("fork (커서 세션)", "Fork (cursor session)"))
  tmap("x", "tree.close_agent", L("에이전트 프로세스 닫기 (커서 세션, 턴 중·백그라운드 작업이 남았으면 묻는다)", "Close the agent process (cursor session, asks during a turn or with background tasks)"))
  -- <A-j> <A-k>: 같은 폴더의 main끼리·같은 main의 sub끼리·폴더끼리 자리를 맞바꾼다 (차례는 코어가 가져서 모든 UI가 같다)
  tmap("<A-j>", "tree.move_down", L("아래로 옮기기", "Move down"))
  tmap("<A-k>", "tree.move_up", L("위로 옮기기", "Move up"))
  tmap("d", "tree.delete", L("지우기 (확인 창: y·Enter 예, n·Esc 아니오, sub가 딸린 main이면 m main만)", "Delete (confirm: y·Enter yes, n·Esc no, m main only when it has subs)"))
  tmap("V", "tree.select", L("여러 개 고르기 (j k gg G로 범위, Enter 고르기/풀기)", "Select multiple (range with j k gg G, Enter select/unselect)"))
  tmap("<Esc>", "tree.cancel", L("고르기 그만", "Stop selecting"))
  tmap("q", "tree.toggle", L("트리 닫기", "Close tree"))
  tmap("?", "keymap.window", L("이 도움말", "This help"))
elseif style == "normal" then
  -- normal 조작 (porchr-code keymap, 모드 하나 "chat"): 트리는 Ctrl+T (엔진 내장 키맵과 같은 자리). 트리 창 안은 글을 받지 않아 글자 키가
  -- 동작이다 (한글 상태 자모도 같은 자리 영문 키로). ↑↓와 j k·Ctrl+N도, Esc는 고르기 중이면 그만, 아니면 입력창으로
  local c = "chat"
  local map = P.keymap.set
  map(c, "<C-t>", "tree.toggle", L("세션 트리", "Session tree"))
  local function tmap(keys, target, desc, hidden)
    map(c, keys, target, { desc = desc, win = "tree", hidden = hidden })
  end
  tmap("<Up>", "tree.up", L("위", "Up"), true)
  tmap("<Down>", "tree.down", L("아래", "Down"), true)
  tmap("k", "tree.up", L("위", "Up"), true)
  tmap("j", "tree.down", L("아래", "Down"), true)
  tmap("<C-n>", "tree.down", L("아래", "Down"), true)
  tmap("<Home>", "tree.first", L("맨 위", "Top"), true)
  tmap("<End>", "tree.last", L("맨 아래", "Bottom"), true)
  tmap("g", "tree.first", L("맨 위", "Top"), true)
  tmap("G", "tree.last", L("맨 아래", "Bottom"), true)
  tmap("<PageDown>", "tree.half_down", L("반 화면 아래", "Half page down"), true)
  tmap("<PageUp>", "tree.half_up", L("반 화면 위", "Half page up"), true)
  tmap("<CR>", "tree.open", L("열기 · 폴더 접기/펴기 · 고르기 중이면 고르기/풀기", "Open · toggle folder · while selecting: select/unselect"))
  tmap("<Left>", "tree.collapse", L("접기 (블록 안이면 그 폴더·main으로 올라가 접기)", "Close (inside a block: go up to its folder or main and close it)"))
  tmap("<Right>", "tree.expand", L("펴기 (펼친 폴더·main이면 첫 줄로)", "Open (if open: go to its first row)"))
  tmap("t", "tree.open_tab", L("새 탭에 열기 (커서 세션)", "Open in a new tab (cursor session)"))
  tmap("<Space>", "tree.fold", L("접기/펴기 (폴더·main)", "Toggle (folder or main)"))
  tmap("H", "tree.scope", L("모든 세션 ↔ 띄운 폴더 아래", "All sessions ↔ under the launch folder"))
  tmap("M", "tree.scope_main", L("지금 main만 ↔ 되돌리기", "Current main only ↔ back"))
  tmap("a", "tree.new", L("새 세션 (이 폴더)", "New session (this folder)"))
  tmap("s", "tree.new_sub", L("sub 세션 (이 main 아래)", "Sub session (under this main)"))
  tmap("A", "session.new_folder", L("새 세션 (폴더 고르기)", "New session (pick folder)"))
  tmap("y", "tree.yank", L("세션 id 복사 (폴더 줄이면 경로)", "Copy session id (on a folder: its path)"))
  tmap("r", "tree.rename", L("이름 바꾸기", "Rename"))
  tmap("e", "tree.toggle_width", L("넓게 ↔ 되돌리기", "Widen ↔ back"))
  tmap("c", "tree.fork", L("fork (커서 세션)", "Fork (cursor session)"))
  tmap("x", "tree.close_agent", L("에이전트 프로세스 닫기 (커서 세션, 턴 중·백그라운드 작업이 남았으면 묻는다)", "Close the agent process (cursor session, asks during a turn or with background tasks)"))
  tmap("<A-Up>", "tree.move_up", L("위로 옮기기", "Move up"))
  tmap("<A-Down>", "tree.move_down", L("아래로 옮기기", "Move down"))
  tmap("d", "tree.delete", L("지우기 (확인 창: y·Enter 예, n·Esc 아니오, sub가 딸린 main이면 m main만)", "Delete (confirm: y·Enter yes, n·Esc no, m main only when it has subs)"))
  tmap("<Del>", "tree.delete", L("지우기", "Delete"), true)
  tmap("v", "tree.select", L("여러 개 고르기 (↑↓로 범위, Enter 고르기/풀기)", "Select multiple (range with ↑↓, Enter select/unselect)"))
  tmap("<Esc>", function()
    if t.select then
      P.action("tree.cancel")
    else
      P.action("focus.input")
    end
  end, L("고르기 그만 · 입력창으로", "Stop selecting · back to input"))
  tmap("q", "tree.toggle", L("트리 닫기", "Close tree"))
  tmap("?", "keymap.window", L("이 도움말", "This help"))
end

return M
