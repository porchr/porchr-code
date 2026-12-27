-- porchr-code keymap: normal 조작 플러그인 (플러그인 API 3, kind = "keymap", style = "normal").
-- Claude Code처럼 모드 없이 바로 입력하고 Claude Code의 키를 쓴다 (Claude Code 2.1.328 기본 키에 맞췄다). Claude Code에 없는 porchr 기능은
-- Ctrl+X 묶음에 둔다 (Claude Code도 Ctrl+X를 앞 키로 쓴다: Ctrl+X Ctrl+E 에디터 등). 키 입력만 맡는다: 마우스·붙여넣기·한글 조합은 엔진,
-- 트리 창 안의 키는 그 화면 플러그인이 porchr.style() == "normal"이면 묶는다 (모드 이름은 아래 "chat" 하나).
-- 입력창 글 편집 키(BS·Del·화살표·Home·End·Ctrl+A·E·W·H, Alt+Enter·Shift+Enter·Ctrl+J 줄바꿈, Option+← → 단어)는 엔진 것이 그대로 남는다.
-- 묶지 않은 것: Ctrl+h/j/k/l 창 이동(입력 편집 키다: 창은 Ctrl+T·Ctrl+P·Ctrl+O·Esc와 마우스로), 실행 취소 Ctrl+_ (엔진의 실행 취소는 INSERT
-- 한 번 단위라 모드 없는 입력에서는 맞지 않는다), Claude Code의 Ctrl+S 쓰던 글 치워 두기·Ctrl+V 그림·Alt+P 모델 등 (porchr에 아직 없다).
-- 보낸 글은 Claude Code처럼: 입력창 첫 줄의 ↑ = 앞 보낸 글, 불러오는 중 마지막 줄의 ↓ = 뒤 보낸 글 (여러 줄 글의 가운데에서는 줄 이동),
-- Ctrl+R = 보낸 글 찾기 창 (범위는 창 안 Ctrl+T: Claude Code는 Ctrl+S지만 porchr의 다른 찾기 창과 같은 키). 키 제약: F키를 쓰지 않는다. Option+숫자는 AeroSpace가 쓴다. Ctrl+B는 tmux 앞 키라 쓰지 않는다.
local P = porchr

-- 글 언어: 키 설명·묶음 이름·알림은 설정 파일 맨 위 lang (porchr.lang()). 모드·키 이름은 두 언어 같다
local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

-- 엔진의 내장 전역 키(Ctrl+Q·Ctrl+X·Tab 등)는 끈다: 이 플러그인이 다 묶는다 (Tab은 흐린 글 받기, Shift+Tab은 권한 모드, Ctrl+X는 묶음)
P.opt.builtin_keys = false
-- 한글 상태에서도 입력창 밖(트리·대화 창)의 글자 키가 먹게: 두벌식 자모를 같은 자리 영문 키로 (입력창에서는 한글 그대로)
P.opt.hangul_keys = true
-- 대화 창의 y(블록 복사)는 시스템 클립보드에도
P.opt.clipboard = "unnamedplus"

-- 모드는 하나: 글을 받는 모드, 이름표 없음 (입력창 제목에 모드가 보이지 않는다). 이름이 "normal"이 아닌 것은 nvim을 생각하고 "normal" 모드에
-- 묶은 키(사용자 init.lua·남의 플러그인의 <leader> 키 등)가 이 조작에서 먹지 않게 하려는 것이다 (Space가 앞 키가 되어 입력창에 Space를 못 치지 않게)
local M = "chat"
P.mode.define(M, { label = "", input = true, cursor = "bar" })
P.mode.set(M)

local map = P.keymap.set
local function st() return P.state() or {} end
local function input_empty() return (st().input or "") == "" end
local function in_turn() return st().in_turn == true end

-- 두 번 누르면 나가기 (Claude Code의 Ctrl+C·Ctrl+D 두 번): 처음 누르면 알리고 2초 안에 한 번 더 누르면 porchr-ui를 닫는다.
-- 그 뒤 코어가 할 일(남기기·하던 일을 마치고 끄기·같이 끄기)은 코어 설정 [core] on_ui_quit대로다 (porchr-ui의 quit 동작이 묻고 알린다)
local armed, disarm = nil, nil
local function quit_twice(name)
  if armed == name then
    P.action("quit")
    return
  end
  armed = name
  if disarm then P.timer.stop(disarm) end
  disarm = P.timer.start(2000, function()
    armed, disarm = nil, nil
  end)
  P.notify(string.format(L("%s를 한 번 더 누르면 나간다", "Press %s again to exit"), name))
end

-- ── 입력창 (Claude Code의 Chat). 먼저 묶은 것이 바닥 안내 줄의 앞에 온다 ──
local function imap(keys, target, desc, opts)
  opts = opts or {}
  opts.desc, opts.win = desc, "input"
  map(M, keys, target, opts)
end
imap("<CR>", "prompt.submit", L("보내기", "send"))
-- Esc는 턴 중에만 멈추기 (Claude Code의 esc to interrupt). 쉬는 턴의 Esc는 아무것도 하지 않는다. 진행 줄의 멈추기 키가 이것이다
imap("<Esc>", "agent.cancel", L("턴 멈추기 (턴 중)", "stop the turn (in a turn)"), { when = in_turn })
imap("<S-Tab>", "permission_mode.next", L("다음 권한 모드", "next permission mode"))
-- 빈 입력창의 ?는 키 목록 (Claude Code의 ? for shortcuts). 글이 있으면 ? 글자 그대로
imap("?", "keymap.list", L("키 목록 (빈 입력창)", "shortcuts (empty input)"), { when = input_empty })
-- Tab: 흐린 글 받기 (낱말 후보·다음 질문 추천, Claude Code와 같다). 흐린 글이 없으면 아무것도 하지 않는다
imap("<Tab>", "completion.accept_ghost", L("흐린 글 받기", "accept ghost text"))
imap("<C-Space>", "completion.show", L("자동완성 열기", "open completion"), { hidden = true })
-- 보낸 글: 첫 줄의 ↑는 앞 보낸 글, 불러오는 중 마지막 줄의 ↓는 뒤 보낸 글 (가장 새 글을 지나면 쓰던 글). 아니면 엔진의 ↑↓ (줄 이동)
local function on_first_line() return (st().input_line or 0) == 0 end
local function browsing_on_last_line()
  local s = st()
  return s.history ~= nil and (s.input_line or 0) >= (s.input_lines or 1) - 1
end
imap("<Up>", "input.history_prev", L("앞 보낸 글 (첫 줄)", "previous sent message (first line)"), { when = on_first_line, hidden = true })
imap("<Down>", "input.history_next", L("뒤 보낸 글 (마지막 줄)", "next sent message (last line)"), { when = browsing_on_last_line, hidden = true })
imap("<C-r>", "search.history", L("보낸 글 찾기", "search sent messages"))
imap("<C-k>", "edit.delete_to_end", L("줄 끝까지 지우기", "delete to end of line"), { hidden = true })
imap("<C-u>", "edit.delete_line_back", L("줄 앞까지 지우기", "delete to start of line"), { hidden = true })
-- Claude Code처럼 Ctrl+V로 클립보드 그림을 붙인다 (자리 글 [Image #N]. 글은 터미널 붙여넣기 Cmd+V, 그림 파일은 끌어 놓기)
imap("<C-v>", "input.paste_image", L("클립보드 그림 붙이기", "paste image from clipboard"))

-- 자동완성 메뉴가 열려 있을 때 (Claude Code의 Autocomplete): ↑↓ 옮기기, Tab 받기, Enter 고른 것 넣기(고른 것이 없으면 보내기), Esc 닫기
for _, m in ipairs({
  { "<Up>", "completion.prev", L("앞 후보", "previous item") },
  { "<C-p>", "completion.prev", L("앞 후보", "previous item") },
  { "<Down>", "completion.next", L("다음 후보", "next item") },
  { "<C-n>", "completion.next", L("다음 후보", "next item") },
  { "<Tab>", "completion.select_and_accept", L("고르고 넣기", "select and insert") },
  { "<CR>", "completion.accept", L("고른 후보 넣기 (없으면 보내기)", "insert selected item (none selected: send)") },
  { "<Esc>", "completion.hide", L("자동완성 닫기", "close completion") },
}) do
  map(M, m[1], m[2], { desc = m[3], win = "completion" })
end

-- ── 어디서나 ──
-- Ctrl+C: 쓰던 글 지우기 → (빈 입력창이면) 턴 멈추기 → (쉬면) 두 번 누르면 나가기 (Claude Code와 같다). 입력창이 아닌 창(트리 등)에서는
-- 입력창으로 돌아가기만 한다 (보이지 않는 쓰던 글을 지우지 않게). 답 창에서는 턴 멈추기 (Claude Code의 권한 창 Ctrl+C). 시작 화면(입력창이 없다)에서는
-- 두 번 누르면 나가기
map(M, "<C-c>", function()
  local focus = st().focus
  if focus == "start" then
    quit_twice("Ctrl+C")
    return
  end
  if focus ~= "input" and focus ~= "permission" then
    P.action("focus.input")
    return
  end
  if focus == "input" and not input_empty() then
    P.action("input.clear")
    return
  end
  if in_turn() then
    P.action("agent.cancel")
    return
  end
  quit_twice("Ctrl+C")
end, L("글 지우기 · 턴 멈추기 · 두 번 누르면 나가기", "clear input · stop the turn · press twice to exit"))
-- Ctrl+D: 입력창과 시작 화면에서만. 빈 입력창·시작 화면이면 두 번 누르면 나가기, 글이 있으면 커서 글자 지우기 (트리에서 vim 습관의 Ctrl+D가 나가지 않게)
map(M, "<C-d>", function()
  local focus = st().focus
  if focus == "start" then return quit_twice("Ctrl+D") end
  if focus ~= "input" then return end
  if input_empty() then
    quit_twice("Ctrl+D")
  else
    P.action("input.delete")
  end
end, L("두 번 누르면 나가기 (빈 입력창)", "press twice to exit (empty input)"))
map(M, "<C-g>", "editor.open", L("에디터로 입력창 편집 ($EDITOR)", "edit input in $EDITOR"))
map(M, "<C-l>", "input.clear", L("입력 지우기", "clear input"))
-- Ctrl+O: 대화 창 ↔ 입력창 (Claude Code의 대화 보기 Ctrl+O 자리). canvas window에서도 입력창으로. 대화를 보이는 window가 없으면 지금 window로
map(M, "<C-o>", function()
  local f = st().focus or ""
  if f == "transcript" or f:match("^canvas%.%d+$") then
    P.action("focus.input")
  else
    P.win.focus("transcript")
  end
end, L("대화 창 ↔ 입력창", "conversation ↔ input"))
map(M, "<C-f>", "search.sessions", L("세션 찾기 (모든 세션)", "search sessions (all sessions)"))

-- ── Ctrl+X 묶음: porchr 기능 (잠깐 있으면 which-key 창) ──
P.keymap.group("<C-x>", "porchr")
local function xmap(k, target, desc, hidden)
  map(M, "<C-x>" .. k, target, { desc = desc, hidden = hidden })
end
xmap("s", "session.pick", L("세션 고르기", "pick session"))
xmap("n", "session.new", L("새 세션", "new session"))
xmap("N", "session.new_folder", L("새 세션 (폴더 고르기)", "new session (pick folder)"))
xmap("g", "session.new_agent", L("새 세션 (에이전트 고르기)", "new session (pick agent)"))
xmap("u", "session.new_sub", L("sub 세션 (지금 main 아래)", "sub session (under the current main)"))
xmap("f", "session.fork", L("세션 fork", "fork session"))
xmap("A", "session.adopt", L("에이전트 세션 이어받기", "adopt an agent session"))
xmap("r", "session.rename", L("세션 이름 바꾸기", "rename session"))
xmap("i", "session.info", L("세션 정보", "session info"))
xmap("y", "session.yank", L("세션 id 복사", "copy session id"))
xmap("d", "session.delete", L("세션 지우기", "delete session"))
-- z: 지운 세션을 되돌린다 (Ctrl+Z 되돌리기처럼). D는 한글 상태에서 d(세션 지우기)와 같은 ㅇ이라 쓰지 않는다
xmap("z", "trash.view", L("휴지통", "trash"))
-- Q: 한글 상태에서도 ㅃ(Shift+ㅂ)라 q(window 닫기)와 갈린다 (Shift+ㅌ은 ㅌ이라 X는 x 탭 닫기가 된다)
xmap("Q", "session.close_agent", L("에이전트 프로세스 닫기 (턴 중·백그라운드 작업이 남았으면 묻는다)", "close the agent process (asks during a turn or with background tasks)"))
xmap("o", "session.other", L("바로 전 세션", "alternate session"))
-- 이 탭 buffer 목록의 앞·다음 (session buffer·canvas buffer, porchr#46)
xmap("[", "buffer.prev", L("앞 buffer", "previous buffer"))
xmap("]", "buffer.next", L("다음 buffer", "next buffer"))
-- window·canvas (porchr#46): Ctrl+K·Ctrl+L이 입력창 편집 키라 Ctrl+h/j/k/l 대신 Ctrl+X Tab으로 window 사이를 돈다
xmap("e", "canvas.pick", L("canvas 열기", "open canvas"))
-- 에이전트가 마지막으로 쓴 캔버스 (알림 "에이전트가 캔버스를 썼다"가 이 키를 보인다)
xmap("E", "canvas.open_last", L("쓴 캔버스 열기", "open written canvas"))
xmap("<Tab>", "window.next", L("다음 window", "next window"))
xmap("q", "window.close", L("window 닫기", "close window"))
-- 탭 (porchr#46): Ctrl+Tab은 Ghostty가, Cmd 키는 터미널이 가져가 Ctrl+X 묶음에. 새 탭은 welcome
xmap("+", "tab.new", L("새 탭", "new tab"))
xmap("{", "tab.prev", L("앞 탭", "previous tab"))
xmap("}", "tab.next", L("다음 탭", "next tab"))
xmap("x", "tab.close", L("탭 닫기", "close tab"))
-- 1~9: 그 번호의 탭 (which-key에는 1만 보인다)
for i = 1, 9 do
  local desc = i == 1 and L("그 번호의 탭 (1~9)", "tab by number (1~9)") or string.format(L("%d번 탭", "tab %d"), i)
  xmap(tostring(i), function() P.action("tab.select", { index = i }) end, desc, i > 1)
end
xmap("a", "ask.focus", L("답 창으로", "go to the answer pane"))
xmap("w", "session.next_waiting", L("답 대기 세션으로", "go to a session waiting for an answer"))
xmap("c", "agent.cancel", L("턴 멈추기", "stop the turn"))
xmap("b", "tasks.jump", L("백그라운드 작업으로", "go to background task"))
xmap("j", "subs.jump", L("도는 sub로", "go to running sub session"))
xmap("v", "flow.view", L("흐름 보기", "flow view"))
xmap("h", "flow.handoff", L("흐름 넘기기 (입력창의 글이 보고)", "hand off the flow (input is the report)"))
xmap("t", "transcript.toggle_work", L("작업 과정 숨기기/보이기", "hide/show Work"))
xmap("T", "theme.pick", L("테마 고르기 (미리 보기)", "pick theme (preview)"))
xmap("I", "input.toggle", L("입력창 켜기/끄기", "toggle input box"))
xmap("l", "notify.history", L("지난 알림", "notification history"))
xmap("U", "usage.view", L("구독 사용량", "subscription usage"))
xmap("p", "setup.permission", L("권한 모드 다시 고르기", "pick permission mode again"))
xmap("k", "setup.keymap", L("조작 플러그인 다시 고르기", "pick control plugin again"))
-- Claude Code의 /login은 porchr 안(claude -p)에서 막힌다: 화면을 넘겨 porchr login(지금 세션의 에이전트 CLI의 로그인)을 돌리고 Enter로 돌아온다
xmap("L", "agent.login", L("에이전트 로그인 (porchr login)", "agent login (porchr login)"))
xmap("?", "keymap.list", L("키맵 목록", "keymaps"))
xmap("R", "core.reconnect", L("코어 다시 붙기", "reconnect to core"))
xmap("<C-e>", "editor.open", L("에디터로 입력창 편집 ($EDITOR)", "edit input in $EDITOR"), true)
-- Claude Code의 Ctrl+X Ctrl+K(백그라운드 에이전트 끄기)는 porchr에 없다: 묶지 않으면 Ctrl+K만 다시 처리되어 줄 끝까지 지운다
xmap("<C-k>", function()
  P.notify(L("Claude Code의 Ctrl+X Ctrl+K(백그라운드 에이전트 끄기)는 porchr에 없다", "Claude Code's Ctrl+X Ctrl+K (kill background agents) isn't in porchr"))
end, L("(Claude Code의 백그라운드 에이전트 끄기: 없다)", "(Claude Code's kill background agents: not here)"), true)
xmap("<C-c>", "quit", L("나가기", "quit"))

-- ── 대화 창 (Claude Code의 대화 보기 Transcript): 블록 단위로 옮긴다 ──
local function tmap(keys, target, desc, hidden)
  map(M, keys, target, { desc = desc, win = "transcript", hidden = hidden })
end
tmap("<Up>", "block.prev", L("앞 블록", "previous block"))
tmap("<Down>", "block.next", L("다음 블록", "next block"))
tmap("k", "block.prev", L("앞 블록", "previous block"), true)
tmap("j", "block.next", L("다음 블록", "next block"), true)
tmap("<C-n>", "block.next", L("다음 블록", "next block"), true)
tmap("g", "block.first", L("맨 위", "top"))
tmap("G", "block.last", L("맨 아래", "bottom"))
tmap("<Home>", "block.first", L("맨 위", "top"), true)
tmap("<End>", "block.last", L("맨 아래", "bottom"), true)
tmap("<Space>", "block.page_down", L("다음 쪽", "page down"))
tmap("b", "block.page_up", L("앞 쪽", "page up"))
tmap("<PageDown>", "block.page_down", L("다음 쪽", "page down"), true)
tmap("<PageUp>", "block.page_up", L("앞 쪽", "page up"), true)
tmap("<C-d>", "block.page_down", L("다음 쪽", "page down"), true)
tmap("<C-u>", "block.page_up", L("앞 쪽", "page up"), true)
tmap("<C-f>", "block.page_down", L("다음 쪽", "page down"), true)
-- Enter: 그림이 붙은 질문 블록이면 porchr-ui가 화면 플러그인의 그림 갤러리를 연다 (첫 그림부터)
tmap("<CR>", "block.toggle", L("펼치기/접기 · 그림 붙은 질문은 갤러리", "expand/collapse · gallery on a prompt with images"))
tmap("<Right>", "block.full", L("전부 펴기", "expand fully"))
-- ←: 이미 접혔거나 접을 수 없는 블록이면 그 블록이 든 작업 과정을 한 줄로 접는다 (Enter·→는 그 줄을 편다)
tmap("<Left>", "block.close", L("한 단계 접기", "collapse one level"))
-- Ctrl+E: 모든 블록·작업 과정 전부 펴기 ↔ 접기 (Claude Code 대화 보기의 Ctrl+E 다 보이기 자리)
local all_open = false
tmap("<C-e>", function()
  all_open = not all_open
  P.action(all_open and "block.open_every" or "block.close_every")
end, L("모든 블록·작업 과정 펴기 ↔ 접기", "expand all ↔ collapse all (blocks and Work)"))
tmap("y", "block.yank", L("블록 원문 복사", "copy block raw text"))
tmap("[", "turn.prev", L("앞 턴", "previous turn"))
tmap("]", "turn.next", L("다음 턴", "next turn"))
tmap("<Esc>", "focus.input", L("입력창으로", "back to input"))
tmap("q", "focus.input", L("입력창으로", "back to input"), true)
tmap("<C-c>", "focus.input", L("입력창으로", "back to input"), true)

-- ── 시작 화면 (porchr-ui를 세션 없이 켰을 때, 입력창이 없다): 한 글자 키, 조작 플러그인과 상관없이 같다 (porchr-nvim도). 메뉴는 화면 묶음이
-- 이 창에 묶인 키로 그린다. 세션 트리는 e (이 조작의 트리 키 Ctrl+T도 된다) ──
local function smap(keys, target, desc)
  map(M, keys, target, { desc = desc, win = "start" })
end
smap("f", "session.pick", L("세션 찾기 (세션 고르기 창)", "find sessions (session picker)"))
smap("c", "canvas.pick", L("캔버스 찾기", "find canvases"))
smap("s", "snapshot.restore", L("Restore: 지난번 닫을 때의 탭·window 되살리기", "Restore: bring back the tabs and windows of the last close"))
smap("r", "session.recent", L("최근 세션 (최근 활동 순)", "recent sessions (most recent activity first)"))
smap("n", "start.new", L("새 세션 (welcome: 첫 글을 쓴다)", "new session (welcome: type the first message)"))
smap("/", "search.sessions", L("세션 글 찾기", "search session text"))
smap("e", "tree.toggle", L("세션 트리", "session tree"))
smap("q", "quit", L("나가기", "quit"))

-- ── canvas window (porchr#46): 읽기 전용 Markdown, 글자 커서 없이 줄·쪽 단위로 넘긴다 ──
local function cmap(keys, target, desc, hidden)
  map(M, keys, target, { desc = desc, win = "canvas", hidden = hidden })
end
cmap("<Up>", "scroll.line_up", L("위로 한 줄", "scroll up a line"))
cmap("<Down>", "scroll.line_down", L("아래로 한 줄", "scroll down a line"))
cmap("k", "scroll.line_up", L("위로 한 줄", "scroll up a line"), true)
cmap("j", "scroll.line_down", L("아래로 한 줄", "scroll down a line"), true)
cmap("<Space>", "scroll.page_down", L("다음 쪽", "page down"))
cmap("b", "scroll.page_up", L("앞 쪽", "page up"))
cmap("<PageDown>", "scroll.page_down", L("다음 쪽", "page down"), true)
cmap("<PageUp>", "scroll.page_up", L("앞 쪽", "page up"), true)
cmap("<Esc>", "focus.input", L("입력창으로", "back to input"))
cmap("q", "focus.input", L("입력창으로", "back to input"), true)
cmap("<C-c>", "focus.input", L("입력창으로", "back to input"), true)

-- 답 창(권한 요청·질문·계획 승인)의 키는 화면 묶음의 ask 플러그인이 조작 모양과 상관없이 갖는다: ↑↓·Ctrl+N/P·숫자·Enter·Esc(답 창에서 나가기,
-- 요청은 기다린다)·Space(여러 개 고르기). 답 창은 쓰던 글이 없으면 요청이 올 때 저절로 포커스를 받고, 있으면 Ctrl+X a로 간다
-- 세션 트리(Ctrl+T)와 그 창 안 키는 화면 묶음의 tree 플러그인이 조작 모양 normal이면 묶는다
