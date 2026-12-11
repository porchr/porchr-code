-- porchr-code board: 맥락 보드 창 (플러그인 API 3). 창 이름 "board", 오른쪽 위아래 끝까지 (자리는 layout 플러그인이, 좁으면 떠 있는 창).
-- Claude가 porchr MCP 도구로 결정·정할 것·할 일·메모를 적고, 사용자가 여기서 보고 고친다. 원본은 세션 폴더의 board.md (코어가 갖는다).
-- 줄과 동작의 규칙은 model.lua, 여기는 창·그리기·더하기/고치기 창·동작 등록·키·이벤트. 보드 데이터는 엔진 동작(board.item.*·
-- board.section.*·board.copy)으로 코어에 간다. 동작 이름은 board.* (조작 플러그인이 다른 키에 묶을 수 있다, 내장 키맵의 Ctrl+P·보드 안
-- 화살표도 이 동작을 부른다). 키는 조작 모양마다: 지금은 "nvim"(porchr-nvim)
--
-- 옵션 (porchr.opt, 사용자 init.lua에서): board_width (기본 36, 24~80), board_open (기본 false: 띄울 때 열어 두기, 보드로 가지는 않는다)
local P = porchr
local model = require("porchr_code.board.model")

local M = {}

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  title = L(" 맥락 보드 ", " Context board "),
  title_count = L(" 맥락 보드 %d ", " Context board %d "),
  loading = L("보드를 읽는 중…", "Loading the board…"),
  add_key = L(" · %s 더하기", " · %s add"),
  empty = L("비어 있다. Claude가 결정·정할 것·할 일을 적는다%s", "Empty. Claude writes decisions, open questions and to dos here%s"),
  edit_add = L(" 보드 + %s ", " Board + %s "),
  edit_edit = L(" 보드 %s 고치기 · %s ", " Edit board %s · %s "),
  edit_section_add = L(" 칸 더하기 (이 세션) ", " Add section (this session) "),
  edit_section_edit = L(" 칸 %s 고치기 ", " Edit section %s "),
  edit_hint = L(" Enter 저장 · Tab 칸 · Alt+Enter 자세히 · Esc 그만 ", " Enter save · Tab section · Alt+Enter detail · Esc cancel "),
  edit_hint_section = L(" Enter 저장 · Alt+Enter 설명 · Esc 그만 ", " Enter save · Alt+Enter description · Esc cancel "),
  empty_add = L("글이 비었다 (그만두려면 Esc)", "The text is empty (Esc to cancel)"),
  empty_edit = L("글이 비었다 (지우려면 Esc 뒤에 d)", "The text is empty (to delete the item, Esc then d)"),
  empty_section = L("칸 이름이 비었다 (그만두려면 Esc)", "The section name is empty (Esc to cancel)"),
  not_loaded = L("보드를 아직 읽지 못했다", "The board isn't loaded yet"),
  no_source = L("이 항목은 원래 메시지가 없다 (손으로 더한 항목)", "This item has no original message (added by hand)"),
  preview_on_item = L("칸 제목이다 (항목에서 미리 본다)", "This is a section title (preview works on items)"),
  source_in_other_session = L("원래 메시지는 세션 %s에 있다%s", "The original message is in session %s%s"),
  hint_go = L("가기", "go"),
  builtin_no_rename = L("기본 칸은 이름을 바꾸지 않는다", "Built-in sections can't be renamed"),
  config_section_edit = L("%s: 설정 파일의 칸이다 (설정 파일 [board] sections에서 고친다)", "%s: a config file section (edit it in [board] sections of the config file)"),
  done_not_here = L("끝 표시는 할 일·정할 것·사용자 칸에만 한다", "Only To do, Open questions and user section items can be marked done"),
  done_on_item = L("칸 제목이다 (항목에서)", "This is a section title (use it on an item)"),
  info_source_turn = L("원래 메시지 seq %d (턴 %d)", "original message seq %d (turn %d)"),
  info_source = L("원래 메시지 seq %d", "original message seq %d"),
  info_source_session = L("원래 메시지 세션 %s의 seq %d", "original message seq %d in session %s"),
  info_by_hand = L(" · 손으로 더한 항목", " · added by hand"),
  from_builtin = L("기본 칸", "built-in section"),
  from_config = L("설정 파일의 칸 (모든 세션)", "config file section (all sessions)"),
  from_session = L("이 세션의 칸", "section of this session"),
  no_prev_session = L("가져올 앞 세션이 없다: /clear로 연 세션도, fork한 세션도, 흐름의 다음 단계도 아니다",
    "No session before this one: this session was not opened with /clear, is not a fork and is not a later step of a flow"),
  add_block_where = L("대화 창에서 쓴다 (지금 블록이나 고른 글을 보드에)", "Use it in the conversation (adds the current block or the selected text to the board)"),
  added = L("보드 + %s: %s", "Board + %s: %s"),
  -- 앞 세션 보드에서 가져오기 창 (porchr.ui.select, 화면 묶음 pickers)
  copy_title = L(" %s(%s)에서 가져오기 ", " Copy from %s (%s) "),
  copy_hint = L("Tab 고르기 · Enter 가져오기 (고른 것이 없으면 커서 줄) · Esc 닫기", "Tab pick · Enter copy (the cursor line if none picked) · Esc close"),
  copy_empty = L("맞는 항목이 없다", "No matching items"),
  prev_board_empty = L("세션 %s(%s)의 보드가 비어 있다", "The board of session %s (%s) is empty"),
  copy_read_failed = L("/clear 앞 세션의 보드를 읽지 못했다: %s", "Could not read the board of the session before /clear: %s"),
  why_fork = L("fork 앞", "before the fork"),
  why_clear = L("/clear 앞", "before /clear"),
  why_step = L("앞 단계 %d \"%s\"", "previous step %d \"%s\""),
  no_select = L("고르기 창(porchr.ui.select)이 없다: 화면 묶음 pickers가 놓는다", "No picker (porchr.ui.select): the pickers screen plugin sets it"),
}

-- 기본 칸의 이름 (그 칸이 보드에 없어도: 보드를 읽기 전의 Space ma 더하기 창 제목)
local BUILTIN_TITLE = { decision = L("결정", "Decisions"), question = L("정할 것", "Open questions"), todo = L("할 일", "To do"), note = L("메모", "Notes") }
local BUILTIN_KINDS = { "decision", "question", "todo", "note" }

-- 옵션 기본값 (엔진이 아니라 이 플러그인의 옵션이다. 사용자 init.lua가 나중에 바꾸면 그것을 쓴다: 쓸 때 읽는다)
if P.opt.board_width == nil then P.opt.board_width = 36 end
if P.opt.board_open == nil then P.opt.board_open = false end

-- 이름표 기본값 (테마 파일·사용자가 정한 것을 덮지 않는다). 대화 창의 보드 도구 한 줄 BoardTool은 엔진이 쓴다
P.hl.set("BoardSection", { link = "Info", bold = true, default = true })  -- 칸 제목 (결정 3, 할 일 2/5)
P.hl.set("BoardDecision", { link = "Ok", default = true })                -- 항목 머리표: 결정, 정할 것, 할 일, 메모
P.hl.set("BoardQuestion", { link = "Attention", default = true })
P.hl.set("BoardTodo", { link = "Warn", default = true })
P.hl.set("BoardNote", { link = "Dim", default = true })
P.hl.set("BoardCustom", { link = "Info", default = true })                -- 사용자 칸의 항목 머리표
P.hl.set("BoardDone", { link = "Dim", default = true })                   -- 끝난 항목 (머리표와 글)
P.hl.set("BoardDetail", { link = "Dim", default = true })                 -- 항목의 자세히, 더하기 창의 자세히 줄
P.hl.set("BoardTurn", { link = "Dim", default = true })                   -- 오른쪽 턴 번호 (#4)
P.hl.set("BoardCursor", { link = "Attention", bold = true, default = true }) -- 커서 ❯
-- 커서 줄을 굵게 (보드에 있을 때): 조각에는 이름표 하나만 붙어서 굵은 이름표를 따로 둔다
P.hl.set("BoardSectionBold", { link = "BoardSection", bold = true, default = true })
P.hl.set("BoardDimBold", { link = "Dim", bold = true, default = true })
P.hl.set("BoardDoneBold", { link = "BoardDone", bold = true, default = true })
P.hl.set("BoardEditBorder", { link = "FloatBorder", bold = true, default = true }) -- 더하기·고치기 창 테두리

-- 글 폭 (한글 두 칸)
local W = P.str.width
local function sat(n) return n > 0 and n or 0 end
local function clamp(v, lo, hi, def)
  v = tonumber(v) or def
  return math.max(lo, math.min(hi, math.floor(v)))
end
local function icon(name, def) return P.icons.get(name, def) end

-- ── 상태 ──
local t = model.new()
local items = {}     -- porchr.board()
local sections = {}  -- porchr.board_sections()
local loaded = false -- 보드를 읽었나 (state().board_count)
local rows = {}
local lines_map = {} -- 지난 그림의 화면 줄마다 그 줄이 든 보드 줄 번호 (안내 줄은 nil: 반 화면이 쓴다)
local nlines = 0     -- 지난 그림의 화면 줄 수
local buf = P.buf.create()
local win = nil
local focused = false
local back = nil     -- 보드에 들어오기 전 창 (닫기로 돌아갈 곳)
local screen_w, screen_h = 0, 0
local view_w = 0     -- 창의 글 칸 폭 (on_ui "win")
local started = false
local ebuf = P.buf.create()
local edit = nil     -- 열린 더하기·고치기 창 (model.edit_*)
-- 탭마다 (porchr#46): 보드 창은 연 탭에 속한다 (엔진이 다른 탭의 붙은 창을 치워 두고 돌아오면 되살린다). 열림은 탭마다 따로, 내용은 그
-- 탭의 세션 보드. 지금 상태가 속한 탭 (porchr.tabs()의 id)과 다른 탭들의 창 상태
local tab_id = nil
local saved = {}

local function width()
  return clamp(P.opt.board_width, 24, 80, 36)
end

-- 보드 폭 (layout 플러그인이 묻는다): porchr.opt.board_width (24~80)
function M.width() return width() end

-- 보드가 떠 있는 창인가: 엔진이 마지막으로 푼 배치에서 (사용자가 배치를 바꿨어도 맞다). 아직 풀지 않았으면 layout 플러그인의 규칙
local function floating()
  if win then
    local ok, v = pcall(P.win.get_view, win)
    if ok and v and v.placed ~= nil then return v.floating == true end
  end
  local ok, layout = pcall(require, "porchr_code.layout")
  if ok and type(layout) == "table" and layout.board_floating then return layout.board_floating(screen_w) end
  return false
end

-- 보드가 보이나: 붙은 창, 또는 떠 있으면 보드에 있을 때
local function visible()
  return win ~= nil and (not floating() or focused)
end

local function kind_title(kind)
  return BUILTIN_TITLE[kind] or kind
end

local function kinds()
  if not loaded then return { table.unpack(BUILTIN_KINDS) } end
  local k = {}
  for _, s in ipairs(sections) do k[#k + 1] = s.kind end
  return k
end

local function session_name(id)
  for _, s in ipairs(P.sessions() or {}) do
    if s.session_id == id then return s.title or s.session_id:sub(1, 8) end
  end
  return id:sub(1, 8)
end

local function notify(msg, level) P.notify(msg, level or "info") end

-- 보드 데이터를 다시 읽는다 (보드가 바뀌었다: on_ui "board", 동작을 시작할 때)
local function reload()
  local st = P.state() or {}
  loaded = st.board_count ~= nil
  items = P.board() or {}
  sections = P.board_sections() or {}
  rows = model.rows(t, items, sections)
end

local function current_rows()
  rows = model.rows(t, items, sections)
  return rows
end

-- ── 그리기 ──
local function inner_width()
  if view_w > 0 then return view_w end
  return math.max(width() - 2, 1)
end

local row_lines

-- 지금 줄을 버퍼 줄로: (버퍼 줄, 화면 줄마다 보드 줄 번호)
local function build(w)
  local out, map = {}, {}
  local function push(line, ri)
    out[#out + 1] = line
    map[#out] = ri
  end
  if not loaded then
    local msg = (P.state() or {}).board_error or TEXT.loading
    for _, l in ipairs(P.str.wrap(msg, math.max(w - 2, 4))) do push({ { " " .. l, "Dim" } }, nil) end
    return out, map
  end
  local cur = model.cursor_index(t, rows)
  for ri, r in ipairs(rows) do
    for _, line in ipairs(row_lines(r, ri == cur, w)) do push(line, ri) end
  end
  if #items == 0 then
    local k = P.keymap.lookup("board.add")
    local add = k and string.format(TEXT.add_key, k) or ""
    push({ "" }, nil)
    for _, l in ipairs(P.str.wrap(string.format(TEXT.empty, add), math.max(w - 2, 4))) do push({ { " " .. l, "Dim" } }, nil) end
  end
  return out, map
end

-- 보드 줄 하나의 화면 줄들 (here: 커서 줄)
row_lines = function(r, here, w)
  local out = {}
  local function push(line) out[#out + 1] = line end
  do
    local strong = here and focused
    local mark = { here and "❯" or " ", focused and "BoardCursor" or "Dim" }
    if r.section then
      local arrow = r.collapsed and "▸ " or "▾ "
      -- 할 일은 끝난 수/모두, 정할 것은 정해진 것이 있을 때만
      local count
      if r.kind == "todo" or (r.kind == "question" and r.done > 0) then
        count = " " .. r.done .. "/" .. r.count
      else
        count = " " .. r.count
      end
      local hl = r.count > 0 and (strong and "BoardSectionBold" or "BoardSection") or (strong and "BoardDimBold" or "Dim")
      local room = math.max(w - (3 + W(count)), 4)
      push({ mark, { arrow, "Dim" }, { P.str.truncate(r.section.title, room, "…"), hl }, { count, "Dim" } })
    else
      local it = r.item
      local ic, ic_hl
      if it.done then
        ic, ic_hl = icon("BoardDone", "✓"), "BoardDone"
      elseif r.kind == "decision" then
        ic, ic_hl = icon("BoardDecision", "◆"), "BoardDecision"
      elseif r.kind == "question" then
        ic, ic_hl = icon("BoardQuestion", "?"), "BoardQuestion"
      elseif r.kind == "todo" then
        ic, ic_hl = icon("BoardTodo", "○"), "BoardTodo"
      elseif not model.BUILTIN[r.kind] then
        ic, ic_hl = icon("BoardCustom", "▪"), "BoardCustom"
      else
        ic, ic_hl = icon("BoardNote", "·"), "BoardNote"
      end
      local text_hl
      if it.done then
        text_hl = strong and "BoardDoneBold" or "BoardDone"
      elseif strong then
        text_hl = { bold = true }
      end
      -- 원래 메시지의 턴 (#4). 첫 질문 앞이거나 아직 받지 않은 이벤트면 없다
      local turn = nil
      if it.seq then
        local n = P.transcript.turn_of(it.seq)
        if n > 0 then turn = "#" .. n end
      end
      local turn_w = turn and (W(turn) + 1) or 0
      local room = math.max(w - (4 + turn_w), 4)
      for k, l in ipairs(P.str.wrap(it.text, room)) do
        local line
        if k == 1 then
          line = { mark, { " " }, { ic, ic_hl }, { " " }, { l, text_hl } }
          if turn then
            line[#line + 1] = { string.rep(" ", sat(w - (4 + W(l) + W(turn)))) }
            line[#line + 1] = { turn, "BoardTurn" }
          end
        else
          line = { { "    " }, { l, text_hl } }
        end
        push(line)
      end
      if it.detail and not it.done then
        local dl = {}
        for raw in (it.detail:gsub("\n$", "") .. "\n"):gmatch("(.-)\n") do
          for _, x in ipairs(P.str.wrap((raw:gsub("\r$", "")), math.max(w - 4, 4))) do dl[#dl + 1] = x end
        end
        if #dl > 3 then
          for k = #dl, 4, -1 do dl[k] = nil end
          dl[3] = P.str.truncate(dl[3] .. "…", sat(w - 4), "…")
        end
        for _, x in ipairs(dl) do push({ { "    " }, { x, "BoardDetail" } }) end
      end
    end
  end
  return out
end

local drawn = nil -- 지난 그림: { key = 커서 줄 열쇠, at = 커서 줄 번호, n = 보드 줄 수, w = 폭, focused }

-- 커서 줄(감긴 줄과 자세히까지)이 보이게 넘긴다
local function reveal_cursor()
  if not (loaded and #rows > 0) then return end
  local cur = model.cursor_index(t, rows)
  local first, last
  for k = 1, nlines do
    if lines_map[k] == cur then
      first = first or k
      last = k
    end
  end
  if first then P.win.reveal(win, first - 1, last - 1) end
end

-- 커서만 옮겼다 (보드·접기·폭·포커스가 그대로): 앞 커서 줄과 새 커서 줄의 화면 줄만 다시 (항목 수백 개에서 키마다 다 다시 만들지 않게)
local render

local function render_cursor(old_at)
  local cur = model.cursor_index(t, rows)
  local w = inner_width()
  local todo = {}
  for _, ri in ipairs(old_at == cur and { cur } or { old_at, cur }) do
    local r = rows[ri]
    local start, count = nil, 0
    for k = 1, nlines do
      if lines_map[k] == ri then
        start = start or k
        count = count + 1
      end
    end
    if r and start then
      local lines = row_lines(r, ri == cur, w)
      -- 화면 줄 수가 달라졌으면 (그 사이 원래 메시지의 턴 #n이 생겨 감김이 바뀌었다) 다 다시
      if #lines ~= count then return render() end
      todo[#todo + 1] = { start, lines }
    end
  end
  for _, x in ipairs(todo) do
    P.buf.set_lines(buf, x[2], { start = x[1] - 1, stop = x[1] - 1 + #x[2] })
  end
  drawn.key, drawn.at = t.cursor, cur
  reveal_cursor()
end

render = function()
  if not win then return end
  -- 접기·칸 바꾸기 뒤에도 맞게 줄을 다시 만든다
  rows = model.rows(t, items, sections)
  local lines, map = build(inner_width())
  lines_map = map
  nlines = #lines
  drawn = { key = t.cursor, at = model.cursor_index(t, rows), n = #rows, w = inner_width(), focused = focused, items = items, sections = sections }
  P.buf.set_lines(buf, lines)
  reveal_cursor()
  P.win.set_config(win, { title = { { loaded and string.format(TEXT.title_count, #items) or TEXT.title } } })
end

-- 커서를 옮긴 뒤: 그 밖이 그대로면 두 줄만, 아니면 다 다시
local function after_move()
  if not win then return end
  if drawn and loaded and drawn.items == items and drawn.sections == sections and drawn.focused == focused and drawn.w == inner_width() then
    local now = model.rows(t, items, sections)
    if #now == drawn.n then
      rows = now
      return render_cursor(drawn.at)
    end
  end
  render()
end

-- ── 창 ──
local function open()
  reload()
  win = P.win.open(buf, {
    name = "board",
    -- 연 탭에 속한다 (탭마다 따로 여닫는다)
    tab_local = true,
    border = "single",
    title = { { TEXT.title } },
    cursor = "plugin",
    cursorline = false,
    tab = 5,
    on_click = function(ev)
      -- 왼쪽 단추로 누른 줄의 항목·칸 제목으로 커서 (그 창으로 포커스는 엔진이 먼저 옮긴다). 끌기·떼기·다른 단추는 아무것도 하지 않는다
      if ev.button ~= "left" or ev.kind ~= "press" then return end
      local ri = lines_map[ev.row + 1]
      if ri and rows[ri] then
        model.move_to(t, rows, ri)
        render()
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

-- 보드에서 대화 쪽(들어오기 전 창)으로 나간다. 보드는 위아래 끝까지 닿아서 왼쪽은 늘 대화 쪽이다
local function leave()
  local to = back
  if to == nil or to == "board" or to == "tree" then to = "transcript" end
  if not pcall(P.win.focus, to) then P.win.focus("transcript") end
end

local function in_board()
  local s = P.state()
  return s ~= nil and s.focus == "board"
end

-- ── 더하기·고치기 창 (가운데 위쪽): 첫 줄이 글, 다음 줄부터 자세히(흐리게). Tab·Shift+Tab으로 칸을 바꾼다 ──
local function edit_width()
  return math.min(math.max(math.min(sat(screen_w - 4), 72), 24), screen_w)
end

local function edit_title(e)
  local g = e.target
  if g.op == "add" then return string.format(TEXT.edit_add, kind_title(e.kind)) end
  if g.op == "edit" then return string.format(TEXT.edit_edit, g.id, kind_title(e.kind)) end
  if g.op == "section_add" then return TEXT.edit_section_add end
  return string.format(TEXT.edit_section_edit, g.name)
end

local function edit_frame()
  local w = edit_width()
  local hint = model.is_section_edit(edit) and TEXT.edit_hint_section or TEXT.edit_hint
  return {
    float = { relative = "screen", anchor = "upper", width = w, height = "content", max_height = math.max(1, math.min(10, sat(screen_h - 6))), zindex = 60 },
    title = { { edit_title(edit) } },
    footer = { { P.str.truncate(hint, sat(w - 2), "…"), "FloatHint" } },
  }
end

local function edit_close()
  edit = nil
  if P.win.get("board_edit") then P.win.close("board_edit") end
  -- 보드에서 열었으면 그동안 보드 테두리를 포커스 색으로 두었다 (옛 내장 창은 포커스를 보드에 둔 채 떠 있었다)
  if win then P.win.set_config(win, { winhl = {} }) end
end

local function after_add(ok, v)
  if not ok or type(v) ~= "table" then return end
  reload()
  model.reveal(t, items, sections, v.id, v.kind)
  if not visible() then notify(string.format(TEXT.added, kind_title(v.kind), v.text)) end
  render()
end

local function after_section(ok, v)
  if not ok or type(v) ~= "table" then return end
  model.reveal_section(t, v.name)
  render()
end

local function edit_submit(text)
  if not edit then return end
  if edit.session ~= (P.state() or {}).session_id then return edit_close() end
  local out, why = model.submit(edit, text)
  if not out then return notify(TEXT[why], "warn") end
  edit_close()
  if out.op == "add" then
    P.action("board.item.add", { kind = out.kind, text = out.text, detail = out.detail, seq = out.seq }, after_add)
  elseif out.op == "update" then
    P.action("board.item.update", { id = out.id, kind = out.kind, text = out.text, detail = out.detail })
  elseif out.op == "section_add" then
    P.action("board.section.add", { name = out.name, desc = out.desc }, after_section)
  elseif out.op == "section_update" then
    P.action("board.section.update", { name = out.name, new_name = out.new_name, desc = out.desc }, after_section)
  end
end

local function edit_open(e)
  edit_close()
  edit = e
  -- 연 세션 (세션이 바뀌면 닫는다: 다른 세션의 같은 id 항목에 내지 않게)
  e.session = (P.state() or {}).session_id
  if win and in_board() then P.win.set_config(win, { winhl = { WinBorderNC = "WinBorder" } }) end
  local cfg = edit_frame()
  cfg.name = "board_edit"
  cfg.border = "single"
  cfg.padding = { 0, 1, 0, 1 }
  cfg.winhl = { FloatBorder = "BoardEditBorder" }
  cfg.cursor = "none"
  cfg.enter = true
  cfg.modal = true
  cfg.prompt = { text = e.text, multiline = true, body_hl = "BoardDetail", on_submit = edit_submit }
  P.win.open(ebuf, cfg)
end

local function edit_cycle(forward)
  return function()
    if not edit then return end
    model.cycle(edit, forward)
    P.win.set_config("board_edit", edit_frame())
  end
end

-- 창 안 키 (조작 모양과 상관없이, 옛 내장 창 그대로). 창 키맵은 글 받는 줄보다 먼저: Enter는 묶지 않는다 (글 받는 줄의 on_submit)
for _, k in ipairs({ "<Esc>", "<C-c>" }) do
  P.keymap.set("normal", k, edit_close, { win = "board_edit", hidden = true })
end
P.keymap.set("normal", "<Tab>", edit_cycle(true), { win = "board_edit", hidden = true })
P.keymap.set("normal", "<S-Tab>", edit_cycle(false), { win = "board_edit", hidden = true })

-- ── 동작 ──

-- 보드 안 동작은 보드에 있을 때만 먹는다 (다른 창에서 불러도 커서가 몰래 움직이지 않게). 보드를 못 읽었으면 알린다
local function ready()
  if not in_board() then return false end
  reload()
  if loaded then return true end
  local e = (P.state() or {}).board_error
  if e then notify(e, "error") else notify(TEXT.not_loaded) end
  return false
end

local function moving(f)
  return function(ctx)
    if not ready() then return end
    f(ctx.count)
    after_move()
  end
end

local actions = {}

actions["board.toggle"] = { function()
  if not win then
    open()
    P.win.focus("board")
  elseif in_board() then
    leave()
    close()
  elseif floating() then
    P.win.focus("board")
  else
    close()
  end
end, L("맥락 보드 열기/닫기 (열면 보드로)", "Toggle context board (focus it when opened)"), false }
-- 닫기만 (엔진의 window.only: 지금 window만 남길 때 보드도). 보드에 있었으면 들어오기 전 창으로
actions["board.close"] = { function()
  if not win then return end
  if in_board() then leave() end
  close()
end, L("맥락 보드 닫기", "Close context board"), false }
actions["board.down"] = { moving(function(n) model.step(t, current_rows(), n or 1) end), L("아래", "Down"), true }
actions["board.up"] = { moving(function(n) model.step(t, current_rows(), -(n or 1)) end), L("위", "Up"), true }
actions["board.first"] = { moving(function(n)
  if n then model.go(t, current_rows(), n) else model.first(t, current_rows()) end
end), L("맨 위", "Top"), true }
actions["board.last"] = { moving(function(n)
  if n then model.go(t, current_rows(), n) else model.last(t, current_rows()) end
end), L("맨 아래", "Bottom"), true }
actions["board.prev_section"] = { moving(function(n)
  for _ = 1, n or 1 do model.section_step(t, current_rows(), false) end
end), L("앞 칸", "Previous section"), true }
actions["board.next_section"] = { moving(function(n)
  for _ = 1, n or 1 do model.section_step(t, current_rows(), true) end
end), L("다음 칸", "Next section"), true }
actions["board.fold"] = { moving(function() model.fold(t, current_rows()) end), L("칸 접기/펴기", "Toggle section"), false }
local function half(down)
  return function()
    if not ready() or not win then return end
    local v = P.win.get_view(win)
    local top = model.half_page(t, current_rows(), lines_map, nlines, { height = v.height, top = v.top }, down)
    if top then P.win.reveal(win, top, top + math.max(v.height, 1) - 1) end
    render()
  end
end
actions["board.half_down"] = { half(true), L("반 화면 아래", "Half page down"), false }
actions["board.half_up"] = { half(false), L("반 화면 위", "Half page up"), false }
-- Enter: 항목이면 원래 메시지로 (대화 창의 그 블록, 뛰기 전 자리는 마크 '. 앞 세션에서 가져온 항목이면 그 세션의 그 메시지로), 칸 제목이면 접기/펴기
actions["board.open"] = { function()
  if not ready() then return end
  local out = model.open_row(t, current_rows())
  if out.jump then
    P.transcript.jump(out.jump, out.session)
  elseif out.no_source then
    notify(TEXT.no_source)
  else
    render()
  end
end, L("원래 메시지로 · 칸 접기/펴기", "Go to original message · toggle section"), false }
-- p: 대화 창만 그 블록으로 옮겨 미리 본다 (보드에 남는다)
actions["board.preview"] = { function()
  if not ready() then return end
  local r = model.cursor_row(t, current_rows())
  if not r or not r.item then return notify(TEXT.preview_on_item, "warn") end
  local it = r.item
  local me = (P.state() or {}).session_id
  if it.seq and it.seq_session and it.seq_session ~= me then
    local k = P.keymap.lookup("board.open")
    local hint = k and (" (" .. k .. " " .. TEXT.hint_go .. ")") or ""
    notify(string.format(TEXT.source_in_other_session, session_name(it.seq_session), hint))
  elseif it.seq then
    P.transcript.peek(it.seq)
  else
    notify(TEXT.no_source)
  end
end, L("미리 보기 (대화 창만 옮긴다)", "Preview (moves only the conversation)"), false }
actions["board.add"] = { function()
  if not ready() then return end
  edit_open(model.edit_add(model.cursor_kind(t, current_rows()), kinds(), "", nil))
end, L("더하기 (커서 칸에)", "Add (to the cursor section)"), false }
actions["board.section_add"] = { function()
  if not ready() then return end
  edit_open(model.edit_section_add())
end, L("칸 더하기 (이 세션)", "Add section (this session)"), false }
actions["board.edit"] = { function()
  if not ready() then return end
  local r = model.cursor_row(t, current_rows())
  if not r then return end
  if r.item then return edit_open(model.edit_item(r.item, kinds())) end
  local sec = r.section
  if sec.source == "builtin" then return notify(TEXT.builtin_no_rename, "warn") end
  if sec.source == "config" then return notify(string.format(TEXT.config_section_edit, sec.title), "warn") end
  edit_open(model.edit_section(sec))
end, L("고치기 (첫 줄 글, 다음 줄부터 자세히. 세션 칸 제목이면 이름·설명)", "Edit (first line: text, next lines: details. On a session section title: name·description)"), false }
actions["board.done"] = { function()
  if not ready() then return end
  local r = model.cursor_row(t, current_rows())
  if not r then return end
  if not r.item then return notify(TEXT.done_on_item, "warn") end
  -- 사용자 칸은 끝 표시를 늘 쓸 수 있다
  if not model.has_done(r.kind) then return notify(TEXT.done_not_here, "warn") end
  P.action("board.item.update", { id = r.item.id, done = not r.item.done })
end, L("끝 표시 (할 일·정할 것·사용자 칸)", "Mark done (To do·Open questions·user sections)"), false }
-- d: 지우기 (엔진의 확인 창). 세션 칸 제목이면 칸 (항목은 메모로), 기본 칸·설정 칸은 엔진이 알리기만
actions["board.delete"] = { function()
  if not ready() then return end
  local r = model.cursor_row(t, current_rows())
  if not r then return end
  if r.item then
    P.action("board.item.remove", { id = r.item.id })
  else
    P.action("board.section.remove", { name = r.kind })
  end
end, L("지우기 (확인 창. 세션 칸 제목이면 칸, 항목은 메모로)", "Delete (confirm. On a session section title: the section, its items move to Notes)"), false }
actions["board.info"] = { function()
  if not ready() then return end
  local r = model.cursor_row(t, current_rows())
  if not r then return end
  if r.item then
    local it = r.item
    local at = TEXT.info_by_hand
    if it.seq then
      local me = (P.state() or {}).session_id
      if it.seq_session and it.seq_session ~= me then
        at = " · " .. (ko and string.format(TEXT.info_source_session, session_name(it.seq_session), it.seq) or string.format(TEXT.info_source_session, it.seq, session_name(it.seq_session)))
      else
        local n = P.transcript.turn_of(it.seq)
        at = " · " .. (n > 0 and string.format(TEXT.info_source_turn, it.seq, n) or string.format(TEXT.info_source, it.seq))
      end
    end
    notify(it.id .. " · " .. kind_title(it.kind) .. at)
  else
    local sec = r.section
    local from = sec.source == "builtin" and TEXT.from_builtin or (sec.source == "config" and TEXT.from_config or TEXT.from_session)
    notify(sec.desc and (sec.title .. ": " .. from .. " · " .. sec.desc) or (sec.title .. ": " .. from))
  end
end, L("칸·항목 정보 (출처·설명·원래 메시지)", "Section·item info (source·description·original message)"), false }
-- 앞 세션의 보드에서 가져오기: /clear로 이 세션을 연 세션, fork한 앞 세션, 아니면 흐름의 앞 단계 세션. 그 보드를 읽어(porchr.fetch("board"))
-- 고르기 창(porchr.ui.select, 여럿 고르기)에 칸 차례대로: Tab 고르기, Enter 가져오기 (고른 것이 없으면 커서 줄)
local function flow_step_of(session)
  for _, f in ipairs(P.flows() or {}) do
    for _, st in ipairs(f.steps or {}) do
      if st.session_id == session then return st end
      for _, e in ipairs(st.earlier_session_ids or {}) do
        if e == session then return st end
      end
    end
  end
end

-- 가져오기 창 제목의 "어떤 앞 세션인가": /clear 앞, fork 앞, 앞 단계 1 "요청 파악"
local function copy_source_why(me, from)
  if (me and me.cleared_from) ~= from and (me and me.forked_from) == from then return TEXT.why_fork end
  local st = flow_step_of(from)
  if st and (me and me.cleared_from) ~= from then return string.format(TEXT.why_step, st.index, st.name) end
  return TEXT.why_clear
end

local function copy_open(me, from, b)
  local rows = {}
  for _, sec in ipairs(b.sections or {}) do
    for _, it in ipairs(b.items or {}) do
      if it.kind == sec.kind then rows[#rows + 1] = { id = it.id, cells = { sec.title, it.done and (it.text .. " ✓") or it.text } } end
    end
  end
  local why = copy_source_why(me, from)
  if #rows == 0 then return notify(string.format(TEXT.prev_board_empty, session_name(from), why)) end
  local sel = P.ui and P.ui.select
  if type(sel) ~= "function" then return notify(TEXT.no_select, "warn") end
  sel(rows, {
    prompt = string.format(TEXT.copy_title, session_name(from), why),
    hint = TEXT.copy_hint,
    empty = TEXT.copy_empty,
    multi = true,
    key = function(r) return r.id end,
    format_item = function(r) return r.cells end,
  }, function(picked)
    if type(picked) ~= "table" or #picked == 0 then return end
    local ids = {}
    for _, r in ipairs(picked) do ids[#ids + 1] = r.id end
    P.action("board.copy", { from = from, ids = ids })
  end)
end

actions["board.copy_prev"] = { function()
  local me_id = (P.state() or {}).session_id
  local list = P.sessions() or {}
  local me
  for _, s in ipairs(list) do
    if s.session_id == me_id then me = s end
  end
  local from = me and (me.cleared_from or me.forked_from)
  if not from and me and type(me.flow_step) == "table" and me.flow_step.index then
    for _, s in ipairs(list) do
      local f = s.flow_step
      if type(f) == "table" and f.flow_id == me.flow_step.flow_id and f.index == me.flow_step.index - 1 then from = s.session_id end
    end
  end
  if not from then return notify(TEXT.no_prev_session) end
  P.fetch("board", { session = from }, function(ok, b)
    if not ok then return notify(string.format(TEXT.copy_read_failed, tostring(b)), "error") end
    copy_open(me, from, b)
  end)
end, L("앞 세션(/clear 앞·fork 앞·앞 단계)에서 가져오기 (Tab 고르기, Enter)", "Copy from the session before (/clear, fork, previous step) (Tab pick, Enter)"), false }
-- 대화 창의 지금 블록(visual이면 고른 글)을 보드에 더하는 창. 칸은 메모부터 (Tab으로 바꾼다), 원래 메시지는 그 블록의 첫 이벤트
actions["board.add_block"] = { function()
  local st = P.state() or {}
  local b = P.transcript.current_block()
  if st.focus ~= "transcript" or not b then return notify(TEXT.add_block_where, "warn") end
  reload()
  edit_open(model.edit_add("note", kinds(), b.text, b.seq))
end, L("지금 블록(고른 글)을 보드에", "Add this block (selection) to the board"), false }
-- 엔진이 부른다 (세션 찾기에서 고른 원래 메시지 없는 보드 항목, 앞 세션에서 가져온 첫 항목): 보드를 열고 그 항목에 커서, 보드로
-- focus = false면 커서만 그 항목에 둔다 (열려 있지 않으면 열 때 거기서): 앞 세션에서 가져온 첫 항목
actions["board.show"] = { function(ctx)
  local args = type(ctx.args) == "table" and ctx.args or {}
  local id = args.id
  if type(id) ~= "string" then return end
  reload()
  model.reveal(t, items, sections, id)
  if args.focus ~= false then
    if not win then open() end
    if not in_board() then P.win.focus("board") end
  end
  render()
end, L("보드를 열고 그 항목에", "Open the board on that item"), false }

-- 등록 차례는 이름순이 아니라 아래 차례 그대로 (키맵 목록에 그 차례로 보인다)
local ORDER = { "board.toggle", "board.close", "board.add_block", "board.down", "board.up", "board.first", "board.last", "board.prev_section",
  "board.next_section", "board.open", "board.preview", "board.add", "board.edit", "board.done", "board.delete", "board.fold",
  "board.half_down", "board.half_up", "board.section_add", "board.info", "board.copy_prev", "board.show" }
for _, name in ipairs(ORDER) do
  local a = actions[name]
  P.action.register(name, a[1], { desc = a[2], count = a[3] })
end

-- ── 이벤트 ──
local function start()
  if started then return end
  started = true
  reload()
  if P.opt.board_open == true and not win then open() end
end

-- 탭이 바뀌었으면 그 탭의 창 상태로 (처음 가는 탭은 닫힌 보드). 닫힌 탭의 상태는 버린다
local function follow_tab()
  local id = nil
  for _, x in ipairs(P.tabs() or {}) do
    if x.current then id = x.id end
  end
  if id == nil or id == tab_id then return end
  local first = tab_id == nil
  if not first then saved[tab_id] = { win = win, focused = focused, back = back, view_w = view_w } end
  tab_id = id
  local alive = {}
  for _, x in ipairs(P.tabs() or {}) do alive[x.id] = true end
  for k in pairs(saved) do
    if not alive[k] then saved[k] = nil end
  end
  if first then return end
  local st = saved[id]
  saved[id] = nil
  if st then
    win, focused, back, view_w = st.win, st.focused, st.back, st.view_w
    -- 버퍼는 탭들이 같이 쓴다: 이 탭에서 다시 그린다
    if win then render() end
  else
    win, focused, back, view_w = nil, false, nil, 0
  end
end

P.on_ui("tabs", function()
  start()
  follow_tab()
end)

P.on_ui("resize", function(ev)
  screen_w, screen_h = ev.width, ev.height
  start()
  if edit and P.win.get("board_edit") then P.win.set_config("board_edit", edit_frame()) end
end)

-- 세션을 바꾸면 더하기·고치기 창은 닫는다 (그 창의 항목 id·seq는 앞 세션 것)
P.on_ui("session", function()
  follow_tab()
  if edit then edit_close() end
end)

P.on_ui("board", function()
  start()
  reload()
  -- 커서 줄이 없어졌으면 그 자리에 올라온 줄로 (다음에 또 바뀌어도 그 줄을 따라가게)
  model.settle(t, rows)
  render()
end)

-- 휠로 넘겼다 (엔진이 보이는 곳만 옮긴다): 커서 줄이 보이는 곳 밖이면 보이는 곳 안의 줄로 (다시 그릴 때 커서를 따라 되넘기지 않게)
P.on_ui("scroll", function(ev)
  if ev.win ~= "board" or not win or not loaded or #rows == 0 then return end
  local v = P.win.get_view(win)
  local h = math.max(v.height, 1)
  local top, bottom = v.top + 1, v.top + h -- 보이는 화면 줄 (1부터)
  local cur = model.cursor_index(t, rows)
  local first, last = {}, {}
  for k = 1, nlines do
    local ri = lines_map[k]
    if ri then
      first[ri] = first[ri] or k
      last[ri] = k
    end
  end
  if first[cur] and first[cur] >= top and last[cur] <= bottom then return end
  local to = nil
  if first[cur] and last[cur] < top then
    -- 위로 밀려났다: 보이는 곳에서 처음 시작하는 줄
    for k = top, math.min(bottom, nlines) do
      local ri = lines_map[k]
      if ri and first[ri] >= top then
        to = ri
        break
      end
    end
  else
    -- 아래로 밀려났다: 보이는 곳 안에서 끝나는 마지막 줄
    for k = math.min(bottom, nlines), top, -1 do
      local ri = lines_map[k]
      if ri and last[ri] <= bottom then
        to = ri
        break
      end
    end
  end
  if to then
    model.move_to(t, rows, to)
    render()
  end
end)

P.on_ui("win", function(ev)
  if ev.name ~= "board" then return end
  if ev.width ~= view_w then
    view_w = ev.width
  end
  render()
end)

P.on_ui("focus", function(ev)
  start()
  follow_tab()
  -- 더하기·고치기 창을 나갔으면 (마우스로 밖을 눌렀다) 그만둔다: Esc와 같다. 알림의 from이 아니라 지금 포커스로 본다
  -- (지난 이벤트를 다시 받는 동안에는 포커스를 알리지 않아, 다 받은 뒤 한 번 오는 알림의 from이 그 창이 아닐 수 있다)
  if edit and (P.state() or {}).focus ~= "board_edit" then
    edit_close()
    if win and ev.to ~= "board" and floating() then close() end
    focused = ev.to == "board"
    if win then render() end
    return
  end
  -- 떠 있는 modal 창(목록 창·? 도움말)으로 간 것은 보드를 나간 것이 아니다: 떠 있는 보드도 닫지 않고, 보드에서 열었으면 포커스 모양 그대로
  -- (porchr-ui도 그 창을 연 창을 포커스 모양으로 그린다)
  if ev.to_modal then return end
  -- 탭을 바꾸며 옮겼다: from은 앞 탭의 창이다 (이 탭의 들어오기 전 창이 아니다). 이 탭의 포커스 모양만 맞춘다
  if ev.tab_changed then
    focused = ev.to == "board"
    if win then render() end
    return
  end
  -- 보드에서 연 목록 창을 닫고 다른 창으로 갔으면 보드를 나간 것이다
  local left = focused and ev.from_modal and ev.to ~= "board"
  -- 보드와 상관없는 포커스 이동이면 다시 그리지 않는다
  if ev.to ~= "board" and ev.from ~= "board" and not left then return end
  if ev.to == "board" then
    -- 닫힌 Lua 창(목록 창·글 받는 창)에서 돌아왔으면 돌아갈 곳으로 적지 않는다 (보드에서 연 ? 도움말을 닫은 뒤 q가 닫힌 창으로 가지 않게)
    local closed = ev.from ~= "input" and ev.from ~= "transcript" and ev.from ~= "permission" and P.win.get(ev.from) == nil
    if ev.from ~= nil and ev.from ~= "board" and ev.from ~= "board_edit" and not closed then back = ev.from end
    focused = true
  elseif ev.from == "board" or left then
    -- 더하기·고치기 창으로 가는 것은 보드를 나가는 것이 아니다
    if ev.to == "board_edit" then return end
    focused = false
    -- 떠 있는 보드는 나가면 닫는다 (미리 보기는 남는다: 보드를 보며 입력창에 쓸 때 대화 창이 그 블록에 있게)
    if win and floating() then close() end
  end
  if win then render() end
end)

-- ── 키 (조작 모양마다) ──
local style = P.style()
if style == "nvim" then
  local n = "normal"
  local map = P.keymap.set
  -- Space mm 열기/닫기 (열면 보드로), Space ma 대화 창의 지금 블록(visual이면 고른 글)을 보드에 (더하기 창이 뜬다. 칸은 Tab으로)
  P.keymap.group("<leader>m", L("맥락 보드", "context board"))
  map(n, "<leader>mm", "board.toggle", L("맥락 보드 열기/닫기", "Toggle context board"))
  map({ "normal", "visual", "vline", "vblock" }, "<leader>ma", function()
    local visual = (P.state() or {}).visual ~= nil
    P.action("board.add_block")
    if visual then P.mode.set("normal") end
  end, L("지금 블록(고른 글)을 보드에", "Add this block (selection) to the board"))
  -- 보드 창에서만 먹는 키 (win = "board", 트리와 같은 방식). Ctrl+h로 대화 쪽, 대화 쪽에서 Ctrl+l로 보드.
  -- Enter는 원래 메시지로 (대화 창의 그 블록. '' 로 돌아온다), p는 대화 창만 옮겨 미리 본다 (보드에 남는다).
  -- 그 뒤 입력창으로 가도 대화 창은 그 자리를 지킨다 (보드와 그 메시지를 보며 쓴다). 보내면 다시 맨 아래를 따라간다.
  -- 더하기·고치기 창: 첫 줄이 글, Alt+Enter로 다음 줄부터 자세히, Tab 칸 바꾸기, Enter 저장, Esc 그만
  local function bmap(keys, target, desc, hidden)
    map(n, keys, target, { desc = desc, win = "board", hidden = hidden })
  end
  bmap("j", "board.down", L("아래", "Down"), true)
  bmap("k", "board.up", L("위", "Up"), true)
  bmap("<Down>", "board.down", L("아래", "Down"), true)
  bmap("<Up>", "board.up", L("위", "Up"), true)
  bmap("gg", "board.first", L("맨 위", "Top"), true)
  bmap("G", "board.last", L("맨 아래", "Bottom"), true)
  bmap("{", "board.prev_section", L("앞 칸", "Previous section"), true)
  bmap("}", "board.next_section", L("다음 칸", "Next section"), true)
  bmap("<C-d>", "board.half_down", L("반 화면 아래", "Half page down"))
  bmap("<C-u>", "board.half_up", L("반 화면 위", "Half page up"))
  bmap("<CR>", "board.open", L("원래 메시지로 · 칸 접기/펴기", "Go to original message · toggle section"))
  bmap("p", "board.preview", L("미리 보기 (대화 창만 옮긴다)", "Preview (moves only the conversation)"))
  bmap("a", "board.add", L("더하기 (커서 칸에)", "Add (to the cursor section)"))
  -- 사용자 칸 (neo-tree의 a 파일·A 폴더처럼): A는 이 세션에 칸 더하기 (첫 줄 이름, Alt+Enter 설명).
  -- 세션 칸 제목에서 r 이름·설명 바꾸기, d 칸 지우기(항목은 메모로). 모든 세션에 둘 칸은 설정 파일 [board] sections
  bmap("A", "board.section_add", L("칸 더하기 (이 세션)", "Add section (this session)"))
  bmap("K", "board.info", L("칸·항목 정보 (출처·설명·원래 메시지)", "Section·item info (source·description·original message)"))
  -- 앞 세션의 보드에서 가져오기 (/clear 앞 세션, fork한 앞 세션, 흐름의 앞 단계 세션, p 미리 보기의 짝): 그 보드의 항목 목록 창, Tab으로 여럿 고르고
  -- Enter로 복사. 가져온 항목의 원래 메시지는 앞 세션의 그 메시지다 (Enter로 그 세션에 간다)
  bmap("P", "board.copy_prev", L("앞 세션(/clear 앞·fork 앞·앞 단계)에서 가져오기 (Tab 고르기, Enter)", "Copy from the session before (/clear, fork, previous step) (Tab pick, Enter)"))
  bmap("r", "board.edit", L("고치기 (첫 줄 글, 다음 줄부터 자세히. 세션 칸 제목이면 이름·설명)", "Edit (first line: text, next lines: details. On a session section title: name·description)"))
  bmap("x", "board.done", L("끝 표시 (할 일·정할 것·사용자 칸)", "Mark done (To do·Open questions·user sections)"))
  bmap("d", "board.delete", L("지우기 (확인 창. 세션 칸 제목이면 칸, 항목은 메모로)", "Delete (confirm. On a session section title: the section, its items move to Notes)"))
  bmap("za", "board.fold", L("칸 접기/펴기", "Toggle section"))
  bmap("q", "board.toggle", L("보드 닫기", "Close board"))
  bmap("?", "keymap.window", L("이 도움말", "This help"))
elseif style == "normal" then
  -- normal 조작 (porchr-code keymap, 모드 하나 "chat"): 보드는 Ctrl+P (엔진 내장 키맵과 같은 자리), 대화 창의 지금 블록을 보드에 Ctrl+X m.
  -- 보드 창 안은 글을 받지 않아 글자 키가 동작이다 (한글 상태 자모도 같은 자리 영문 키로). Esc는 입력창으로, Ctrl+P는 보드 안에서도 닫기
  local c = "chat"
  local map = P.keymap.set
  map(c, "<C-p>", "board.toggle", L("맥락 보드 열기/닫기", "Toggle context board"))
  map(c, "<C-x>m", "board.add_block", L("지금 블록을 보드에", "Add this block to the board"))
  local function bmap(keys, target, desc, hidden)
    map(c, keys, target, { desc = desc, win = "board", hidden = hidden })
  end
  bmap("<Up>", "board.up", L("위", "Up"), true)
  bmap("<Down>", "board.down", L("아래", "Down"), true)
  bmap("k", "board.up", L("위", "Up"), true)
  bmap("j", "board.down", L("아래", "Down"), true)
  bmap("<C-n>", "board.down", L("아래", "Down"), true)
  bmap("<Home>", "board.first", L("맨 위", "Top"), true)
  bmap("<End>", "board.last", L("맨 아래", "Bottom"), true)
  bmap("g", "board.first", L("맨 위", "Top"), true)
  bmap("G", "board.last", L("맨 아래", "Bottom"), true)
  bmap("<PageDown>", "board.half_down", L("반 화면 아래", "Half page down"), true)
  bmap("<PageUp>", "board.half_up", L("반 화면 위", "Half page up"), true)
  bmap("<CR>", "board.open", L("원래 메시지로 · 칸 접기/펴기", "Go to original message · toggle section"))
  bmap("p", "board.preview", L("미리 보기 (대화 창만 옮긴다)", "Preview (moves only the conversation)"))
  bmap("a", "board.add", L("더하기 (커서 칸에)", "Add (to the cursor section)"))
  bmap("A", "board.section_add", L("칸 더하기 (이 세션)", "Add section (this session)"))
  bmap("i", "board.info", L("칸·항목 정보 (출처·설명·원래 메시지)", "Section·item info (source·description·original message)"))
  bmap("P", "board.copy_prev", L("앞 세션(/clear 앞·fork 앞·앞 단계)에서 가져오기 (Tab 고르기, Enter)", "Copy from the session before (/clear, fork, previous step) (Tab pick, Enter)"))
  bmap("r", "board.edit", L("고치기 (첫 줄 글, 다음 줄부터 자세히. 세션 칸 제목이면 이름·설명)", "Edit (first line: text, next lines: details. On a session section title: name·description)"))
  bmap("x", "board.done", L("끝 표시 (할 일·정할 것·사용자 칸)", "Mark done (To do·Open questions·user sections)"))
  bmap("d", "board.delete", L("지우기 (확인 창. 세션 칸 제목이면 칸, 항목은 메모로)", "Delete (confirm. On a session section title: the section, its items move to Notes)"))
  bmap("<Del>", "board.delete", L("지우기", "Delete"), true)
  bmap("<Space>", "board.fold", L("칸 접기/펴기", "Toggle section"))
  bmap("<Esc>", "focus.input", L("입력창으로", "Back to input"))
  bmap("q", "board.toggle", L("보드 닫기", "Close board"))
  bmap("?", "keymap.window", L("이 도움말", "This help"))
end

return M
