-- porchr-code pickers: 세션의 모델·effort·권한 모드 창 "session_spec" (동작 session.spec, 플러그인 API 3)
--
-- porchr가 띄우는 에이전트 CLI에 넘기는 모델·effort·권한 모드(세션 spec)를 고른다. 입력창 `/model [값]`·`/effort [값]`도 에이전트에
-- 보내지 않고 이 동작이다 (slash.lua의 표, `{ model }`·`{ effort }`: 그 값을 골라 둔 채로 연다). 키로는 조작 플러그인이 묶는다 (porchr-nvim <leader>bm).
--
-- - 목록은 에이전트 CLI가 알린 모델 그대로 (porchr.models(): 이름·설명, 모델마다 받는 effort). porchr가 모델 목록을 따로 들고 있지 않다.
--   에이전트 이름 머리 줄(Claude) 아래 별칭(그 값이 가리키는 모델 id가 따로 있다: default·opus·sonnet …)은 늘 보이고, 판(값이 곧 그
--   CLI가 알린 모델 id: claude-opus-4-8 …)은 감춰 두었다가 보이고 감춘다 (porchr-nvim 조작 H). 가르는 것은 이름이 아니라 값과 모델 id다.
--   spec·받은 값·처음 커서의 모델이 판이면 감춰도 그 줄은 보인다. 거르는 글이 있으면 판까지 거른다
-- - Pinned 영역: 맨 위, 에이전트 영역(Claude …)과 같은 층. 설정 파일 [[pinned]]에 이름을 붙여 둔 spec (porchr.pinned(), 적은 차례). 줄은
--   왼쪽 이름, 오른쪽 `모델 이름·effort·권한 모드` (적은 칸만, 모델은 지금 세션의 에이전트 항목이고 그 CLI가 알린 목록에 있으면 표시 이름,
--   권한은 이름 그대로·default는 manual). 지금 세션의 에이전트가 아닌 항목은 흐리게 보이고 고를 수 없다 (머리 줄처럼 커서가 서지 않는다).
--   커서가 Pinned 줄에 있으면 effort·권한 줄은 그 항목의 값이고 (적지 않은 칸은 지금 값) ←→·Tab으로 바뀌지 않는다. Enter는 그 항목에 적은
--   칸 가운데 지금과 다른 칸만 보낸다 (모델·effort는 세션 spec과, 권한은 지금 모드와 맞댄다: 다른 것이 없으면 닫기만). 모델 목록이
--   없어 처음 커서가 Pinned 줄이면 움직이지 않고 Enter는 닫기만 (열자마자 Enter로 그 항목이 정해지지 않게. 누르면 고른 것).
--   /model <Pinned 이름>은 그 줄에 커서를 두고 연다 (이름으로 댔으니 고른 것). 처음 커서는 에이전트 영역의 줄이다. 거르는 글은 Pinned 줄의 이름·값도 거르지만, 거르는 글이 바뀌면 커서는
--   맞은 첫 모델 줄 (없으면 Pinned가 아닌 첫 줄, 그것도 없으면 맨 위: 거르다 Enter로 Pinned 항목이 골라지지 않게)
-- - 거르기: porchr-nvim 조작은 거르기 줄 없이 열고 Ctrl+F로 켜고 끈다 (끄면 거르는 글은 지운다). 거르기 줄이 없으면 j k 모델, h l effort,
--   gg G 맨 위·아래, H 판 보이기·감추기, q 닫기 (두벌식 자모도: h l은 ㅗ ㅣ). 다른 조작(normal, 조작 플러그인 없음)은 치면 거른다
--   (Claude Code처럼). 목록에 없는 이름을 쓰면 그 글이 맨 아래 줄 (입력한 값: 그대로 넘긴다)
-- - effort 줄은 커서 모델이 받는 것, 고른 것은 머리줄과 같은 색 (Effort*). 권한 줄은 머리줄과 같은 글리프·이름·색 (Permission*): Claude
--   Code가 `default`로 알리는 모드는 `manual` (그 CLI가 `--permission-mode`·모드 바꾸기에 받는 이름이라 고르면 `manual`을 보낸다).
--   고를 모드는 에이전트마다 다르다: 코어가 알린 그 에이전트의 것 (porchr.agents()의 permission_modes)
-- - 지금 값·spec·받아들였지만 다름·턴 끝에 바뀜은 머리줄이 보인다 (이 창에 따로 줄을 두지 않는다)
-- - ↑↓ 모델, ←→ 커서 모델의 effort (그 모델이 받는 것만), Tab·Shift+Tab 권한 모드, Enter 정하기 (porchr.action("session.spec.set")),
--   Esc 닫기. 바꾼 칸만 보낸다: 모델은 커서를 옮겼거나 값을 받아 연 때, effort는 ←→를 눌렀거나 값을 받아 연 때, 권한은 바꿨을 때
-- - 코어의 답: 맞으면 닫는다 (턴 중이면 코어가 턴 끝에 보낸다: 머리줄에 "턴 끝에 바뀜"). 거절이면 엔진이 알리고 창은 남아 그 글을 보인다.
--   일부만 됐으면(엔진이 된 칸과 안 된 칸을 알린다) 닫는다: 머리줄이 실제 값을 보인다
-- - 에이전트 CLI 상태(porchr.agents())가 로그인 안 됨이면 창 전체가 로그인 안내다 (로그인 전에는 모델·effort·권한을 고르는 뜻이 없다):
--   Enter는 로그인(동작 agent.login), 셸에서는 porchr login. 열 때 코어에 로그인을 다시 묻는다(fetch agent_check): 그사이 로그인했으면
--   목록으로 바뀐다. CLI를 찾지 못했으면 창 전체가 그 안내다. 상태를 모르면(확인 전, 옛 코어) 지금처럼 목록
local P = porchr
local C = require("porchr_code.pickers.common")
local pick_win = require("porchr_code.pickers.pick_win")
local L, W, sat, trunc = C.L, C.W, C.sat, C.trunc

-- porchr-nvim 조작: 거르기 줄 없이 열고 j k h l로 움직인다
local NVIM = P.style() == "nvim"

local TEXT = {
  title = L(" 모델·effort ", " Model · effort "),
  filter = L("거르기 › ", "Filter › "),
  typed = L("(입력한 값)", "(as typed)"),
  no_models = L("모델 목록이 아직 없다: 에이전트를 한 번 띄우면 온다. 이름을 쓰면 그대로 넘긴다",
    "No model list yet: it comes once the agent starts. Type a name to pass it as is"),
  no_models_nvim = L("모델 목록이 아직 없다: 에이전트를 한 번 띄우면 온다. Ctrl+F로 이름을 쓰면 그대로 넘긴다",
    "No model list yet: it comes once the agent starts. Ctrl+F and type a name to pass it as is"),
  none = L("맞는 모델이 없다", "No matching models"),
  pinned = L("Pinned", "Pinned"),
  versions = L("판", "Versions"),
  versions_more = L("+ 판 %d개 더 (H)", "+ %d more versions (H)"),
  versions_more_typed = L("+ 판 %d개 더 (글자로 찾기)", "+ %d more versions (type to find)"),
  effort = L("effort", "effort"),
  effort_none = L("이 모델은 effort를 받지 않는다", "This model takes no effort"),
  effort_unset = L("(고르지 않음)", "(not chosen)"),
  permission = L("권한", "permission"),
  sending = L("보내는 중…", "Sending…"),
  hint = L("↑↓ 모델 · ←→ effort · Tab 권한 · Enter 정하기 · Esc 닫기", "↑↓ model · ←→ effort · Tab permission · Enter set · Esc close"),
  hint_nvim = L("j k 모델 · h l effort · Tab 권한 · H 판 · Ctrl+F 거르기 · Enter 정하기 · q 닫기",
    "j k model · h l effort · Tab permission · H versions · Ctrl+F filter · Enter set · q close"),
  hint_nvim_filter = L("↑↓ 모델 · ←→ effort · Tab 권한 · Ctrl+F 거르기 끄기 · Enter 정하기 · Esc 닫기",
    "↑↓ model · ←→ effort · Tab permission · Ctrl+F filter off · Enter set · Esc close"),
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("모델 창 닫기", "Close the model window"),
  key_choose = L("모델 창: 고른 모델·effort·권한으로 정하기", "Model window: set the chosen model·effort·permission"),
  key_prev = L("모델 창: 위 모델", "Model window: model above"),
  key_next = L("모델 창: 아래 모델", "Model window: model below"),
  key_half_down = L("모델 창: 반 화면 아래", "Model window: half a page down"),
  key_half_up = L("모델 창: 반 화면 위", "Model window: half a page up"),
  key_first = L("모델 창: 맨 위", "Model window: first model"),
  key_last = L("모델 창: 맨 아래", "Model window: last model"),
  key_gg = L("모델 창: gg 맨 위 (거르기 줄이 없을 때)", "Model window: gg first model (no filter line)"),
  key_none = L("모델 창: 거르는 글은 끝에만 쓴다", "Model window: the filter is typed at its end only"),
  key_erase = L("모델 창: 거르는 글 한 글자 지우기", "Model window: erase a filter character"),
  key_erase_word = L("모델 창: 거르는 글 낱말 지우기", "Model window: erase a filter word"),
  key_erase_all = L("모델 창: 거르는 글 모두 지우기", "Model window: clear the filter"),
  key_extra = L("모델 창: effort·권한 고르기, 판, 거르기 줄", "Model window: choose effort·permission, versions, filter line"),
  -- 로그인 안 됨·CLI 없음 안내 (창 전체)
  login_title = L("%s에 로그인하지 않았다", "%s is not logged in"),
  login_body = L("로그인한 뒤에 모델·effort·권한을 고른다", "Log in first, then choose the model, effort and permission"),
  login_enter = L("Enter  로그인", "Enter  log in"),
  login_key = L(" (%s)", " (%s)"),
  login_shell = L("셸에서: porchr login%s", "In a shell: porchr login%s"),
  login_checking = L("로그인을 다시 보는 중…", "Checking the login again…"),
  missing_title = L("%s(%s)를 찾지 못했다", "Couldn't find %s (%s)"),
  missing_body = L("설치했는지, 코어의 PATH에 있는지 확인", "Check that it is installed and on the core's PATH"),
  hint_login = L("Enter 로그인 · Esc 닫기", "Enter log in · Esc close"),
  hint_login_nvim = L("Enter 로그인 · q 닫기", "Enter log in · q close"),
  hint_missing = L("Esc 닫기", "Esc close"),
  hint_missing_nvim = L("q 닫기", "q close"),
}

-- 코어가 에이전트의 권한 모드를 알리지 않을 때(옛 코어): Claude Code 터미널의 Shift+Tab 차례 (`default`는 그 CLI가 받는 이름 manual. 받지 않는
-- 모드면 코어가 거절 글을 돌려준다)
local PERMISSION_MODES = { "manual", "acceptEdits", "plan", "bypassPermissions", "auto" }

-- 머리줄(statusline)과 같은 권한 모드 글리프·이름·이름표, effort 이름표
local BADGE = {
  manual = { "⏸", "manual", "PermissionDefault" },
  auto = { "⏵⏵", "auto", "PermissionAuto" },
  plan = { "⏸", "plan", "PermissionPlan" },
  acceptEdits = { "⏵⏵", "acceptEdits", "PermissionAcceptEdits" },
  ["accept-edits"] = { "⏵⏵", "accept-edits", "PermissionAcceptEdits" }, -- Antigravity의 이름
  -- 모드를 고르지 않은 Antigravity 세션을 그 CLI 설정(toolPermission)이 느슨하게 돌릴 때: 코어가 그 설정의 이름을 알린다
  ["always-proceed"] = { "⏵⏵", "always-proceed", "PermissionDanger" },
  ["proceed-in-sandbox"] = { "⏵⏵", "proceed-in-sandbox", "PermissionAuto" },
  bypassPermissions = { "⏵⏵", "bypass", "PermissionDanger" },
}
local function canon(mode) if mode == "default" then return "manual" end return mode end
-- 모드를 고르지 않은 Codex 세션이 셋에 맞지 않으면 코어는 그 CLI의 설정을 그대로 알린다: `승인 정책/샌드박스/승인하는 쪽`. 묻지 않는 것(코어의
-- asks_nothing과 같은 규칙: 사용자가 만든 권한 묶음 profile:<이름>은 무엇을 허용하는지 모른다)은 bypass의 색, 사용자에게 다 묻지는 않는 것은 auto의 색
local function codex_settings_hl(mode)
  local approval, sandbox, reviewer = mode:match("^([^/]+)/(.+)/([^/]+)$")
  if not approval then return nil end
  if approval ~= "untrusted" and (sandbox == "danger-full-access" or sandbox:find("^profile:")) then return "PermissionDanger" end
  if approval == "never" or sandbox == "workspace-write" or reviewer == "auto_review" then return "PermissionAuto" end
  return nil
end

local function badge(mode)
  local own = codex_settings_hl(mode)
  local b = BADGE[mode] or { own and "⏵⏵" or "⏵", mode, own or "PermissionDefault" }
  return b[1] .. " " .. b[2], b[3]
end
local function effort_hl(level)
  if level == "low" or level == "minimal" or level == "none" then return "EffortLow" end
  if level == "medium" then return "EffortMedium" end
  if level == "high" then return "EffortHigh" end
  return "EffortMax"
end

-- 에이전트 이름 머리 줄 (없으면 CLI 이름)
local AGENT_NAME = { claude = "Claude" }

local M = { text = TEXT, permission_modes = PERMISSION_MODES, badge = badge }

P.hl.set("SpecDiffers", { link = "Warn", default = true })
P.hl.set("SpecLabel", { link = "Dim", default = true })
P.hl.set("SpecAgent", { link = "PickerPrompt", bold = true, default = true })
-- 머리줄(statusline)과 같은 이름표: 그 플러그인을 꺼도 이 창의 색이 남게 같은 기본값 (테마·사용자가 정한 것을 덮지 않는다)
for name, link in pairs({ EffortLow = "Dim", EffortMedium = "Normal", EffortHigh = "Warn", EffortMax = "Ok",
  PermissionDefault = "Dim", PermissionAuto = "Warn", PermissionPlan = "Accent", PermissionAcceptEdits = "Info" }) do
  P.hl.set(name, { link = link, default = true })
end
P.hl.set("PermissionDanger", { link = "Error", bold = true, default = true })

-- 창이 열린 동안의 고른 것: 받은 인자, 처음 커서 모델, effort(고른 값·눌렀나), 권한(처음·지금), 감춰도 보일 판, 판을 보이나,
-- 보내는 중, 거절 글
local st = { keep = {} }

local function models() return P.models() or {} end
local function status() return P.status() or {} end

local function model_name(m) return m.display_name or m.value end

-- 보는 세션의 에이전트와 그 CLI 상태 (porchr.agents(): 모르면 nil)
local function agent_of() return status().agent or "claude" end
local function agent_status() return (P.agents() or {})[agent_of()] end
local function permission_modes() return (agent_status() or {}).permission_modes or PERMISSION_MODES end

-- 창 전체를 안내로 바꿀 까닭: "missing"(CLI를 찾지 못함)·"login"(로그인 안 됨)·nil(목록)
function M.guide()
  local a = agent_status()
  if not a then return nil end
  if a.found == false then return "missing" end
  if a.login == false then return "login" end
  return nil
end

-- 판: 값이 곧 그 CLI가 알린 모델 id (모델 id를 모르면 별칭처럼 늘 보인다)
local function version(m) return m.resolved_model ~= nil and m.value == m.resolved_model end

-- 설정 파일 [[pinned]] (적은 차례, 에이전트가 달라도 한 목록)
local function pinned_list() return (P.pinned and P.pinned()) or {} end

-- Pinned 줄의 오른쪽 글: `모델 이름·effort·권한 모드` (적은 칸만). 모델은 지금 세션의 에이전트 항목이고 그 CLI가 알린 목록에 있으면 모델
-- 줄과 같은 표시 이름, 아니면 적은 값 그대로. 권한은 이름 그대로 (default는 manual)
local function pinned_desc(p)
  local parts = {}
  if p.model then
    local shown = p.model
    if p.agent == agent_of() then
      for _, m in ipairs(models()) do
        if m.value == p.model then shown = model_name(m); break end
      end
    end
    parts[#parts + 1] = shown
  end
  if p.effort then parts[#parts + 1] = p.effort end
  if p.permission_mode then parts[#parts + 1] = canon(p.permission_mode) end
  return table.concat(parts, "·")
end

-- 줄의 열쇠 (커서를 같은 줄에 다시 둘 때): 모델 줄·입력한 값 줄은 값, Pinned 줄은 이름과 에이전트 (모델 값과 겹치지 않게 \1로 시작)
local function row_key(m)
  if not m then return nil end
  if m.pinned then return "\1" .. m.pinned.name .. "\1" .. m.pinned.agent end
  return m.value
end

-- 보이는 것: rows = 고를 수 있는 줄 (고를 수 있는 Pinned 줄 { pinned = 항목, desc } → 별칭 → 보이는 판 → 입력한 값
-- { value = 글, typed = true }), lines = 그리는 차례 ({ row = 번호 } · { head = 조각 줄 } · { dim = 흐린 Pinned 줄 }). 맨 위 Pinned 영역
-- (머리 줄 Pinned, 지금 세션의 에이전트가 아닌 항목은 흐린 줄: 커서가 서지 않는다), 빈 줄, 에이전트 영역 (머리 줄 Claude). 거르는 글이 목록의
-- 어느 값과도 같지 않으면 맨 아래에 입력한 값 줄: 거르다 Enter를 누르면 맞은 첫 줄로 간다 (친 글 조각이 모델 이름으로 가지 않게). 맞는
-- 모델이 없으면 그 줄 하나
local function view_of(w)
  local f = C.trim(w:text())
  local lf = C.lower(f)
  local agent = agent_of()
  local rows, lines, hidden = {}, {}, 0
  local function add(m)
    rows[#rows + 1] = m
    lines[#lines + 1] = { row = #rows }
  end
  local exact = false
  local pins = {}
  for _, p in ipairs(pinned_list()) do
    local desc = pinned_desc(p)
    local hay = C.lower(p.name .. " " .. (p.model or "") .. " " .. desc)
    if lf == "" or hay:find(lf, 1, true) then pins[#pins + 1] = { pinned = p, desc = desc, dim = p.agent ~= agent } end
    if p.name == f and p.agent == agent then exact = true end
  end
  if #pins > 0 then
    lines[#lines + 1] = { head = { { TEXT.pinned, "SpecAgent" } } }
    for _, r in ipairs(pins) do
      if r.dim then lines[#lines + 1] = { dim = r } else add(r) end
    end
  end
  local aliases, vers = {}, {}
  for _, m in ipairs(models()) do
    if m.value == f then exact = true end
    local hay = C.lower(m.value .. " " .. (m.display_name or "") .. " " .. (m.description or ""))
    if lf == "" or hay:find(lf, 1, true) then
      if version(m) then vers[#vers + 1] = m else aliases[#aliases + 1] = m end
    end
  end
  -- 별칭이 하나도 없는 목록이면 판을 감추지 않는다 (감출 까닭이 없다)
  local all = st.show_versions or f ~= "" or #aliases == 0
  if #aliases + #vers > 0 then
    if #lines > 0 then lines[#lines + 1] = { head = { { "" } } } end
    lines[#lines + 1] = { head = { { AGENT_NAME[agent] or C.agent_label(agent), "SpecAgent" } } }
  end
  for _, m in ipairs(aliases) do add(m) end
  if all and f == "" and #vers > 0 then lines[#lines + 1] = { head = { { "  " .. TEXT.versions, "Dim" } } } end
  for _, m in ipairs(vers) do
    if all or st.keep[m.value] then add(m) else hidden = hidden + 1 end
  end
  if hidden > 0 then
    -- H는 거르기 줄이 없을 때만 (거르기 줄이 있으면 글자로 찾는다)
    local more = (NVIM and not w.filter) and TEXT.versions_more or TEXT.versions_more_typed
    lines[#lines + 1] = { head = { { "  " .. string.format(more, hidden), "Dim" } } }
  end
  if f ~= "" and not exact then add({ value = f, typed = true }) end
  -- 모델 목록이 아직 없다 (Pinned 줄이 있어도 에이전트 영역 자리에), 맞는 줄이 없다
  local none = #models() == 0
  if #rows == 0 or (none and f == "") then
    if #lines > 0 then lines[#lines + 1] = { head = { { "" } } } end
    lines[#lines + 1] = { head = { { "  " .. (none and (NVIM and TEXT.no_models_nvim or TEXT.no_models) or TEXT.none), "Dim" } } }
  end
  return rows, lines
end
local function rows_of(w) return (view_of(w)) end

-- 모델 m이 받는 effort (모르거나 받지 않으면 빈 목록)
local function levels(m)
  if not m or m.supports_effort == false then return {} end
  return m.effort_levels or {}
end
local function has(list, v)
  for i, x in ipairs(list) do if x == v then return i end end
  return nil
end

local function cursor_model(w)
  local rows = rows_of(w)
  return rows[math.min(w.cursor, math.max(#rows - 1, 0)) + 1], rows
end

-- 커서를 그 열쇠(row_key)의 줄로 (없으면 그대로, 줄 수 안으로). 찾았으면 true
local function place_cursor(w, key)
  local rows = rows_of(w)
  for k, m in ipairs(rows) do
    if key ~= nil and row_key(m) == key then
      w.cursor = k - 1
      return true
    end
  end
  w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
  return false
end

-- 처음 커서·거르는 글이 바뀐 뒤의 커서: 맞은 첫 모델 줄 (Pinned도 입력한 값 줄도 아닌 첫 줄), 없으면 Pinned가 아닌 첫 줄, 그것도 없으면 맨 위
local function home_row(w)
  local rows = rows_of(w)
  for k, m in ipairs(rows) do
    if not m.pinned and not m.typed then return k - 1 end
  end
  for k, m in ipairs(rows) do
    if not m.pinned then return k - 1 end
  end
  return 0
end

-- Pinned 목록의 지문 (그사이 바뀌었으면 그리기 전에 커서를 같은 줄에 다시 둔다: on_ui 차례에 기대지 않게)
local function pinned_fp()
  local t = {}
  for _, p in ipairs(pinned_list()) do
    t[#t + 1] = table.concat({ p.name, p.agent, p.model or "", p.effort or "", p.permission_mode or "" }, "\1")
  end
  return table.concat(t, "\2")
end

-- 조각 한 줄이 폭을 넘으면 글만 남겨 자른다
local function fit(parts, width)
  local t = {}
  for _, p in ipairs(parts) do t[#t + 1] = p[1] end
  local text = table.concat(t, "")
  if W(text) <= width then return parts end
  return { { trunc(text, width) } }
end

-- effort·권한 줄의 머리 (두 줄의 값이 같은 칸에서 시작한다)
local function label(text)
  local w = math.max(W(TEXT.effort), W(TEXT.permission))
  return { text .. string.rep(" ", w - W(text) + 2), "SpecLabel" }
end

-- effort 줄: 모델 m이 받는 것을 차례로, chosen은 [ ]와 머리줄의 effort 색
local function effort_line(m, width, chosen)
  local lv = levels(m)
  local head = label(TEXT.effort)
  if m and not m.typed and #lv == 0 then return { head, { TEXT.effort_none, "Dim" } } end
  if #lv == 0 then
    -- 입력한 값 줄·모르는 모델: 받는 effort를 모른다 (고른 값이 있으면 그대로 보인다)
    return { head, { chosen or TEXT.effort_unset, chosen and effort_hl(chosen) or "Dim" } }
  end
  local parts = { head }
  for i, l in ipairs(lv) do
    if i > 1 then parts[#parts + 1] = { " · ", "Dim" } end
    if l == chosen then parts[#parts + 1] = { "[" .. l .. "]", effort_hl(l) } else parts[#parts + 1] = { l, "Dim" } end
  end
  if not has(lv, chosen) then parts[#parts + 1] = { "  " .. TEXT.effort_unset, "Dim" } end
  return fit(parts, width)
end

-- 권한 줄: 머리줄과 같은 글리프·이름·색. perm이 처음 모드와 다르면 처음 모드 → perm
local function permission_line(width, perm)
  local parts = { label(TEXT.permission) }
  if st.perm0 and perm ~= st.perm0 then
    local t0, h0 = badge(st.perm0)
    parts[#parts + 1] = { t0, h0 }
    parts[#parts + 1] = { " → ", "Dim" }
  end
  if perm then
    local t, h = badge(perm)
    parts[#parts + 1] = { t, h }
  else
    parts[#parts + 1] = { "-", "Dim" }
  end
  return fit(parts, width)
end

-- Pinned 줄에 커서가 있을 때 effort·권한 줄이 보이는 값: 그 항목의 값, 적지 않은 칸은 지금 값 (그 칸은 바꾸지 않는다). effort 단계는 그
-- 항목의 모델(적지 않았으면 spec 모델)이 그 CLI가 알린 목록에 있으면 그 모델이 받는 것
local function pinned_target(p)
  local value = p.model or (status().spec or {}).model
  if not value then return nil end
  for _, m in ipairs(models()) do
    if m.value == value then return m end
  end
  return nil
end
local function pinned_effort(p)
  local s = status()
  return p.effort or (s.spec and s.spec.effort) or s.effort
end
local function pinned_perm(p) return p.permission_mode and canon(p.permission_mode) or st.perm0 end

local function row_name(m)
  if m.pinned then return m.pinned.name end
  return m.typed and (m.value .. " " .. TEXT.typed) or model_name(m)
end

-- 이름 칸(name_w, 줄마다 같게)과 오른쪽 글 한 줄. dim이면 흐린 줄 (고를 수 없는 Pinned 줄)
local function name_desc_line(name, desc, selected, name_hl, dim, width, name_w)
  local c = { { selected and "❯ " or "  ", dim and "Dim" or "PickerCursor" } }
  name = trunc(name, name_w)
  c[#c + 1] = { name, dim and "Dim" or name_hl or (selected and { bold = true } or nil) }
  if desc ~= "" then
    local pad = string.rep(" ", sat(name_w - W(name)) + 2)
    c[#c + 1] = { trunc(pad .. desc, sat(width - 2 - W(name))), "Dim" }
  end
  return c
end

-- 모델 줄: 이름과 설명 (없으면 표시 이름과 다른 값)
local function model_line(m, selected, current, width, name_w)
  local desc = m.description or (m.display_name and m.display_name ~= m.value and m.value) or ""
  return name_desc_line(row_name(m), desc, selected, current and "PickerCurrent" or nil, false, width, name_w)
end

-- Pinned 줄: 왼쪽 이름, 오른쪽 `모델 이름·effort·권한 모드`
local function pinned_line(r, selected, dim, width, name_w)
  return name_desc_line(r.pinned.name, r.desc, selected, nil, dim, width, name_w)
end

local function hint()
  if st.guide == "login" then return NVIM and TEXT.hint_login_nvim or TEXT.hint_login end
  if st.guide == "missing" then return NVIM and TEXT.hint_missing_nvim or TEXT.hint_missing end
  if st.sending then return TEXT.sending end
  if not NVIM then return TEXT.hint end
  return M.picker.filter and TEXT.hint_nvim_filter or TEXT.hint_nvim
end

local picker
picker = pick_win.new({
  name = "session_spec",
  prefix = TEXT.filter,
  text = TEXT,
  browse = NVIM,
  count = function(w)
    if st.guide then return 0 end
    return #rows_of(w)
  end,
  home = function(w)
    if st.guide then return 0 end
    return home_row(w)
  end,
  render = function(w)
    if st.guide then return M.render_guide(w) end
    local sw, sh = C.screen()
    local width = math.min(math.max(sat(sw - 4), 24), 100)
    local inner = sat(width - 4)
    local s = status()
    -- Pinned 목록이 지난번 그린 뒤 바뀌었으면 커서를 먼저 같은 줄에 (같은 고리의 다른 on_ui가 먼저 그려도). 그 줄이 없어졌으면(항목을
    -- 지웠다·이름을 바꿨다) 아직 움직이지 않았을 때 연 자리를 새 커서 줄로 (고른 적 없는 항목이 Enter로 정해지지 않게)
    local fp, reopen = pinned_fp(), false
    if st.pinned_fp ~= fp then
      if st.pinned_fp ~= nil and not place_cursor(w, st.cursor_key) and not st.moved then reopen = true end
      st.pinned_fp = fp
    end
    local rows, lines = view_of(w)
    w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
    local m = rows[w.cursor + 1]
    -- 커서 줄 (Pinned 영역이 바뀌어도 같은 줄에 다시 둔다), 창을 연 자리에서 움직였나 (마우스로 누른 줄도 고른 것: w.hold)
    st.cursor_key = row_key(m)
    if reopen then st.open_key = st.cursor_key end
    if st.placed and (st.cursor_key ~= st.open_key or w.hold) then st.moved = true end
    -- 모델 줄이 지금 spec이면 표시
    local cur_value = (s.spec and s.spec.model) or nil
    -- effort·권한 줄: Pinned 줄이면 그 항목의 값 (고치지 않는다), 아니면 고른 것
    local effort, perm
    if m and m.pinned then
      effort, perm = effort_line(pinned_target(m.pinned), inner, pinned_effort(m.pinned)), permission_line(inner, pinned_perm(m.pinned))
    else
      effort, perm = effort_line(m, inner, st.effort), permission_line(inner, st.perm)
    end
    local tail = { { { "" } }, effort, perm, { { "" } } }
    if st.error then tail[#tail + 1] = { { trunc(st.error, inner), "SpecDiffers" } } end
    tail[#tail + 1] = { { trunc(hint(), inner), "FloatHint" } }
    -- 목록 높이: 화면에 들어가는 만큼 (꼬리·테두리·거르는 줄)
    local room = sat(sh - 2 - (w.filter and 1 or 0) - #tail)
    local list_h = math.max(math.min(math.max(#lines, 1), room), 1)
    -- 커서 줄이 보이게 (맨 위 줄은 되도록 그대로). 커서 줄 바로 위가 머리 줄이면 그것도
    local ci = 1
    for i, l in ipairs(lines) do
      if l.row == w.cursor + 1 then ci = i; break end
    end
    local top = w.top or 0
    if ci - 1 < top then top = ci - 1 end
    if ci - 1 >= top + list_h then top = ci - list_h end
    while top > 0 and (lines[top].head or lines[top].dim) and ci - top < list_h do top = top - 1 end
    w.top = math.max(math.min(top, sat(#lines - list_h)), 0)
    local out = {}
    -- 이름 칸: 가장 긴 이름 (흐린 Pinned 줄도), 폭의 절반까지
    local name_w = 1
    for _, r in ipairs(rows) do name_w = math.max(name_w, W(row_name(r))) end
    for _, l in ipairs(lines) do
      if l.dim then name_w = math.max(name_w, W(l.dim.pinned.name)) end
    end
    name_w = math.min(name_w, math.max(math.floor(sat(inner - 2) / 2), 12))
    local shown = 0
    for i = w.top + 1, math.min(w.top + list_h, #lines) do
      local l = lines[i]
      if l.head then
        out[#out + 1] = l.head
      elseif l.dim then
        out[#out + 1] = pinned_line(l.dim, false, true, inner, name_w)
      else
        local r = rows[l.row]
        local line
        if r.pinned then
          line = pinned_line(r, l.row - 1 == w.cursor, false, inner, name_w)
        else
          line = model_line(r, l.row - 1 == w.cursor, cur_value ~= nil and r.value == cur_value, inner, name_w)
        end
        line.data = { pick = l.row - 1 }
        out[#out + 1] = line
      end
      shown = shown + 1
    end
    w.shown = math.max(shown, 1)
    for _, l in ipairs(tail) do out[#out + 1] = l end
    P.buf.set_lines(w.buf, out)
    local h = math.min(#out + 2 + (w.filter and 1 or 0), sh)
    P.win.set_config(w.name, {
      float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
      title = { { TEXT.title } },
    })
  end,
  choose = function(w)
    if st.guide then
      -- 로그인: 창을 닫고 엔진 동작 (화면을 넘겨 porchr login을 띄운다)
      local login = st.guide == "login"
      w:close()
      if login then P.action("agent.login") end
      return
    end
    if st.sending then return end
    local m = cursor_model(w)
    local s = status()
    local sp = s.spec or {}
    local args = {}
    if m and m.pinned then
      -- 창을 연 자리의 Pinned 줄에서 움직이지 않았다: 닫기만 (열자마자 Enter로 그 항목이 정해지지 않게. 두 번 누르기는 누른 줄이라 고른 것)
      if not st.moved and not w.hold then return w:close() end
      -- Pinned 줄: 그 항목에 적은 칸 가운데 지금과 다른 칸만 (모델·effort는 세션 spec과, 권한은 지금 모드와 맞댄다)
      local p = m.pinned
      if p.model and p.model ~= sp.model then args.model = p.model end
      if p.effort and p.effort ~= sp.effort then args.effort = p.effort end
      local pm = p.permission_mode and canon(p.permission_mode)
      if pm and pm ~= st.perm0 then args.permission_mode = pm end
      return M.send(w, args)
    end
    -- 모델: 커서 모델이 spec과 다를 때. spec이 없으면 처음 커서 모델(에이전트가 알린 모델)에서 옮겼거나 값을 받아 연 때만
    if m and m.value ~= sp.model and (sp.model ~= nil or st.args_model or m.value ~= st.model0) then args.model = m.value end
    -- effort: 고른 것이 그 모델이 받는 것일 때만 (모르는 모델이면 고른 그대로)
    if st.effort and st.effort_touched and st.effort ~= sp.effort then
      local lv = levels(m)
      if #lv == 0 and (not m or m.typed) or has(lv, st.effort) then args.effort = st.effort end
    end
    -- 모델을 바꾸면 코어가 spec의 effort를 다시 보낸다 (effort를 고르지 않았으면 모델만)
    if st.perm and st.perm ~= st.perm0 then args.permission_mode = st.perm end
    M.send(w, args)
  end,
  keys = (function()
    local keys = {
      ["<Left>"] = function(w) M.step_effort(w, -1) end,
      ["<Right>"] = function(w) M.step_effort(w, 1) end,
      ["<Tab>"] = function(w) M.step_permission(w, 1) end,
      ["<S-Tab>"] = function(w) M.step_permission(w, -1) end,
    }
    if NVIM then
      -- 거르기 줄이 없을 때만 (있으면 그 글자는 거르는 글)
      local function browse(f)
        return function(w)
          if w.filter then return false end
          if st.guide then return true end
          f(w)
          return true
        end
      end
      for _, k in ipairs({ "h", "ㅗ" }) do keys[k] = browse(function(w) M.step_effort(w, -1) end) end
      for _, k in ipairs({ "l", "ㅣ" }) do keys[k] = browse(function(w) M.step_effort(w, 1) end) end
      keys["H"] = browse(function(w) M.toggle_versions(w) end)
      keys["<C-f>"] = function(w) M.toggle_filter(w) end
    end
    return keys
  end)(),
})
M.picker = picker

-- 정하기: 바꿀 칸이 없으면 닫기만. 코어가 받으면 닫고(일부만 됐어도: 엔진이 알린다), 거절하면 창에 그 글
function M.send(w, args)
  if next(args) == nil then return w:close() end
  st.sending, st.error = true, nil
  w:render()
  local opened = st.id
  P.action("session.spec.set", args, function(ok, r)
    if st.id ~= opened then return end
    st.sending = false
    if ok then
      w:close()
    else
      st.error = type(r) == "string" and r or nil
      w:render()
    end
  end)
end

-- effort를 커서 모델이 받는 것 가운데 한 칸 옮긴다 (고른 것이 없거나 받지 않는 값이면 지금 값에서, 없으면 첫 칸부터). Pinned 줄에서는
-- 아무것도 하지 않는다 (그 항목의 값을 보인다)
function M.step_effort(w, d)
  if st.guide then return end
  local m = cursor_model(w)
  if m and m.pinned then return end
  local lv = levels(m)
  if #lv == 0 then return end
  local i = has(lv, st.effort)
  if not i then
    i = has(lv, status().effort) or (d > 0 and 0 or #lv + 1)
  end
  i = math.min(math.max(i + d, 1), #lv)
  st.effort, st.effort_touched = lv[i], true
  w:render()
end

-- 권한 모드를 다음·앞으로 (Pinned 줄에서는 아무것도 하지 않는다)
function M.step_permission(w, d)
  if st.guide then return end
  local m = cursor_model(w)
  if m and m.pinned then return end
  local modes = permission_modes()
  local i = has(modes, st.perm) or 0
  i = ((i - 1 + d) % #modes) + 1
  st.perm = modes[i]
  w:render()
end

-- 판 보이기·감추기 (커서는 같은 줄에, 감춰지면 가까운 줄로)
function M.toggle_versions(w)
  local m = cursor_model(w)
  st.show_versions = not st.show_versions
  place_cursor(w, row_key(m))
  w:render()
end

-- 거르기 줄 켜기·끄기 (끄면 거르는 글은 지운다. 커서는 같은 모델에: 거르다 찾은 판이면 감춰도 그 줄은 남긴다)
function M.toggle_filter(w)
  if st.guide then return end
  local m = cursor_model(w)
  if m and not m.typed and not m.pinned and w.filter then st.keep[m.value] = true end
  w:set_filter(not w.filter)
  place_cursor(w, row_key(m))
  w:render()
end

-- 안내 창: 로그인 안 됨·CLI 없음 (거르기 줄 없이, 글은 창 폭에 감는다)
function M.render_guide(w)
  local sw, sh = C.screen()
  local width = math.min(math.max(sat(sw - 4), 24), 72)
  local inner = sat(width - 4)
  local a = agent_status() or {}
  local agent = agent_of()
  local name = C.agent_label(agent)
  local out = {}
  local function para(text, hl)
    for _, l in ipairs(P.str.wrap(text, math.max(inner, 1))) do out[#out + 1] = { { l, hl } } end
  end
  if st.guide == "missing" then
    para(string.format(TEXT.missing_title, name, a.command or agent), "SpecDiffers")
    para(TEXT.missing_body)
  else
    para(string.format(TEXT.login_title, name), "SpecDiffers")
    para(TEXT.login_body)
    out[#out + 1] = { { "" } }
    local k = P.keymap.lookup("agent.login")
    para(TEXT.login_enter .. (k and string.format(TEXT.login_key, k) or ""))
    para(string.format(TEXT.login_shell, agent == "claude" and "" or " --agent " .. agent), "Dim")
    if st.checking then para(TEXT.login_checking, "Dim") end
  end
  out[#out + 1] = { { "" } }
  if st.error then para(st.error, "SpecDiffers") end
  out[#out + 1] = { { trunc(hint(), inner), "FloatHint" } }
  w.shown = 1
  P.buf.set_lines(w.buf, out)
  local h = math.min(#out + 2, sh)
  P.win.set_config(w.name, {
    float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
    title = { { TEXT.title } },
  })
end

local seq = 0
-- `recheck == false`: 상태가 바뀌어 다시 열 때 (코어에 로그인을 또 묻지 않는다: 확인 결과와 CLI가 알린 로그인이 서로 다르면 묻고 바뀌기를
-- 되풀이한다)
function M.open(args, recheck)
  args = args or {}
  local s = status()
  local sp = s.spec or {}
  seq = seq + 1
  local guide = M.guide()
  if guide then
    -- 창 전체를 안내로. 로그인 안 됨이면 그사이 로그인했는지 코어에 다시 묻는다 (로그인했으면 상태가 바뀌어 목록으로 바뀐다)
    st = { id = seq, args = args, guide = guide, keep = {}, checking = guide == "login" and recheck ~= false }
    picker.filter = false
    picker:open("")
    picker.top, picker.cursor = 0, 0
    picker:render()
    if st.checking then
      local opened = st.id
      P.fetch("agent_check", { agent = agent_of() }, function(ok, v)
        if st.id ~= opened then return end
        st.checking = false
        if not ok then st.error = type(v) == "string" and v or nil end
        picker:render()
      end)
    end
    return
  end
  st = {
    id = seq,
    args = args,
    args_model = args.model,
    effort = args.effort or sp.effort or s.effort,
    effort_touched = args.effort ~= nil,
    perm0 = canon(s.permission_mode or s.requested_mode),
    keep = {},
    show_versions = false,
    pinned_fp = pinned_fp(),
  }
  st.perm = st.perm0
  -- 처음 커서: 받은 값 → spec → 에이전트가 알린 모델 (목록의 값·실제 id와 맞대어), 모르면 에이전트 영역의 첫 줄. 늘 에이전트 영역이다
  -- (Pinned 줄의 모델 값과 헷갈리지 않게). 받은 값이 목록에 없으면 거르는 글로 (입력한 값 줄)
  local want = args.model or sp.model
  local list = models()
  local at
  for _, m in ipairs(list) do
    if want and m.value == want then at = m; break end
  end
  if not at and not want and s.model then
    for _, m in ipairs(list) do
      if not version(m) and m.resolved_model == s.model then at = m; break end
    end
    for _, m in ipairs(list) do
      if not at and (m.value == s.model or m.resolved_model == s.model) then at = m end
    end
  end
  -- 감춰도 보일 판: spec·받은 값·처음 커서
  if sp.model then st.keep[sp.model] = true end
  if want then st.keep[want] = true end
  if at then st.keep[at.value] = true end
  local text = (want and not at) and want or ""
  -- porchr-nvim 조작은 거르기 줄 없이 연다 (받은 값이 목록에 없으면 그 글을 보이려고 켠다)
  picker.filter = (not NVIM) or text ~= ""
  picker:open(text)
  picker.top = 0
  picker.cursor = home_row(picker)
  -- 이름으로 Pinned 줄을 댔다 (/model <Pinned 이름>): 고른 것으로 본다
  local named = false
  if text ~= "" then
    -- 받은 값이 목록에 없으면 그 값의 줄(입력한 값 줄, 맨 아래)에 커서: 사용자가 그 이름을 적었다. Pinned 이름과 같으면 입력한 값 줄이
    -- 없다: 그 Pinned 줄
    if not place_cursor(picker, want) then named = place_cursor(picker, row_key({ pinned = { name = want, agent = agent_of() } })) end
  else
    place_cursor(picker, at and at.value)
  end
  local m = cursor_model(picker)
  st.model0 = m and m.value
  -- 창을 연 자리 (모델 목록이 없어 처음 커서가 선 Pinned 줄에서 움직이지 않고 Enter면 닫기만)
  st.open_key, st.placed, st.moved = row_key(m), true, named
  picker:render()
end

P.action.register("session.spec", function(ctx)
  if picker:is_open() then return picker:close() end
  M.open(ctx and ctx.args)
end, { desc = L("모델·effort·권한 모드 (세션 spec)", "Model·effort·permission mode (session spec)"), count = false })

-- spec·알린 값이 바뀌면 다시 그린다 (권한 모드의 처음 값은 연 때 것)
P.on_ui("status", function() picker:render() end)

-- 설정 파일 [[pinned]]가 바뀌면 다시 그린다 (커서는 같은 줄에: 그리기가 Pinned 목록의 지문으로 본다)
P.on_ui("pinned", function()
  if not picker:is_open() or st.guide then return end
  picker:render()
end)

-- 에이전트 CLI 상태가 바뀌면: 안내와 목록이 바뀌어야 하면 받은 인자 그대로 다시 연다 (로그인했다 → 목록, 로그인 안 됨을 알렸다 → 안내)
P.on_ui("agents", function()
  if not picker:is_open() then return end
  if M.guide() == st.guide then return picker:render() end
  local args = st.args
  picker:close()
  M.open(args, false)
end)

return M
