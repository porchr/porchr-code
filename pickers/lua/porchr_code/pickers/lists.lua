-- porchr-code pickers: 목록 창들 (플러그인 API 3). 동작 이름은 옮기기 전 엔진 동작 그대로 등록한다 (조작 플러그인·사용자 init.lua가 기댄다):
-- - keymap.list: 모든 키 (엔진이 모은 키맵 목록, porchr.keymap.list())
-- - keymap.window: 지금 창에만 쓰는 키 (porchr.keymap.list({ win }), 맨 끝에 모든 키 보기 키)
-- - notify.history: 지난 알림 (porchr.notify.history(), 새것부터)
-- - theme.pick: 테마 고르기 (커서 줄의 테마를 바로 입혀 보고, Esc 되돌리기·Enter 정하기)
-- - flow.view: 흐름 보기 (지금 세션이 든 흐름의 단계 줄, Enter 그 단계 세션·Ctrl+G 보고 파일을 $EDITOR로·Ctrl+E 흐름 끝내기/다시 열기·
--   커서 줄 보고 미리 보기). 끝난 흐름은 제목과 마지막 단계 줄에 끝 표시
-- - session.info: 세션 정보 (거르기 없이 j k gg G q, Enter 값 복사, y id 복사, r 이름 바꾸기). 토큰 줄: porchr에서 돈 턴의 모델마다 토큰·정가
--   어림 비용 (Claude Code /usage 모양), main이면 sub 합 한 줄. 대화 압축 줄: 이 porchr 세션에서 대화가 압축된 횟수. 상태 줄에 도는 백그라운드
--   작업 수
-- - usage.view: 구독 사용량 (거르기 없이, 열 때 코어에 다시 묻고 바뀌면 다시 그린다)
-- 창은 porchr.ui.select (이 묶음의 select.lua, 다른 플러그인이 덮을 수 있다). 무엇이 있나는 엔진이 읽어 주고 글은 여기서 정한다
local P = porchr
local W = P.str.width

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end
local function F(fmt, ...) return string.format(fmt, ...) end

local TEXT = {
  no_select = L("고르기 창(porchr.ui.select)이 없다: 화면 묶음 pickers가 놓는다", "No picker (porchr.ui.select): the pickers screen plugin sets it"),
  keymap_title = L(" 키맵 (%d개) ", " Keymap (%d) "),
  keymap_title_leader = L(" 키맵 (%d개) · <leader> = %s ", " Keymap (%d) · <leader> = %s "),
  keymap_empty = L("맞는 키가 없다", "No matching keys"),
  window_keys_title = L(" %s 키 ", " %s keys "),
  window_keys_empty = L("이 창에만 쓰는 키가 없다", "No keys just for this window"),
  all_keys = L("모든 키 보기", "Show all keys"),
  history_title = L(" 지난 알림 (%d개) ", " Notifications (%d) "),
  history_empty = L("지난 알림이 없다", "No notifications yet"),
  age_secs = L("%d초 전", "%ds ago"),
  age_mins = L("%d분 전", "%dm ago"),
  age_hours = L("%d시간 전", "%dh ago"),
  level = { debug = L("기록", "Log"), info = L("정보", "Info"), warn = L("주의", "Warning"), error = L("오류", "Error") },
  theme_title = L(" 테마 고르기 (%d개) ", " Pick a theme (%d) "),
  theme_empty = L("맞는 테마가 없다", "No matching themes"),
  theme_hint = L("↑↓ 미리 보기 · Enter 정하기 · Esc 되돌리기 · 글자로 거르기", "↑↓ preview · Enter choose · Esc revert · type to filter"),
  theme_dark = L("어두운 바탕", "Dark background"),
  theme_light = L("밝은 바탕", "Light background"),
  theme_current = L("%s · 지금 테마", "%s · current theme"),
  theme_picked = L("테마 %s. 이 창을 닫을 때까지 간다. 늘 쓰려면 설정 파일에 [ui] theme = \"%s\"",
    "Theme %s until this window closes. To keep it, put [ui] theme = \"%s\" in the config file"),
  flow_title = L(" 흐름 · %s · 단계 %d개 ", " Flow · %s · %d steps "),
  flow_title_ended = L(" 흐름 · %s · 단계 %d개 · 끝남 ", " Flow · %s · %d steps · ended "),
  flow_empty = L("맞는 단계가 없다", "No matching steps"),
  flow_hint = L("Enter 그 단계 세션 · Ctrl+G 보고를 $EDITOR로 · Ctrl+E 흐름 끝내기 · Esc 닫기", "Enter go to that step · Ctrl+G report in $EDITOR · Ctrl+E end the flow · Esc close"),
  flow_hint_ended = L("Enter 그 단계 세션 · Ctrl+G 보고를 $EDITOR로 · Ctrl+E 흐름 다시 열기 · Esc 닫기", "Enter go to that step · Ctrl+G report in $EDITOR · Ctrl+E reopen the flow · Esc close"),
  flow_ended = L("흐름 끝", "flow ended"),
  flow_awaiting = L("승인 기다림", "awaiting approval"),
  flow_approved = L("승인함, 턴이 끝나면 넘긴다", "approved, hands off when the turn ends"),
  flow_done = L("넘김", "handed off"),
  flow_edited = L("고침", "edited"),
  flow_by_user = L("사용자가 넘김", "by the user"),
  flow_current = L("진행 중", "in progress"),
  flow_session = L("세션 %s \"%s\"", "session %s \"%s\""),
  flow_session_gone = L("세션 %s (지움)", "session %s (deleted)"),
  flow_report_unreadable = L("(보고 %s를 읽지 못했다: %s)", "(couldn't read the report %s: %s)"),
  flow_no_report = L("(아직 보고가 없다: 이 단계는 넘기지 않았다)", "(no report yet: this step has not handed off)"),
  flow_no_flow = L("이 세션은 흐름의 단계가 아니다. 넘기면 흐름이 생긴다%s", "This session is not a step of a flow. Handing off starts one%s"),
  flow_hint_handoff = L("넘기기", "hand off"),
  flow_step_gone = L("그 단계의 세션(%s)이 없다 (지웠다)", "The session of that step (%s) is gone (deleted)"),
  info_title = L(" 세션 정보 · %s ", " Session · %s "),
  info_hint = L("Enter 값 복사 · y id 복사 · r 이름 바꾸기 · j k · q 닫기", "Enter copy value · y copy id · r rename · j k · q close"),
  no_sessions = L("세션이 없다", "No sessions"),
  source = { user = L("사용자가 정함", "set by user"), agent = L("에이전트 제목", "agent title"), prompt = L("첫 질문", "first prompt"), unknown = L("출처 모름", "unknown source") },
  none = L("(아직 모름)", "(not known yet)"),
  name = L("이름", "Name"),
  name_none = L("(없음: 첫 질문을 보내면 claude가 세션 제목을 짓는다)", "(none: claude names the session after the first prompt)"),
  name_none_other = L("(없음)", "(none)"),
  porchr_id = L("porchr 세션 id", "porchr session id"),
  agent_id = L("%s 세션 id", "%s session id"),
  agent_id_fork = L("첫 질문 때 %s (fork: 앞 대화를 이어받아 뜬다)", "%s at the first prompt (forked: the conversation before comes along)"),
  agent_id_unknown = L("(아직 모른다: 첫 턴이 끝나면 보인다)", "(not known yet: shown after the first turn ends)"),
  agent_id_not_started = L("(아직 띄우지 않았다)", "(not started yet)"),
  forked_from = L("fork한 앞 세션", "Forked from"),
  forked_to = L("fork해 간 세션", "Forked to"),
  adopted_from = L("이어받은 %s 세션", "Adopted %s session"),
  adopted_fork_from = L("fork로 이어받은 %s 세션", "Fork-adopted %s session"),
  folder = L("폴더", "Folder"),
  kind = L("종류", "Kind"),
  kind_main = "main",
  kind_sub = "sub (main %s %s)",
  flow = L("흐름 단계", "Flow step"),
  flow_value = L("%s (흐름 %s)", "%s (flow %s)"),
  created = L("만든 때", "Created"),
  state = L("상태", "State"),
  model = L("모델 · effort", "Model · effort"),
  -- 세션 spec (porchr가 넘기는 모델·effort와 정한 곳)
  spec = L("spec", "Spec"),
  spec_origin = { session = L("세션", "session"), config = L("설정 파일", "config file"), agent_pick = L("에이전트가 고름", "picked by the agent") },
  spec_pending = L("턴 끝에 바뀜", "changes when the turn ends"),
  spec_differs = L("알린 값과 다름", "reported otherwise"),
  permission_mode = L("권한 모드", "Permission mode"),
  mode_cli = L("(CLI 자기 설정)", "(the CLI's own setting)"),
  login = L("로그인", "Login"),
  login_subscription = L("구독", "subscription"),
  dir = L("세션 폴더 (원본 raw.jsonl)", "Session folder (raw.jsonl)"),
  copied = L("복사했다 (%s): %s", "Copied (%s): %s"),
  copied_register = L("레지스터에 복사했다 (%s, 시스템 클립보드는 꺼져 있다): %s", "Copied to the register (%s, the system clipboard is off): %s"),
  nothing_to_copy = L("복사할 값이 없다 (%s)", "Nothing to copy (%s)"),
  peer_waiting = L("답 대기 %d", "waiting for you %d"),
  peer_running = L("도는 중", "running"),
  peer_idle = L("쉼", "idle"),
  peer_exited = L("끝남", "exited"),
  peer_queued = L("우편함 %d", "inbox %d"),
  peer_background = L("백그라운드 작업 %d", "background tasks %d"),
  compactions = L("대화 압축", "Compactions"),
  compactions_value = L("%d번 (/compact·자동 압축, 이 porchr 세션에서)", "%d (/compact and auto-compact, in this porchr session)"),
  usage_title = L("구독 사용량", "Subscription usage"),
  usage_hint = L("j k · q 닫기", "j k · q close"),
  usage_five_hour = L("5시간", "5-hour"),
  usage_seven_day = L("7일", "7-day"),
  usage_resets_in = L("%s 뒤 풀림 (%s)", "resets in %s (%s)"),
  usage_reset_passed = L("풀리는 때가 지났다 (%s)", "reset time passed (%s)"),
  usage_overage = L("추가 사용량", "Extra usage"),
  usage_using_overage = L("쓰는 중", "in use"),
  usage_received = L("받은 때", "Received"),
  usage_received_value = L("%s (%s 전)", "%s (%s ago)"),
  usage_received_just_now = L("%s (방금)", "%s (just now)"),
  usage_from_session = L("알린 세션", "From session"),
  usage_this_session_only = L("이 세션 값만 (코어가 사용량을 모으지 않는다)", "this session only (the core does not collect usage)"),
  usage_empty = L("아직 받은 사용량이 없다 (에이전트가 API를 한 번 부르면 온다)", "No usage yet (it arrives after the agent calls its API once)"),
  tokens = L("토큰", "Tokens"),
  tokens_none = L("(아직 센 턴이 없다)", "(no turns counted yet)"),
  tokens_turns = L("턴 %d", "%d turns"),
  tokens_turn = L("턴 %d", "%d turn"),
  tokens_cost = L("어림 %s (정가 기준)", "est. %s (list price)"),
  tokens_main_loop_only = L("서브에이전트 빠짐", "subagents missing"),
  tokens_line = L("입력 %s, 출력 %s, 캐시 읽기 %s, 캐시 쓰기 %s", "%s input, %s output, %s cache read, %s cache write"),
  tokens_subs = L("sub %d개 합", "%d subs total"),
  tokens_sub = L("sub %d개 합", "%d sub total"),
  usage_unsupported = L("이 코어는 usage.get을 모른다 (새 판으로 코어를 다시 띄운다)", "This core does not know usage.get (restart the core with the new version)"),
}

local M = { text = TEXT }

local function notify(msg, level) P.notify(msg, level or "info") end

-- 고르기 창을 연다 (porchr.ui.select는 부를 때 찾는다: 뒤에 읽은 플러그인이 덮었으면 그것)
local function select(items, opts, on_choice)
  local f = P.ui and P.ui.select
  if type(f) ~= "function" then return notify(TEXT.no_select, "warn") end
  return f(items, opts, on_choice or function() end)
end
M.select = select

local function short(id) return (id or ""):sub(1, 8) end

local function sessions_by_id()
  local out = {}
  for _, s in ipairs(P.sessions() or {}) do out[s.session_id] = s end
  return out
end

local function label(s) return s.title or short(s.session_id) end

local function home_short(path)
  local home = (os.getenv("HOME") or ""):gsub("/+$", "")
  if home ~= "" and (path == home or path:sub(1, #home + 1) == home .. "/") then return "~" .. path:sub(#home + 1) end
  return path
end

local function local_time(ms) return os.date("%m-%d %H:%M", math.floor(ms / 1000)) end

-- 엔진의 truncate와 같다 (흐름 보기의 긴 세션 이름)
local function trunc(s, w)
  s = (s or ""):gsub("\n", " ")
  if W(s) <= w then return s end
  return P.str.truncate(s, w, "…")
end

-- ── 키맵 목록·창 도움말 ──
P.action.register("keymap.list", function()
  local k = P.keymap.list()
  local items = k.items or {}
  local title = k.leader and F(TEXT.keymap_title_leader, #items, k.leader) or F(TEXT.keymap_title, #items)
  select(items, { prompt = title, empty = TEXT.keymap_empty, format_item = function(it) return { it.place, it.keys, it.desc } end })
end, { desc = L("모든 키", "All keys") })

P.action.register("keymap.window", function()
  local st = P.state() or {}
  local w = P.keymap.list({ win = st.focus })
  local items = {}
  for _, it in ipairs(w.items or {}) do items[#items + 1] = { it.keys, it.desc } end
  -- 맨 끝에 모든 키 보기. 트리는 뺀다 (porchr-ui·플러그인과 따로 서는 도구로 보고 바깥 키를 보이지 않는다)
  local all = P.keymap.lookup("keymap.list")
  if #items > 0 and st.focus ~= "tree" and all then items[#items + 1] = { all, TEXT.all_keys } end
  select(items, { prompt = F(TEXT.window_keys_title, w.label or st.focus or ""), empty = TEXT.window_keys_empty })
end, { desc = L("이 창의 키", "Keys of this window") })

-- ── 지난 알림 ──
local function age(ms)
  local s = math.floor((ms or 0) / 1000)
  if s < 60 then return F(TEXT.age_secs, s) end
  if s < 3600 then return F(TEXT.age_mins, s // 60) end
  return F(TEXT.age_hours, s // 3600)
end

P.action.register("notify.history", function()
  local h = P.notify.history() or {}
  local items = {}
  for i = #h, 1, -1 do items[#items + 1] = h[i] end
  select(items, {
    prompt = F(TEXT.history_title, #h),
    empty = TEXT.history_empty,
    format_item = function(n) return { age(n.age_ms), TEXT.level[n.level] or n.level, n.msg } end,
  })
end, { desc = L("지난 알림", "Past notifications") })

-- ── 테마 고르기 ──
P.action.register("theme.pick", function()
  local list = P.theme.list() or {}
  local now = (P.state() or {}).theme
  local start = 1
  for i, e in ipairs(list) do
    if e.name == now then start = i end
  end
  local function desc(e)
    local d = e.desc
    if not d then
      if e.background == "dark" then d = TEXT.theme_dark
      elseif e.background == "light" then d = TEXT.theme_light
      else d = e.background or "" end
    end
    if e.name == now then d = (F(TEXT.theme_current, d):gsub("^ · ", "")) end
    return d
  end
  local function set(name)
    if name then pcall(P.theme.set, name) end
  end
  select(list, {
    prompt = F(TEXT.theme_title, #list),
    empty = TEXT.theme_empty,
    hint = TEXT.theme_hint,
    cursor = start,
    format_item = function(e) return { e.source, e.name, desc(e) } end,
    on_move = function(e) set(e.name) end,
  }, function(e)
    if not e then return set(now) end
    if e.name ~= now then
      set(e.name)
      notify(F(TEXT.theme_picked, e.name, e.name))
    end
  end)
end, { desc = L("테마 고르기 (이 창을 닫을 때까지)", "Pick a theme (until this window closes)") })

-- ── 흐름 보기 ──
local function circled(n)
  if n >= 1 and n <= 20 then return utf8.char(0x2460 + n - 1) end
  return n .. "."
end
local function badge(index, name) return circled(index) .. " " .. name end

-- 이 세션(또는 /clear 앞에 그 단계를 쓰던 세션)의 단계
local function step_of(flow, session)
  for _, s in ipairs(flow.steps or {}) do
    if s.session_id == session then return s end
    for _, e in ipairs(s.earlier_session_ids or {}) do
      if e == session then return s end
    end
  end
end

local function step_status(flow, st)
  local h = st.handoff
  if h then
    if h.state == "awaiting" then return TEXT.flow_awaiting end
    if h.state == "approved" then return TEXT.flow_approved end
    local v = { TEXT.flow_done }
    if h.edited then v[#v + 1] = TEXT.flow_edited end
    if h.by == "user" then v[#v + 1] = TEXT.flow_by_user end
    return table.concat(v, " · ")
  end
  local last = flow.steps[#flow.steps]
  if last and last.index == st.index then return flow.ended_ts and TEXT.flow_ended or TEXT.flow_current end
  return ""
end

-- 지금 세션이 든 흐름 (sub면 그 main이 든 흐름)
local function current_flow()
  local st = P.state() or {}
  local me = sessions_by_id()[st.session_id]
  local main = me and me.parent_session_id or st.session_id
  for _, f in ipairs(P.flows() or {}) do
    if step_of(f, main) then return f end
  end
end

local function flow_title(f) return F(f.ended_ts and TEXT.flow_title_ended or TEXT.flow_title, home_short(f.cwd), #f.steps) end
local function flow_hint(f) return f.ended_ts and TEXT.flow_hint_ended or TEXT.flow_hint end

local function flow_rows(f)
  local here = (P.state() or {}).session_id
  local mine = step_of(f, here)
  local by = sessions_by_id()
  local rows = {}
  for _, st in ipairs(f.steps) do
    local s = by[st.session_id]
    local who = s and F(TEXT.flow_session, short(st.session_id), trunc(label(s), 40)) or F(TEXT.flow_session_gone, short(st.session_id))
    local report
    if st.report_path then
      local text, why = P.flow.report(f.flow_id, st.index)
      report = text or F(TEXT.flow_report_unreadable, home_short(st.report_path), why or "")
    else
      report = TEXT.flow_no_report
    end
    rows[#rows + 1] = { step = st, cells = { (mine and mine.index == st.index) and "●" or "", badge(st.index, st.name), step_status(f, st), who }, report = report }
  end
  return rows
end

local flow_open -- { handle, flow_id }
P.action.register("flow.view", function()
  local f = current_flow()
  if not f then
    local k = P.keymap.lookup("flow.handoff")
    return notify(F(TEXT.flow_no_flow, k and (" (" .. k .. " " .. TEXT.flow_hint_handoff .. ")") or ""))
  end
  local rows = flow_rows(f)
  local mine = step_of(f, (P.state() or {}).session_id)
  local start = 1
  for i, r in ipairs(rows) do
    if mine and r.step.index == mine.index then start = i end
  end
  local edit = function(r)
    if r then P.action("flow.edit_report", { flow_id = f.flow_id, index = r.step.index }) end
  end
  -- 흐름 끝내기·다시 열기: 지금 흐름의 끝 표시를 보고 (바뀐 흐름은 on_ui("flows")가 다시 그린다)
  local toggle_end = function()
    local now = f
    for _, x in ipairs(P.flows() or {}) do
      if x.flow_id == f.flow_id then now = x end
    end
    P.action("flow.end", { flow_id = f.flow_id, reopen = now.ended_ts ~= nil })
  end
  local h = select(rows, {
    prompt = flow_title(f),
    empty = TEXT.flow_empty,
    hint = flow_hint(f),
    cursor = start,
    format_item = function(r) return r.cells end,
    detail = function(r) return r.report end,
    key = function(r) return r.step.session_id end,
    keys = { ["<C-g>"] = function(r) edit(r) end, ["<C-e>"] = function() toggle_end() end },
  }, function(r)
    flow_open = nil
    if not r then return end
    local id = r.step.session_id
    if id == (P.state() or {}).session_id then return end
    if not sessions_by_id()[id] then return notify(F(TEXT.flow_step_gone, short(id))) end
    P.action("session.switch", { id = id })
  end)
  flow_open = h and { handle = h, flow_id = f.flow_id } or nil
end, { desc = L("흐름 보기", "Flow view") })

-- 흐름이 바뀌면: 흐름 보기 창이 그 흐름이면 줄을 다시 만든다 (커서 줄은 그 단계 그대로), 흐름이 없어졌으면 닫는다
P.on_ui("flows", function()
  if not (flow_open and flow_open.handle.is_open()) then return end
  for _, f in ipairs(P.flows() or {}) do
    if f.flow_id == flow_open.flow_id then return flow_open.handle.update(flow_rows(f), { prompt = flow_title(f), hint = flow_hint(f) }) end
  end
  flow_open.handle.close()
  flow_open = nil
end)

-- ── 세션 정보 ──
local function peer_state(s)
  local out
  if (s.waiting or 0) > 0 then
    out = F(TEXT.peer_waiting, s.waiting)
  elseif s.state == "running" then
    out = TEXT.peer_running
  elseif s.state == "awaiting_permission" then
    out = F(TEXT.peer_waiting, 1)
  elseif s.state == "idle" then
    out = TEXT.peer_idle
  elseif s.state == "exited" then
    out = TEXT.peer_exited
  else
    out = tostring(s.state)
  end
  if (s.queued_messages or 0) > 0 then out = out .. " · " .. F(TEXT.peer_queued, s.queued_messages) end
  if (s.background_task_count or 0) > 0 then out = out .. " · " .. F(TEXT.peer_background, s.background_task_count) end
  return out
end

local function agent_title(a)
  a = a or ""
  return a:sub(1, 1):upper() .. a:sub(2)
end

local function with_name(id, name)
  if name and name ~= "" then return id .. " (" .. name .. ")" end
  return id
end

local function mode_name(m)
  if m == "default" then return "manual" end
  return m
end

-- 토큰 수: Claude Code /usage와 같은 모양 (1000 아래는 그대로, 넘으면 k·m·b에 소수 한 자리, 다섯은 올린다)
function M.token_count(n)
  n = math.floor(n or 0)
  if n < 1000 then return tostring(n) end
  local units = { { 1e3, "k" }, { 1e6, "m" }, { 1e9, "b" } }
  for k, u in ipairs(units) do
    -- %.1f는 소수 둘째 자리가 5인 수를 짝수 쪽으로 내리기도 한다 (1250 → 1.2): 열 배 해서 정수로 올린 뒤 쓴다
    local v = math.floor(n * 10 / u[1] + 0.5) / 10
    if v < 1000 or k == #units then return string.format("%.1f", v) .. u[2] end
  end
end

-- 어림 비용: Claude Code /usage와 같은 모양 ($0.5 넘으면 소수 둘째 자리, 아니면 넷째 자리)
function M.cost(c)
  if c > 0.5 then return string.format("$%.2f", math.floor(c * 100 + 0.5) / 100) end
  return string.format("$%.4f", c)
end

-- 모델 하나(또는 합)의 토큰 글: "입력 4, 출력 41, 캐시 읽기 28.6k, 캐시 쓰기 21.8k ($0.1807)" (비용을 모르면 괄호 없이)
local function tokens_text(m)
  local tc = M.token_count
  local out = string.format(TEXT.tokens_line, tc(m.input_tokens), tc(m.output_tokens), tc(m.cache_read_tokens), tc(m.cache_write_tokens))
  if m.cost_usd then out = out .. " (" .. M.cost(m.cost_usd) .. ")" end
  return out
end

-- 여러 모델을 더한다 (비용은 아는 것만, 하나도 모르면 nil)
local function sum_models(list)
  local t = { input_tokens = 0, output_tokens = 0, cache_read_tokens = 0, cache_write_tokens = 0 }
  for _, m in ipairs(list) do
    t.input_tokens = t.input_tokens + (m.input_tokens or 0)
    t.output_tokens = t.output_tokens + (m.output_tokens or 0)
    t.cache_read_tokens = t.cache_read_tokens + (m.cache_read_tokens or 0)
    t.cache_write_tokens = t.cache_write_tokens + (m.cache_write_tokens or 0)
    if m.cost_usd then t.cost_usd = (t.cost_usd or 0) + m.cost_usd end
  end
  return t
end

-- 토큰 줄: 머리 줄(턴 수·어림 비용 합·서브에이전트 빠짐), 모델마다 한 줄, main이면 sub 합 한 줄
local function token_rows(s, by, add)
  local t = s.tokens
  if not t or #(t.models or {}) == 0 then
    add(TEXT.tokens, TEXT.tokens_none, nil)
  else
    local parts = { string.format(t.turns == 1 and TEXT.tokens_turn or TEXT.tokens_turns, t.turns or 0) }
    local total = sum_models(t.models)
    if total.cost_usd then parts[#parts + 1] = string.format(TEXT.tokens_cost, M.cost(total.cost_usd)) end
    if t.main_loop_only then parts[#parts + 1] = TEXT.tokens_main_loop_only end
    local head = table.concat(parts, " · ")
    add(TEXT.tokens, head, head)
    for _, m in ipairs(t.models) do
      local v = tokens_text(m)
      add("  " .. (m.model or "?"), v, v)
    end
  end
  if s.parent_session_id then return end
  local subs, models, partial = 0, {}, false
  for _, o in pairs(by) do
    if o.parent_session_id == s.session_id then
      subs = subs + 1
      for _, m in ipairs((o.tokens or {}).models or {}) do models[#models + 1] = m end
      if (o.tokens or {}).main_loop_only then partial = true end
    end
  end
  if subs == 0 then return end
  local key = "  " .. string.format(subs == 1 and TEXT.tokens_sub or TEXT.tokens_subs, subs)
  if #models == 0 then return add(key, TEXT.tokens_none, nil) end
  local v = tokens_text(sum_models(models))
  if partial then v = v .. " · " .. TEXT.tokens_main_loop_only end
  add(key, v, v)
end

-- 줄마다 { 이름, 보이는 값, 복사할 값 | nil }
function M.info_rows(s, by, status, st)
  local rows = {}
  local function add(k, v, copy) rows[#rows + 1] = { k, v, copy } end
  if s.title then
    add(TEXT.name, s.title .. " (" .. (TEXT.source[s.title_source or "prompt"] or TEXT.source.unknown) .. ")", s.title)
  else
    -- 첫 질문 뒤에 제목을 짓게 하는 것은 Claude뿐이다
    add(TEXT.name, (s.agent or "claude") == "claude" and TEXT.name_none or TEXT.name_none_other, nil)
  end
  add(TEXT.porchr_id, s.session_id, s.session_id)
  local agent_id
  if s.agent_session_id then
    agent_id = { s.agent_session_id, s.agent_session_id }
  elseif s.forked_from then
    agent_id = { F(TEXT.agent_id_fork, s.session_id), nil }
  elseif s.started then
    agent_id = { TEXT.agent_id_unknown, nil }
  else
    agent_id = { TEXT.agent_id_not_started, nil }
  end
  add(F(TEXT.agent_id, s.agent), agent_id[1], agent_id[2])
  add(TEXT.folder, s.cwd, s.cwd)
  if s.parent_session_id then
    local m = by[s.parent_session_id]
    local v = F(TEXT.kind_sub, short(s.parent_session_id), m and label(m) or "")
    if not m then v = v:gsub("%s+$", "") end
    add(TEXT.kind, v, s.parent_session_id)
  else
    add(TEXT.kind, TEXT.kind_main, nil)
  end
  local a = s.adopted_from
  if a then
    add(F(a.fork and TEXT.adopted_fork_from or TEXT.adopted_from, agent_title(s.agent)), with_name(a.agent_session_id, a.title), a.agent_session_id)
  end
  if s.forked_from then
    local f = by[s.forked_from]
    add(TEXT.forked_from, with_name(s.forked_from, f and f.title), s.forked_from)
  end
  for _, to in ipairs(s.forked_to or {}) do
    local t = by[to]
    add(TEXT.forked_to, with_name(to, t and t.title), to)
  end
  local fs = s.flow_step
  if type(fs) == "table" and fs.index then
    add(TEXT.flow, F(TEXT.flow_value, badge(fs.index, fs.name or ""), short(fs.flow_id)), fs.flow_id)
  end
  local created = local_time(s.created_ts or 0)
  add(TEXT.created, created, created)
  local state = peer_state(s)
  add(TEXT.state, state, state)
  local model, effort = status.model, status.effort
  if model and effort then
    add(TEXT.model, model .. " · " .. effort, model)
  elseif model then
    add(TEXT.model, model, model)
  else
    add(TEXT.model, TEXT.none, nil)
  end
  -- 세션 spec: porchr가 넘기는 모델·effort와 정한 곳 (머리줄은 값만 보인다)
  local sp = status.spec
  if sp and (sp.model or sp.effort) then
    local function origin(o) return o and (TEXT.spec_origin[o] or o) or "-" end
    local bits = {}
    if sp.model then bits[#bits + 1] = (sp.model_name or sp.model) .. " (" .. origin(sp.model_origin) .. ")" end
    if sp.effort then bits[#bits + 1] = "effort " .. sp.effort .. " (" .. origin(sp.effort_origin) .. ")" end
    if sp.pending then bits[#bits + 1] = TEXT.spec_pending end
    if sp.model_differs or sp.effort_differs then bits[#bits + 1] = TEXT.spec_differs end
    add(TEXT.spec, table.concat(bits, " · "), sp.model or sp.effort)
  end
  token_rows(s, by, add)
  -- 대화 맥락이 압축된 횟수 (사용자의 /compact와 자동 압축, 이 porchr 세션에서: 이어받은 앞 대화의 것은 들지 않는다. 옛 코어는 0)
  local c = s.compactions or 0
  add(TEXT.compactions, F(TEXT.compactions_value, c), tostring(c))
  local mode = status.permission_mode or status.requested_mode or s.permission_mode
  if mode then
    add(TEXT.permission_mode, mode_name(mode), mode_name(mode))
  else
    add(TEXT.permission_mode, TEXT.mode_cli, nil)
  end
  local login = st.login
  if login == "subscription" then
    add(TEXT.login, TEXT.login_subscription, "subscription")
  elseif login then
    add(TEXT.login, login, login)
  else
    add(TEXT.login, TEXT.none, nil)
  end
  if st.sessions_dir then
    local d = st.sessions_dir:gsub("/+$", "") .. "/" .. s.session_id
    add(TEXT.dir, d, d)
  end
  return rows
end

P.action.register("session.info", function()
  local st = P.state() or {}
  local by = sessions_by_id()
  local s = by[st.session_id]
  if not s then return notify(TEXT.no_sessions) end
  local rows = M.info_rows(s, by, P.status() or {}, st)
  -- 앞 칸은 24칸까지. 28칸이면 다 들어가는 이름이 있을 때만 28칸까지 (fork로 이어받은 Claude 세션: 27칸)
  local col_max = 24
  for _, r in ipairs(rows) do
    local w = W(r[1])
    if w >= 25 and w <= 28 then col_max = 28 end
  end
  local id = s.session_id
  local yank = function(_, _, h)
    h.close()
    P.action("session.yank")
  end
  local rename = function(_, _, h)
    h.close()
    P.action("session.rename", { id = id })
  end
  select(rows, {
    prompt = F(TEXT.info_title, label(s)),
    filter = false,
    hint = TEXT.info_hint,
    empty = "",
    col_max = col_max,
    format_item = function(r) return { r[1], r[2] } end,
    keys = { y = yank, ["ㅛ"] = yank, r = rename, ["ㄱ"] = rename },
  }, function(r)
    if not r then return end
    local what, text = r[1], r[3]
    if not text then return notify(F(TEXT.nothing_to_copy, what)) end
    if (P.state() or {}).clipboard then
      notify(F(TEXT.copied, what, text))
    else
      notify(F(TEXT.copied_register, what, text))
    end
    P.register.set(text)
  end)
end, { desc = L("세션 정보", "Session info") })

-- ── 구독 사용량 ──
local function countdown(resets_at, now)
  local left = (resets_at or 0) - now
  if left <= 0 then return nil end
  local d, h, m = left // 86400, (left % 86400) // 3600, (left % 3600) // 60
  if d > 0 and h == 0 then return d .. "d" end
  if d > 0 then return d .. "d" .. h .. "h" end
  if h > 0 and m == 0 then return h .. "h" end
  if h > 0 then return h .. "h" .. m .. "m" end
  return m .. "m"
end

M.countdown = countdown

local function window_label(name)
  if name == "five_hour" then return TEXT.usage_five_hour end
  if name == "seven_day" then return TEXT.usage_seven_day end
  return name
end

local agent_label = require("porchr_code.pickers.common").agent_label

-- 줄마다 { 이름, 값 }: 에이전트마다 머리 줄, 창마다 한 줄, 추가 사용량, 받은 때, 알린 세션
function M.usage_rows(usage, own, by, now)
  local rows = {}
  local agents = {}
  for name, u in pairs(usage or {}) do agents[#agents + 1] = { name = name, u = u, from = true } end
  table.sort(agents, function(a, b) return a.name < b.name end)
  if #agents == 0 and own then agents[1] = { name = own.agent, u = own.limits, from = false } end
  for _, a in ipairs(agents) do
    local u = a.u
    rows[#rows + 1] = { agent_label(a.name), "" }
    for _, w in ipairs(u.windows or {}) do
      local pct = w.utilization and F("%.0f%%", w.utilization * 100) or "?"
      local v = { pct }
      if w.resets_at then
        local left = countdown(w.resets_at, now)
        v[#v + 1] = left and F(TEXT.usage_resets_in, left, local_time(w.resets_at * 1000)) or F(TEXT.usage_reset_passed, local_time(w.resets_at * 1000))
      end
      if w.status then v[#v + 1] = w.status end
      rows[#rows + 1] = { "  " .. window_label(w.name), table.concat(v, " · ") }
    end
    if u.overage_status ~= nil or u.using_overage ~= nil then
      local v = {}
      if u.overage_status then v[#v + 1] = u.overage_status end
      if u.overage_disabled_reason then v[#v + 1] = "(" .. u.overage_disabled_reason .. ")" end
      if u.using_overage == true then v[#v + 1] = TEXT.usage_using_overage end
      rows[#rows + 1] = { "  " .. TEXT.usage_overage, table.concat(v, " ") }
    end
    if a.from then
      local at = local_time(math.floor((u.ts or 0) / 1000) * 1000)
      local ago = countdown(now + math.max(now - math.floor((u.ts or 0) / 1000), 0), now)
      local received = (ago and ago ~= "0m") and F(TEXT.usage_received_value, at, ago) or F(TEXT.usage_received_just_now, at)
      rows[#rows + 1] = { "  " .. TEXT.usage_received, received }
      local s = by[u.session_id]
      rows[#rows + 1] = { "  " .. TEXT.usage_from_session, (s and label(s) or short(u.session_id)) .. " (" .. short(u.session_id) .. ")" }
    else
      rows[#rows + 1] = { "  " .. TEXT.usage_received, TEXT.usage_this_session_only }
    end
  end
  return rows
end

local function usage_now()
  local st = P.state() or {}
  local by = sessions_by_id()
  local status = P.status() or {}
  local me = by[st.session_id]
  local own = status.rate_limit and { agent = (me and me.agent) or "claude", limits = status.rate_limit } or nil
  return M.usage_rows(P.usage() or {}, own, by, os.time()), st.usage_unsupported and TEXT.usage_unsupported or TEXT.usage_empty
end

local usage_open
P.action.register("usage.view", function()
  local rows, empty = usage_now()
  usage_open = select(rows, { prompt = TEXT.usage_title, filter = false, hint = TEXT.usage_hint, empty = empty, format_item = function(r) return r end },
    function() usage_open = nil end)
  -- 받은 때를 새로 (같은 값이면 알림이 오지 않는다)
  P.action("usage.refresh")
end, { desc = L("구독 사용량", "Subscription usage") })

-- 사용량이 바뀌었다: 사용량 창이 떠 있으면 다시 그린다 (커서는 그대로)
P.on_ui("usage", function()
  if not (usage_open and usage_open.is_open()) then return end
  local rows, empty = usage_now()
  usage_open.update(rows, { empty = empty })
end)

return M
