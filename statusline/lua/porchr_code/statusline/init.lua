-- porchr-code statusline: 머리줄·진행 줄·작업 줄·바닥 안내 줄 (플러그인 API 3). 창 이름 "header"(입력창 아래 한 줄)·"progress"(대화 창
-- 맨 아래, 턴이 도는 동안)·"tasks"(입력창 밑 백그라운드 작업·도는 sub 줄)·"footer"(바닥 안내 줄). 자리는 layout 플러그인이 정한다.
-- 값은 엔진이 읽어 준 그대로 쓴다 (porchr.status()·usage()·sessions()·state()), 줄 규칙은 model.lua. 머리줄의 git 브랜치는 이 플러그인이
-- porchr.system으로 읽는다 (켤 때·세션을 바꿀 때·지금 세션의 턴이 끝날 때·1분마다). 진행 줄의 글은 설정 lang과 상관없이 영어 하나
-- (Claude Code 진행 줄 모양), 나머지는 lang을 따른다.
--
-- 머리줄 왼쪽 끝에는 세션 트리 켜기 버튼 (◧, 누르면 tree.toggle: 그 플러그인이 있을 때만).
-- 입력창(엔진 창 input) 제목에 모드와 누르는 중인 키를 보인다 (` 입력 · NORMAL · d2 `, porchr.win.set_config로 제목만: 테두리·여백은 그대로).
-- 찾기 줄(`/`·`?`)이 떠 있으면 머리줄 자리에 그것을 그리고 porchr.cmdline.claim으로 맡는다 (키와 찾기는 엔진. 이 플러그인이 없으면 엔진 최소판).
--
-- 옵션 (porchr.opt, 사용자 init.lua에서): hintline (기본 true: 바닥 안내 줄, porchr-nvim은 끈다), header_buttons (기본 true: 트리 버튼),
-- input_title (기본 true: 입력창 제목. false면 이 플러그인은 입력창 제목을 정하지 않는다: 사용자 init.lua에서 제목을 정할 때)
local P = porchr
local model = require("porchr_code.statusline.model")

local M = {}

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  input = L("입력", "Input"),
  -- 세션이 없는 탭(welcome)에서 welcome window가 보이지 않을 때 입력창 제목: 보내면 새 세션
  input_new = L("새 세션", "new session"),
  disconnected = L("[코어와 연결 끊김]", "[Disconnected from the core]"),
  sub_of = L("%s의 sub", "sub of %s"),
  -- 세션 spec: 에이전트가 받아들였지만 다르게 알린 값 (경고 표시), 턴 끝에 바뀔 값이 있다
  spec_differs = L("⚠ 알린 값 %s", "⚠ reported %s"),
  spec_pending = L("턴 끝에 바뀜", "changes at turn end"),
  spec_none = L("없음", "none"),
  background_count = L("백그라운드 %d", "%d background"),
  background_tools = L("도구 %d", "%d tools"),
  background_tokens = L("토큰 %s", "%s tokens"),
  subs_count = L("도는 sub %d", "%d running subs"),
  go = L("가기", "go"),
  peer_waiting = L("답 대기 %d", "waiting for you %d"),
  peer_running = L("도는 중", "running"),
  peer_queued = L("우편함 %d", "inbox %d"),
  quit_label = L("나가기", "Quit"),
  -- 찾기 줄에서 찾은 곳이 없다
  cmdline_not_found = L(" [없음] ", " [none] "),
  -- 바닥 안내 줄 (내장 키맵의 키)
  footer = {
    disconnected = L("코어와 연결 끊김", "Disconnected from the core"),
    retrying = L("1초마다 다시 붙어 본다", "Retrying every second"),
    restart_core = L("Ctrl+R 코어를 띄우고 붙기", "Ctrl+R start the core and attach"),
    quit = L("Ctrl+Q 나가기", "Ctrl+Q quit"),
    answer_pane = L("답 창: ↑↓·숫자·Enter", "Answer pane: ↑↓·number·Enter"),
    leave = L("Esc 나가기", "Esc leave"),
    elsewhere = L("Tab 다른 곳으로", "Tab elsewhere"),
    stop = L("Ctrl+X 멈추기", "Ctrl+X stop"),
    send = L("Enter 보내기", "Enter send"),
    newline = L("Alt+Enter 줄바꿈", "Alt+Enter newline"),
    to_transcript = L("Tab 대화 창", "Tab conversation"),
    clear = L("Ctrl+C 지우기", "Ctrl+C clear"),
    sessions = L("Ctrl+O 세션", "Ctrl+O sessions"),
    new_session = L("Ctrl+N 새 세션", "Ctrl+N new session"),
    tree = L("Ctrl+T 세션 트리", "Ctrl+T session tree"),
    blocks = L("↑↓ 블록", "↑↓ blocks"),
    first_last = L("Home/End 처음/끝", "Home/End first/last"),
    fold = L("Enter 펼치기/접기", "Enter expand/collapse"),
    to_input = L("Esc 입력창", "Esc input box"),
    choose = L("↑↓ 고르기", "↑↓ choose"),
    confirm = L("Enter 확정", "Enter confirm"),
    open = L("Enter 열기", "Enter open"),
    delete = L("Del 지우기", "Del delete"),
    close_tree = L("Ctrl+T 닫기", "Ctrl+T close"),
  },
}

-- 옵션 기본값 (이 플러그인의 옵션이다. 먼저 읽은 조작 플러그인·사용자 init.lua가 바꾼 것을 쓴다: 그릴 때 읽는다)
if P.opt.hintline == nil then P.opt.hintline = true end
if P.opt.header_buttons == nil then P.opt.header_buttons = true end
if P.opt.input_title == nil then P.opt.input_title = true end

-- 이름표 기본값 (테마 파일·사용자가 정한 것을 덮지 않는다)
local function hl(name, def)
  def.default = true
  P.hl.set(name, def)
end
-- 머리줄
hl("HeaderText", { link = "Normal" })               -- 보통 글과 ` | `
hl("HeaderTitle", { link = "HeaderText" })          -- 맨 앞 모델 이름 [Opus 5.5]
hl("HeaderAlert", { link = "Error", bold = true })  -- 버전 경고, 코어와 연결 끊김, 한도 창 막힘
hl("PermissionDanger", { link = "Error", bold = true }) -- ⏵⏵ bypass
hl("PermissionAuto", { link = "Warn" })             -- ⏵⏵ auto (terminal 테마는 Claude Code의 220)
hl("PermissionPlan", { link = "Accent" })           -- ⏸ plan (73)
hl("PermissionAcceptEdits", { link = "Info" })      -- ⏵⏵ acceptEdits (147)
hl("PermissionDefault", { link = "Dim" })           -- ⏸ manual과 그 밖의 모드 (246)
hl("UsageHigh", { link = "Warn" })                  -- 문맥 80% 넘음, 한도 창 경고
hl("ResetSoon", { link = "Ok" })                    -- 한도가 풀릴 때까지 1시간 안 / 12시간 안 / 그 밖
hl("ResetMid", { link = "Warn" })
hl("ResetFar", { link = "Dim" })
hl("EffortLow", { link = "Dim" })                   -- effort low / medium / high / 그 위
hl("EffortMedium", { link = "HeaderText" })
hl("EffortHigh", { link = "Warn" })
hl("EffortMax", { link = "Ok" })
hl("HeaderSpecDiffers", { link = "Warn" })          -- 에이전트가 받아들였지만 spec과 다르게 알린 모델·effort (경고 표시와 알린 값)
hl("HeaderSpecPending", { link = "Info" })          -- spec이 턴 끝에 바뀐다
hl("SearchWrap", { link = "Warn", bold = true })    -- 찾기가 끝에서 돌았다 (W)
hl("HeaderButton", { link = "Dim" })                -- 트리 켜기 버튼 (닫혀 있을 때)
hl("HeaderButtonOn", { link = "Accent" })           -- 열려 있을 때
hl("HeaderStateIdle", { link = "StateIdle", bold = true }) -- 세션 상태 (굵게)
hl("HeaderStateRunning", { link = "StateRunning", bold = true })
hl("HeaderStateWaiting", { link = "StateWaiting", bold = true })
hl("HeaderStateExited", { link = "StateExited", bold = true })
-- 진행 줄·작업 줄
hl("AgentBusy", { link = "Warn" })                  -- 작업 줄·sub 줄의 머리
hl("AgentVerb", { link = "AgentBusy" })             -- 도는 글리프와 상태 말 ✻ Thinking… (terminal 테마는 174)
hl("AgentDetail", { link = "Dim" })                 -- 괄호 (9s · ↓ 1.2k tokens), 도는 도구, 키 안내, 구분점 (246)
hl("AgentWaiting", { link = "Attention", bold = true }) -- 답 대기, 다른 세션 답 대기
hl("AgentMode", { link = "Accent", bold = true })   -- 입력창이 숨었을 때 보이는 모드

model.setup(P.str.width, P.str.truncate, P.str.graphemes)

-- ── git 브랜치 (폴더마다: 글 = 브랜치(고친 것이 있으면 *), false = 저장소가 아니다) ──
-- 띄운 환경의 저장소 변수는 물려주지 않는다 (있으면 모든 폴더가 그 저장소로 읽힌다). 잠금을 잡지 않게 --no-optional-locks
local GIT_ENV = {
  GIT_DIR = false, GIT_WORK_TREE = false, GIT_INDEX_FILE = false, GIT_COMMON_DIR = false, GIT_OBJECT_DIRECTORY = false,
  GIT_ALTERNATE_OBJECT_DIRECTORIES = false, GIT_NAMESPACE = false, GIT_PREFIX = false,
}
local GIT_TIMEOUT = 3000
local GIT_EVERY = 60 -- 초 (사용자 Claude Code 상태줄의 refreshInterval 60과 같다)
local branch, busy, again = {}, {}, {}
local git_at = nil
-- 읽은 브랜치 (폴더 → 글 | false): 다른 플러그인·시험이 읽는다
M.branch = branch

local render

local function git(cwd, args, cb)
  local argv = { "git", "-C", cwd, "--no-optional-locks" }
  for _, a in ipairs(args) do argv[#argv + 1] = a end
  return pcall(P.system, argv, { env = GIT_ENV, timeout = GIT_TIMEOUT }, cb)
end

-- 지금 세션 폴더의 브랜치를 뒤에서 읽는다. 같은 폴더를 읽는 중이면 끝난 뒤 한 번 더 (턴 끝에 고친 것을 놓치지 않게)
local function read_branch(cwd)
  if cwd == nil or cwd == "" then return end
  if busy[cwd] then
    again[cwd] = true
    return
  end
  busy[cwd] = true
  git_at = os.time()
  local function done(v)
    busy[cwd] = nil
    branch[cwd] = v
    if render then render() end
    if again[cwd] then
      again[cwd] = nil
      read_branch(cwd)
    end
  end
  local ok = git(cwd, { "status", "--porcelain=v2", "--branch" }, function(r)
    if r.code ~= 0 then return done(false) end
    local head, dirty = nil, false
    for line in r.stdout:gmatch("[^\n]+") do
      local h = line:match("^# branch%.head (.+)$")
      if h then
        head = h
      elseif line:sub(1, 1) ~= "#" then
        dirty = true -- 고친 것 (추적하지 않는 파일도)
      end
    end
    if not head then return done(false) end
    local function name(n) done(dirty and (n .. "*") or n) end
    if head ~= "(detached)" then return name(head) end
    -- 떨어진 HEAD면 짧은 커밋
    local ok2 = git(cwd, { "rev-parse", "--short", "HEAD" }, function(r2)
      local sha = (r2.stdout or ""):gsub("%s+$", "")
      if r2.code == 0 and sha ~= "" then name(sha) else done(false) end
    end)
    if not ok2 then done(false) end
  end)
  -- git이 없다
  if not ok then
    busy[cwd] = nil
    branch[cwd] = false
  end
end

-- ── 창 ──
local wins = {}
local bufs = {}
local shown = {}   -- 창마다 지난 줄 (같으면 다시 넣지 않는다)
local hidden = {}  -- 창마다 숨겼나

local function open(name)
  bufs[name] = P.buf.create()
  wins[name] = P.win.open(bufs[name], { name = name, focusable = false, cursor = "none", cursorline = false })
end

for _, name in ipairs({ "header", "progress", "tasks", "footer" }) do open(name) end

local function width_of(name)
  local ok, v = pcall(P.win.get_view, wins[name])
  if ok and v and v.width and v.width > 0 then return v.width end
  return nil
end

local function same(a, b)
  if a == nil or b == nil then return a == b end
  if #a ~= #b then return false end
  for i = 1, #a do
    local x, y = a[i], b[i]
    if #x ~= #y then return false end
    for k = 1, #x do
      local p, q = x[k], y[k]
      if type(p) ~= type(q) then return false end
      if type(p) == "table" then
        if p[1] ~= q[1] or p[2] ~= q[2] or p.click ~= q.click or (p.anim == nil) ~= (q.anim == nil) then return false end
      elseif p ~= q then
        return false
      end
    end
  end
  return true
end

-- 줄을 넣는다 (없으면 숨긴다: 그 창 자리가 없어진다)
local function put(name, lines, hide_empty)
  local empty = lines == nil or #lines == 0
  local want_hidden = hide_empty and empty
  if hidden[name] ~= want_hidden then
    hidden[name] = want_hidden
    P.win.hide(wins[name], want_hidden)
  end
  lines = lines or {}
  if not same(shown[name], lines) then
    shown[name] = lines
    P.buf.set_lines(bufs[name], lines)
  end
end

-- 지금 세션 정보 (sessions()의 줄)
local function current(sessions, id)
  for _, i in ipairs(sessions) do
    if i.session_id == id then return i end
  end
  return nil
end

local function context(st)
  local s = P.status()
  if not s then return nil end
  local sessions = P.sessions() or {}
  local b = branch[s.cwd]
  local lookup = P.keymap.lookup
  return {
    state = st,
    status = s,
    -- 에이전트가 알린 모델 목록 (spec 모델로 돌고 있나를 맞댄다)
    models = P.models() or {},
    usage = P.usage() or {},
    sessions = sessions,
    search = st.search,
    me = current(sessions, s.session_id),
    branch = type(b) == "string" and b or nil,
    hints = P.keymap.hints(),
    text = TEXT,
    icons = {
      waiting = P.icons.get("AgentWaiting", "◆"),
      background = P.icons.get("Background", "↻"),
      subs = P.icons.get("Subs", "⇉"),
      forked = P.icons.get("Forked", "⑂"),
      adopted = P.icons.get("Adopted", "⤷"),
    },
    keys = {
      answer = lookup("ask.focus"),
      stop = lookup("agent.cancel"),
      go_waiting = lookup("session.next_waiting"),
      tasks = lookup("tasks.jump"),
      subs = lookup("subs.jump"),
      quit = lookup("quit"),
    },
  }
end

-- 입력창 제목: 바뀌었을 때만 엔진 창의 제목을 바꾼다 (옵션 input_title = false면 정하지 않는다)
local input_title = nil
local function put_input_title(st)
  if P.opt.input_title == false then
    input_title = nil
    return
  end
  -- 입력창이 보내는 세션의 이름을 제목에: 보이는 window가 하나이고 그 세션을 보일 때만 빼고 (나눴으면 같은 세션 둘·canvas가 곁에
  -- 있어도, canvas만 보여도). 세션이 없는 탭(welcome)은 보내면 새 세션을 열어 "새 세션"이고, welcome window 하나만 보이면 뺀다
  local tab = nil
  for _, t in ipairs(P.tabs() or {}) do
    if t.current then tab = t end
  end
  local session = nil
  if tab then
    local shown = {}
    for _, w in ipairs(tab.windows or {}) do
      if w.shown ~= false then shown[#shown + 1] = w end
    end
    local alone = false
    if #shown == 1 then
      if tab.session_id == nil then
        alone = shown[1].kind == "welcome"
      else
        alone = shown[1].session == tab.session_id
      end
    end
    if not alone then
      if tab.session_id == nil then
        session = TEXT.input_new
      else
        for _, b in ipairs(tab.buffers or {}) do
          if b.kind == "session" and b.id == tab.session_id then session = b.name end
        end
        session = session or tab.session_id:sub(1, 8)
      end
    end
  end
  local t = model.input_title(st, TEXT, session)
  if t ~= input_title then
    input_title = t
    P.win.set_config("input", { title = t })
  end
end

-- 찾기 줄이 떠 있으면 머리줄 자리에 그리고 맡는다 (엔진은 맡은 창이 보이면 그리지 않고 이 창이 놓은 터미널 커서를 쓴다: 한글 조합 자리)
local cursor_set = false
local function put_header(c, hw)
  local cl = P.cmdline()
  if cl then
    local line, col = model.cmdline(cl, hw, TEXT)
    put("header", { line })
    P.win.set_term_cursor(wins.header, 0, col)
    cursor_set = true
    P.cmdline.claim(cl.rev, wins.header)
    return
  end
  if cursor_set then
    P.win.set_term_cursor(wins.header, nil)
    cursor_set = false
  end
  put("header", { model.header(c, hw, os.time(), M.buttons()) })
end

render = function()
  local st = P.state() or {}
  put_input_title(st)
  local c = context(st)
  if not c then return end
  local hw = width_of("header")
  if hw then put_header(c, hw) end
  local p = model.progress(c)
  put("progress", p and { p } or nil, true)
  local tw = width_of("tasks") or hw
  if tw then
    local lines = {}
    local bg = model.background(c, tw)
    if bg then lines[#lines + 1] = bg end
    local subs = model.subs(c, tw)
    if subs then lines[#lines + 1] = subs end
    put("tasks", lines)
  end
  local fw = width_of("footer") or hw
  if P.opt.hintline == false then
    put("footer", nil, true)
  elseif fw then
    local text, h = model.footer(c, fw)
    put("footer", { { { text, h } } })
  end
end

M.render = function() render() end

-- 머리줄 끝 버튼: 세션 트리(왼쪽). 그 플러그인이 읽혔을 때만, 열려 있으면 다른 색. 누르면 그 동작 (키와 같다)
function M.buttons()
  if P.opt.header_buttons == false then return nil end
  local b = {}
  if package.loaded["porchr_code.tree"] then
    b.left = { P.icons.get("ButtonTree", "◧") .. " ", P.win.get("tree") and "HeaderButtonOn" or "HeaderButton", click = "tree.toggle" }
  end
  return b
end

-- ── 이벤트 ──
local cwd_read = nil
local function follow_cwd()
  local s = P.status()
  if s and s.cwd ~= cwd_read then
    cwd_read = s.cwd
    read_branch(s.cwd)
  end
end

for _, kind in ipairs({ "resize", "status", "usage", "search", "sessions", "focus", "mode", "keys", "cmdline", "tabs" }) do
  P.on_ui(kind, function() render() end)
end
P.on_ui("session", function()
  -- 세션을 바꾸면 그 폴더를 다시 읽는다 (같은 폴더여도)
  local s = P.status()
  if s then
    cwd_read = s.cwd
    read_branch(s.cwd)
  end
  render()
end)
-- 창이 열리고 닫히고 크기가 바뀌었다: 이 플러그인의 창, 엔진 창(입력창을 끄면 진행 줄이 모드를 보인다), 트리(버튼 색)
P.on_ui("win", function() render() end)
-- 에이전트가 커밋·브랜치를 바꿨을 수 있다 (지금 세션의 턴 끝)
P.on("turn_ended", function()
  local s = P.status()
  if s then read_branch(s.cwd) end
end)
-- 1초마다: 한도의 남은 시간(분 단위)이 바뀌면 다시 그린다, 1분마다 브랜치를 다시 읽는다
P.timer.start(1000, function()
  follow_cwd()
  local s = P.status()
  if s and git_at and os.time() - git_at >= GIT_EVERY then read_branch(s.cwd) end
  render()
end, { rep = true })

return M
