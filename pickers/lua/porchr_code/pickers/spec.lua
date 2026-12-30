-- porchr-code pickers: 세션의 모델·effort·권한 모드 창 "session_spec" (동작 session.spec, 플러그인 API 3)
--
-- porchr가 띄우는 에이전트 CLI에 넘기는 모델·effort·권한 모드(세션 spec)를 고른다. 입력창 `/model [값]`·`/effort [값]`도 에이전트에
-- 보내지 않고 이 동작이다 (slash.lua의 표, `{ model }`·`{ effort }`: 그 값을 골라 둔 채로 연다). 키로는 조작 플러그인이 묶는다 (porchr-nvim <leader>bm).
--
-- - 에이전트마다 영역 하나 (머리 줄 Claude·Codex …): 코어가 띄울 수 있는 에이전트가 모두 나온다. 처음 커서는 지금 세션의 에이전트 영역
--   (세션이 없으면 기본 에이전트), 지금 모델. 차례는 옵션 porchr.opt.agent_order (에이전트 이름 목록, 기본 claude·codex·antigravity·grok, 그
--   밖은 이름순. 목록에 적지 않은 것은 뒤에 기본 차례로). CLI를 찾지 못한 다른 에이전트는 나오지 않는다. 로그인 안 된 에이전트는 모델 대신
--   로그인 줄 (Enter는 그 에이전트로 로그인. 열 때 코어에 로그인을 다시 묻는다)
-- - 세션의 에이전트는 바뀌지 않는다: 다른 에이전트의 줄에서 Enter는 그 모델·effort·권한 모드로 새 세션이다 (지금 세션의 폴더에, 지금 window에
--   열린다. porchr.action("session.new")). 보던 세션은 그대로 남는다. 세션이 없으면 모든 줄이 그렇다. 안내 줄 맨 앞이 `Enter 새 세션
--   (에이전트)`로 바뀐다. effort·권한 줄은 그 에이전트의 것이고 고르지 않은 채로 시작한다 (넘기지 않는다: 설정대로)
-- - 목록은 에이전트 CLI가 알린 모델 그대로 (지금 에이전트는 porchr.models(), 다른 에이전트나 아직 알리지 않았으면 코어가 기억한 마지막 목록
--   porchr.agents()의 models: 이름·설명, 모델마다 받는 effort). porchr가 모델 목록을 따로 들고 있지 않다. 별칭(그 값이 가리키는 모델 id가
--   따로 있다: default·opus·sonnet …)은 늘 보이고, 판(값이 곧 그 CLI가 알린 모델 id: claude-opus-4-8 …)은 감춰 두었다가 보이고 감춘다
--   (porchr-nvim 조작 H). 가르는 것은 이름이 아니라 값과 모델 id다. spec·받은 값·처음 커서의 모델이 판이면 감춰도 그 줄은 보인다. 거르는 글이
--   있으면 판까지 거른다. 에이전트 이름의 앞 세 글자부터는 그 영역이 다 나온다
-- - Pinned 영역: 맨 위, 에이전트 영역(Claude …)과 같은 층. 설정 파일 [[pinned]]에 이름을 붙여 둔 spec (porchr.pinned(), 적은 차례). 줄은
--   왼쪽 이름, 오른쪽 `모델 이름·effort·권한 모드` (적은 칸만, 모델은 그 CLI가 알린 목록에 있으면 표시 이름, 권한은 이름 그대로·default는
--   manual). 다른 에이전트의 항목을 고르면 그 spec으로 새 세션이다. 코어가 모르거나 CLI를 찾지 못한 에이전트의 항목은 흐리게 보이고 고를 수
--   없다 (머리 줄처럼 커서가 서지 않는다). 커서가 Pinned 줄에 있으면 effort·권한 줄은 그 항목의 값이고 (적지 않은 칸은 지금 값) ←→·Tab으로
--   바뀌지 않는다. Enter는 그 항목에 적은 칸 가운데 지금과 다른 칸만 보낸다 (모델·effort는 세션 spec과, 권한은 지금 모드와 맞댄다: 다른 것이
--   없으면 닫기만). 지금 에이전트의 모델 목록이 없어 처음 커서가 Pinned 줄이나 다른 에이전트의 줄이면 움직이지 않고 Enter는 닫기만 (열자마자
--   Enter로 그것이 정해지지 않게. 누르면 고른 것). /model <Pinned 이름>, /model <다른 에이전트의 모델 값>은 그 줄에 커서를 두고 연다
--   (이름으로 댔으니 고른 것). 거르는 글은 Pinned 줄의 이름·값도 거르지만, 거르는 글이 바뀌면 커서는 지금 에이전트의 맞은 첫 모델 줄 (없으면
--   다른 에이전트의 것, 그것도 없으면 Pinned가 아닌 첫 줄, 맨 위: 거르다 Enter로 Pinned 항목이 골라지지 않게)
-- - 거르기: porchr-nvim 조작은 거르기 줄 없이 열고 Ctrl+F로 켜고 끈다 (끄면 거르는 글은 지운다). 거르기 줄이 없으면 j k 모델, h l effort,
--   gg G 맨 위·아래, H 판 보이기·감추기, q 닫기 (두벌식 자모도: h l은 ㅗ ㅣ). 다른 조작(normal, 조작 플러그인 없음)은 치면 거른다
--   (Claude Code처럼). 지금 에이전트의 목록에 없는 이름을 쓰면 그 글이 그 영역의 맨 아래 줄 (입력한 값: 그대로 넘긴다)
-- - effort 줄은 커서 모델이 받는 것, 고른 것은 머리줄과 같은 색 (Effort*). 권한 줄은 머리줄과 같은 글리프·이름·색 (Permission*): Claude
--   Code가 `default`로 알리는 모드는 `manual` (그 CLI가 `--permission-mode`·모드 바꾸기에 받는 이름이라 고르면 `manual`을 보낸다).
--   고를 모드는 에이전트마다 다르다: 코어가 알린 그 에이전트의 것 (porchr.agents()의 permission_modes)
-- - 지금 값·spec·받아들였지만 다름·턴 끝에 바뀜은 머리줄이 보인다 (이 창에 따로 줄을 두지 않는다)
-- - ↑↓ 모델, ←→ 커서 모델의 effort (그 모델이 받는 것만), Tab·Shift+Tab 권한 모드, Enter 정하기 (porchr.action("session.spec.set")),
--   Esc 닫기. 바꾼 칸만 보낸다: 모델은 커서를 옮겼거나 값을 받아 연 때, effort는 ←→를 눌렀거나 값을 받아 연 때, 권한은 바꿨을 때
-- - 코어의 답: 맞으면 닫는다 (턴 중이면 코어가 턴 끝에 보낸다: 머리줄에 "턴 끝에 바뀜"). 거절이면 엔진이 알리고 창은 남아 그 글을 보인다.
--   일부만 됐으면(엔진이 된 칸과 안 된 칸을 알린다) 닫는다: 머리줄이 실제 값을 보인다
-- - 지금 에이전트를 쓰지 못하고(로그인 안 됨, CLI를 찾지 못함) 고를 다른 에이전트도 없으면 창 전체가 그 안내다. 로그인 안내의 Enter는
--   로그인(동작 agent.login), 셸에서는 porchr login. 그사이 로그인했으면 목록으로 바뀐다. 상태를 모르면(확인 전) 목록. 코어가 에이전트마다의
--   목록을 주지 않으면(옛 코어) 지금 에이전트의 영역만 있다
-- - 창이 열려 있는 동안 줄들이 바뀌면(늦게 온 목록, 로그인, Pinned) 커서는 같은 줄에 남는다. 그 줄이 없어졌으면 다시 골라야 한다: 커서는 같은
--   에이전트의 영역에 두고, 움직이기 전의 Enter는 아무것도 정하지 않는다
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
  no_models_other = L("모델 목록이 아직 없다", "No model list yet"),
  none = L("맞는 모델이 없다", "No matching models"),
  pinned = L("Pinned", "Pinned"),
  versions = L("판", "Versions"),
  versions_more = L("+ 판 %d개 더 (H)", "+ %d more versions (H)"),
  versions_more_typed = L("+ 판 %d개 더 (글자로 찾기)", "+ %d more versions (type to find)"),
  effort = L("effort", "effort"),
  effort_none = L("이 모델은 effort를 받지 않는다", "This model takes no effort"),
  effort_unset = L("(고르지 않음)", "(not chosen)"),
  logged_out = L("로그인 안 됨", "not logged in"),
  login_row = L("로그인", "Log in"),
  permission = L("권한", "permission"),
  sending = L("보내는 중…", "Sending…"),
  hint = L("↑↓ 모델 · ←→ effort · Tab 권한 · Enter 정하기 · Esc 닫기", "↑↓ model · ←→ effort · Tab permission · Enter set · Esc close"),
  hint_nvim = L("j k 모델 · h l effort · Tab 권한 · H 판 · Ctrl+F 거르기 · Enter 정하기 · q 닫기",
    "j k model · h l effort · Tab permission · H versions · Ctrl+F filter · Enter set · q close"),
  hint_nvim_filter = L("↑↓ 모델 · ←→ effort · Tab 권한 · Ctrl+F 거르기 끄기 · Enter 정하기 · Esc 닫기",
    "↑↓ model · ←→ effort · Tab permission · Ctrl+F filter off · Enter set · Esc close"),
  -- 다른 에이전트의 줄 (세션이 없으면 모든 줄): Enter가 하는 일이 다르니 맨 앞에 다른 색으로
  hint_new = L("Enter 새 세션 (%s)", "Enter new session (%s)"),
  hint_untouched = L("Enter 닫기 (먼저 줄을 고른다)", "Enter close (move to a row first)"),
  hint_new_rest = L(" · ↑↓ 모델 · ←→ effort · Tab 권한 · Esc 닫기", " · ↑↓ model · ←→ effort · Tab permission · Esc close"),
  hint_new_rest_nvim = L(" · j k 모델 · h l effort · Tab 권한 · H 판 · Ctrl+F 거르기 · q 닫기",
    " · j k model · h l effort · Tab permission · H versions · Ctrl+F filter · q close"),
  hint_new_rest_nvim_filter = L(" · ↑↓ 모델 · ←→ effort · Tab 권한 · Ctrl+F 거르기 끄기 · Esc 닫기",
    " · ↑↓ model · ←→ effort · Tab permission · Ctrl+F filter off · Esc close"),
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("모델 창 닫기", "Close the model window"),
  key_choose = L("모델 창: 고른 모델·effort·권한으로 정하기 (다른 에이전트면 새 세션)", "Model window: set the chosen model·effort·permission (a new session for another agent)"),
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
local function badge(mode)
  local b = BADGE[mode] or { "⏵", mode, "PermissionDefault" }
  return b[1] .. " " .. b[2], b[3]
end
local function effort_hl(level)
  if level == "low" then return "EffortLow" end
  if level == "medium" then return "EffortMedium" end
  if level == "high" then return "EffortHigh" end
  return "EffortMax"
end

-- 에이전트 이름 머리 줄 (없으면 CLI 이름)
local AGENT_NAME = { claude = "Claude" }

-- 에이전트 영역의 기본 차례. 여기 없는 에이전트는 그 뒤에 이름순
local AGENT_ORDER = { "claude", "codex", "antigravity", "grok" }
if P.opt.agent_order == nil then P.opt.agent_order = { table.unpack(AGENT_ORDER) } end

local M = { text = TEXT, permission_modes = PERMISSION_MODES }

P.hl.set("SpecDiffers", { link = "Warn", default = true })
P.hl.set("SpecLabel", { link = "Dim", default = true })
P.hl.set("SpecAgent", { link = "PickerPrompt", bold = true, default = true })
P.hl.set("SpecNew", { link = "Accent", default = true })
-- 머리줄(statusline)과 같은 이름표: 그 플러그인을 꺼도 이 창의 색이 남게 같은 기본값 (테마·사용자가 정한 것을 덮지 않는다)
for name, link in pairs({ EffortLow = "Dim", EffortMedium = "Normal", EffortHigh = "Warn", EffortMax = "Ok",
  PermissionDefault = "Dim", PermissionAuto = "Warn", PermissionPlan = "Accent", PermissionAcceptEdits = "Info" }) do
  P.hl.set(name, { link = link, default = true })
end
P.hl.set("PermissionDanger", { link = "Error", bold = true, default = true })

-- 창이 열린 동안의 고른 것: 받은 인자, 처음 커서 모델, effort(고른 값·눌렀나), 권한(처음·지금), 새 세션에 고른 것(new: 에이전트마다
-- { effort, perm }), 감춰도 보일 판, 판을 보이나, 보내는 중, 거절 글
local st = { keep = {}, new = {} }

local function status() return P.status() or {} end
local function agents() return P.agents() or {} end

local function model_name(m) return m.display_name or m.value end

-- 보는 세션의 에이전트 (세션이 없으면 기본 에이전트)
local function agent_of() return status().agent or "claude" end
local function no_session() return status().session_id == nil end
local function agent_name(agent) return AGENT_NAME[agent] or C.agent_label(agent) end
local function permission_modes(agent) return (agents()[agent] or {}).permission_modes or PERMISSION_MODES end

-- 그 에이전트의 모델 목록: 보는 세션의 에이전트면 그 세션의 CLI가 알린 것, 없거나 다른 에이전트면 코어가 기억한 마지막 목록
local function models_of(agent)
  if agent == agent_of() then
    local m = P.models() or {}
    if #m > 0 then return m end
  end
  return (agents()[agent] or {}).models or {}
end

-- 그 에이전트를 쓰지 못하는 까닭 (porchr.agents(): 모르면 nil): "missing"(CLI를 찾지 못함)·"login"(로그인 안 됨)
local function problem(agent)
  local a = agents()[agent]
  if not a then return nil end
  if a.found == false then return "missing" end
  if a.login == false then return "login" end
  return nil
end

-- 영역을 둘 에이전트, 옵션 porchr.opt.agent_order의 차례로 (적지 않은 것은 기본 차례, 그 밖은 이름순). 지금 에이전트는 늘. 다른 에이전트는 CLI를
-- 찾지 못했거나 아직 아무것도 모르면(코어가 막 떴다) 두지 않는다. 코어가 어느 에이전트의 목록도 주지 않으면(옛 코어) 지금 에이전트만
local function group_agents()
  local names, rank, n, known = { agent_of() }, {}, 0, false
  for _, s in pairs(agents()) do known = known or #(s.models or {}) > 0 end
  for a, s in pairs(agents()) do
    if known and a ~= names[1] and s.found ~= false and (s.found or s.login ~= nil or #(s.models or {}) > 0) then names[#names + 1] = a end
  end
  local own = P.opt.agent_order
  for _, list in ipairs({ type(own) == "table" and own or {}, AGENT_ORDER }) do
    for _, a in ipairs(list) do
      if not rank[a] then
        n = n + 1
        rank[a] = n
      end
    end
  end
  table.sort(names, function(a, b)
    local x, y = rank[a] or math.huge, rank[b] or math.huge
    if x ~= y then return x < y end
    return a < b
  end)
  return names
end

-- 창 전체를 안내로 바꿀 까닭: 지금 에이전트를 쓰지 못하고 고를 다른 에이전트도 없을 때 그 까닭, 아니면 nil(목록)
function M.guide()
  local agent = agent_of()
  local why = problem(agent)
  if not why then return nil end
  for _, a in ipairs(group_agents()) do
    if a ~= agent and not problem(a) and #models_of(a) > 0 then return nil end
  end
  return why
end

-- 판: 값이 곧 그 CLI가 알린 모델 id (모델 id를 모르면 별칭처럼 늘 보인다)
local function version(m) return m.resolved_model ~= nil and m.value == m.resolved_model end

-- 설정 파일 [[pinned]] (적은 차례, 에이전트가 달라도 한 목록)
local function pinned_list() return (P.pinned and P.pinned()) or {} end

-- 그 Pinned 항목을 고를 수 있나: 지금 에이전트의 것, 아니면 코어가 띄울 수 있고 CLI가 있는 에이전트의 것 (고르면 새 세션)
local function pin_usable(p) return p.agent == agent_of() or (agents()[p.agent] ~= nil and problem(p.agent) ~= "missing") end

-- Pinned 줄의 오른쪽 글: `모델 이름·effort·권한 모드` (적은 칸만). 모델은 그 CLI가 알린 목록에 있으면 모델 줄과 같은 표시 이름, 아니면 적은 값
-- 그대로. 권한은 이름 그대로 (default는 manual)
local function pinned_desc(p)
  local parts = {}
  if p.model then
    local shown = p.model
    for _, m in ipairs(models_of(p.agent)) do
      if m.value == p.model then shown = model_name(m); break end
    end
    parts[#parts + 1] = shown
  end
  if p.effort then parts[#parts + 1] = p.effort end
  if p.permission_mode then parts[#parts + 1] = canon(p.permission_mode) end
  return table.concat(parts, "·")
end

-- 줄의 에이전트, 그 줄에서 Enter가 새 세션을 여나 (다른 에이전트의 줄, 세션이 없으면 모든 줄)
local function row_agent(m) return m.pinned and m.pinned.agent or m.agent end
local function opens_new(m) return m ~= nil and not m.login and (no_session() or row_agent(m) ~= agent_of()) end

-- 줄의 열쇠 (커서를 같은 줄에 다시 둘 때): 지금 에이전트의 모델 줄·입력한 값 줄은 값, 나머지는 모델 값과 겹치지 않게 \1로 시작
-- (Pinned 줄은 이름과 에이전트, 다른 에이전트의 모델 줄은 에이전트와 값, 로그인 줄은 에이전트)
local function row_key(m)
  if not m then return nil end
  if m.pinned then return "\1pin\1" .. m.pinned.name .. "\1" .. m.pinned.agent end
  if m.login then return "\1login\1" .. m.agent end
  if m.agent ~= agent_of() then return "\1model\1" .. m.agent .. "\1" .. m.value end
  return m.value
end

-- 보이는 것: rows = 고를 수 있는 줄 (고를 수 있는 Pinned 줄 { pinned = 항목, desc } → 에이전트 영역마다 별칭 → 보이는 판. 지금 에이전트의
-- 영역 끝에 입력한 값 { value = 글, typed = true }. 로그인 안 된 에이전트는 모델 대신 { login = true }), 줄마다 agent. lines = 그리는 차례
-- ({ row = 번호 } · { head = 조각 줄 } · { dim = 흐린 Pinned 줄 }). 맨 위 Pinned 영역 (머리 줄 Pinned, 띄울 수 없는 에이전트의 항목은
-- 흐린 줄: 커서가 서지 않는다), 그 아래 에이전트 영역들 (머리 줄 Claude …, 영역 사이는 빈 줄). 거르는 글은 모델의 이름·값·설명과 맞대고,
-- 에이전트 이름의 앞부분(세 글자부터)이면 그 영역 모두다. 거르는 글이 지금 에이전트의 어느 값과도 같지 않으면 입력한 값 줄: 거르다 Enter를 누르면 맞은
-- 첫 줄로 간다 (친 글 조각이 모델 이름으로 가지 않게)
local function view_of(w)
  local f = C.trim(w:text())
  local lf = C.lower(f)
  local agent = agent_of()
  local rows, lines = {}, {}
  local function add(m)
    rows[#rows + 1] = m
    lines[#lines + 1] = { row = #rows }
  end
  local function head(...) lines[#lines + 1] = { head = { ... } } end
  local function gap()
    if #lines > 0 then head({ "" }) end
  end
  local exact = false
  local pins = {}
  for _, p in ipairs(pinned_list()) do
    local desc = pinned_desc(p)
    local hay = C.lower(p.name .. " " .. (p.model or "") .. " " .. desc)
    local usable = pin_usable(p)
    if lf == "" or hay:find(lf, 1, true) then pins[#pins + 1] = { pinned = p, desc = desc, dim = not usable } end
    if p.name == f and usable then exact = true end
  end
  if #pins > 0 then
    head({ TEXT.pinned, "SpecAgent" })
    for _, r in ipairs(pins) do
      if r.dim then lines[#lines + 1] = { dim = r } else add(r) end
    end
  end
  -- 에이전트마다 보일 것을 먼저 모은다 (영역이 하나뿐이면 목록이 없을 때 머리 줄을 두지 않는다)
  local groups = {}
  for _, a in ipairs(group_agents()) do
    local g = { agent = a, why = problem(a), aliases = {}, vers = {}, none = false }
    local named = #lf >= 3 and (C.lower(agent_name(a)):sub(1, #lf) == lf or a:sub(1, #lf) == lf)
    if g.why then
      g.shown = lf == "" or named
    else
      local list = models_of(a)
      for _, m in ipairs(list) do
        if a == agent and m.value == f then exact = true end
        local hay = C.lower(m.value .. " " .. (m.display_name or "") .. " " .. (m.description or ""))
        if lf == "" or named or hay:find(lf, 1, true) then
          local r = { agent = a }
          for k, v in pairs(m) do r[k] = v end
          local to = version(m) and g.vers or g.aliases
          to[#to + 1] = r
        end
      end
      g.none = #list == 0 and lf == ""
      g.shown = #g.aliases + #g.vers > 0 or g.none
    end
    if g.shown or a == agent then groups[#groups + 1] = g end
  end
  for _, g in ipairs(groups) do
    -- 별칭이 하나도 없는 목록이면 판을 감추지 않는다 (감출 까닭이 없다)
    local all = st.show_versions or f ~= "" or #g.aliases == 0
    local typed = g.agent == agent and f ~= "" and not exact and g.why ~= "missing"
    if g.shown or typed then
      if g.shown or #groups > 1 then gap() end
      if #g.aliases + #g.vers > 0 or #groups > 1 then
        local name = { agent_name(g.agent), "SpecAgent" }
        if g.why == "login" then head(name, { "  " .. TEXT.logged_out, "SpecDiffers" }) else head(name) end
      end
    end
    if g.shown and g.why == "login" then add({ agent = g.agent, login = true }) end
    if g.shown and g.why == "missing" then head({ "  " .. TEXT.missing_body, "Dim" }) end
    for _, m in ipairs(g.aliases) do add(m) end
    if all and f == "" and #g.vers > 0 then head({ "  " .. TEXT.versions, "Dim" }) end
    local hidden = 0
    for _, m in ipairs(g.vers) do
      if all or st.keep[row_key(m)] then add(m) else hidden = hidden + 1 end
    end
    if hidden > 0 then
      -- H는 거르기 줄이 없을 때만 (거르기 줄이 있으면 글자로 찾는다)
      local more = (NVIM and not w.filter) and TEXT.versions_more or TEXT.versions_more_typed
      head({ "  " .. string.format(more, hidden), "Dim" })
    end
    if typed then add({ agent = agent, value = f, typed = true }) end
    -- 모델 목록이 아직 없다 (Pinned 줄이 있어도 에이전트 영역 자리에). 이름을 써서 넘기는 것은 지금 에이전트만
    if g.none then
      local text = TEXT.no_models_other
      if g.agent == agent then text = NVIM and TEXT.no_models_nvim or TEXT.no_models end
      head({ "  " .. text, "Dim" })
    end
  end
  if #rows == 0 and #lines == 0 then head({ "  " .. TEXT.none, "Dim" }) end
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

-- 처음 커서·거르는 글이 바뀐 뒤의 커서: 지금 에이전트 영역의 맞은 첫 줄, 없으면 다른 에이전트의 맞은 첫 모델 줄, 그것도 없으면 Pinned가 아닌
-- 첫 줄(입력한 값 줄), 맨 위
local function home_row(w)
  local rows, agent = rows_of(w), agent_of()
  local function first(ok)
    for k, m in ipairs(rows) do
      if not m.pinned and ok(m) then return k - 1 end
    end
  end
  return first(function(m) return not m.typed and m.agent == agent end) or first(function(m) return not m.typed and not m.login end)
    or first(function() return true end) or 0
end

-- 줄의 영역: Pinned이거나 에이전트
local function row_area(m) return m and (m.pinned and "\1pin" or m.agent) end

-- 커서를 그 열쇠(row_key)의 줄로. 찾았으면 true. 없으면 area(그 줄이 있던 영역)의 가장 가까운 줄로: 줄 번호만 지키면 다른 에이전트나 Pinned의
-- 줄에 서서 Enter가 새 세션을 연다. 그 영역도 없으면 처음 커서의 줄. area를 주지 않으면 커서는 그대로 (줄 수 안으로)
local function place_cursor(w, key, area)
  local rows = rows_of(w)
  local near
  for k, m in ipairs(rows) do
    if key ~= nil and row_key(m) == key then
      w.cursor = k - 1
      return true
    end
    if area and row_area(m) == area and (not near or math.abs(k - 1 - w.cursor) < math.abs(near - w.cursor)) then near = k - 1 end
  end
  w.cursor = near or area and home_row(w) or math.min(w.cursor, math.max(#rows - 1, 0))
  return false
end

-- 처음 커서의 줄: 받은 값 → spec → 에이전트가 알린 모델 (목록의 값·실제 id와 맞대어). 받은 값이 지금 에이전트의 목록에 없고 Pinned 이름이나 다른
-- 에이전트의 모델 값이면 그 줄. 돌려주는 것: 줄의 열쇠 (모르면 nil), 이름으로 댄 지금 에이전트 밖의 줄인가, 찾지 못한 값
local function first_key()
  local s = status()
  local given, agent = st.args_model, agent_of()
  local want = given or (s.spec or {}).model
  local list = models_of(agent)
  if want then
    for _, m in ipairs(list) do
      if m.value == want then return want, false, nil end
    end
  elseif s.model then
    for _, m in ipairs(list) do
      if not version(m) and m.resolved_model == s.model then return m.value, false, nil end
    end
    for _, m in ipairs(list) do
      if m.value == s.model or m.resolved_model == s.model then return m.value, false, nil end
    end
  end
  if given then
    local pin
    for _, p in ipairs(pinned_list()) do
      if p.name == given and pin_usable(p) and (not pin or p.agent == agent) then pin = p end
    end
    if pin then return row_key({ pinned = pin }), true, nil end
    for _, a in ipairs(group_agents()) do
      for _, m in ipairs((not problem(a) and a ~= agent) and models_of(a) or {}) do
        if m.value == given then return row_key({ agent = a, value = given }), true, nil end
      end
    end
  end
  return want, false, want
end

-- 커서를 처음 줄에 두고 그 줄을 창을 연 자리로 삼는다: 움직이기 전의 Enter가 고른 적 없는 것을 정하지 않게 (창을 열 때, 열어 둔 채 줄들이
-- 바뀌어 커서가 있던 줄이 없어졌을 때)
local function go_home(w)
  local key, named = first_key()
  -- 감춰도 보일 판
  if key then st.keep[key] = true end
  w.cursor = home_row(w)
  local found = key ~= nil and place_cursor(w, key)
  local m = cursor_model(w)
  st.model0 = m and m.value
  st.cursor_key, st.cursor_area = row_key(m), row_area(m)
  st.open_key, st.placed, st.moved = st.cursor_key, true, named and found
end

-- 아직 고르지 않은 줄인가: 창을 연 자리의 Pinned 줄·다른 에이전트의 줄에서 움직이지 않았다 (지금 에이전트의 목록이 없을 때). Enter는 닫기만
-- (열자마자 Enter로 그것이 정해지지 않게. 누른 줄은 고른 것)
local function untouched(w, m) return m ~= nil and (m.pinned ~= nil or m.agent ~= agent_of()) and not st.moved and not w.hold end

-- 줄들의 지문: Pinned 목록, 영역마다 로그인과 모델 (그사이 바뀌었으면 그리기 전에 커서를 같은 줄에 다시 둔다: on_ui 차례에 기대지 않게)
local function rows_fp()
  local t = {}
  for _, p in ipairs(pinned_list()) do
    t[#t + 1] = table.concat({ p.name, p.agent, p.model or "", p.effort or "", p.permission_mode or "", tostring(pin_usable(p)) }, "\1")
  end
  for _, a in ipairs(group_agents()) do
    t[#t + 1] = a .. "\1" .. (problem(a) or "")
    for _, m in ipairs(models_of(a)) do t[#t + 1] = m.value end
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
  if m and m.login then return { head, { "-", "Dim" } } end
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

-- 권한 줄: 머리줄과 같은 글리프·이름·색. perm이 처음 모드(from)와 다르면 처음 모드 → perm. 새 세션인데 고르지 않았으면 그렇다고 (그 에이전트에
-- 정해 둔 모드로 뜨고, 정한 적이 없으면 엔진이 묻는다)
local function permission_line(width, from, perm, new)
  local parts = { label(TEXT.permission) }
  if from and perm ~= from then
    local t0, h0 = badge(from)
    parts[#parts + 1] = { t0, h0 }
    parts[#parts + 1] = { " → ", "Dim" }
  end
  if perm then
    local t, h = badge(perm)
    parts[#parts + 1] = { t, h }
  else
    parts[#parts + 1] = { new and TEXT.effort_unset or "-", "Dim" }
  end
  return fit(parts, width)
end

-- 새 세션에 고른 것 (에이전트마다 따로: 다른 영역에 다녀와도 남는다)
local function new_pick(agent)
  st.new[agent] = st.new[agent] or {}
  return st.new[agent]
end

-- 커서 줄의 effort·권한 줄이 보이는 값: effort의 모델, effort, 처음 권한, 권한. Pinned 줄이면 그 항목의 값이고 적지 않은 칸은 지금 값(그 칸은
-- 바꾸지 않는다), 새 세션이면 고르지 않은 것이다. effort 단계는 그 항목의 모델(적지 않았으면 spec 모델)이 그 CLI가 알린 목록에 있으면 그
-- 모델이 받는 것
local function chosen_of(m)
  local new = opens_new(m)
  if m and m.login then return m, nil, nil, nil end
  if m and m.pinned then
    local p, s = m.pinned, status()
    local sp = not new and s.spec or {}
    local value, target = p.model or sp.model, nil
    for _, x in ipairs(models_of(p.agent)) do
      if value and x.value == value then target = x; break end
    end
    local perm = p.permission_mode and canon(p.permission_mode)
    if new then return target, p.effort, nil, perm end
    return target, p.effort or sp.effort or s.effort, st.perm0, perm or st.perm0
  end
  if new then
    local n = new_pick(m.agent)
    return m, n.effort, nil, n.perm
  end
  return m, st.effort, st.perm0, st.perm
end

local function row_name(m)
  if m.pinned then return m.pinned.name end
  if m.login then return TEXT.login_row end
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

local function login_command(agent) return string.format(TEXT.login_shell, agent == "claude" and "" or " --agent " .. agent) end

-- 모델 줄: 이름과 설명 (없으면 표시 이름과 다른 값). 로그인 줄은 셸에서 하는 법
local function model_line(m, selected, current, width, name_w)
  if m.login then return name_desc_line(row_name(m), login_command(m.agent), selected, nil, false, width, name_w) end
  local desc = m.description or (m.display_name and m.display_name ~= m.value and m.value) or ""
  return name_desc_line(row_name(m), desc, selected, current and "PickerCurrent" or nil, false, width, name_w)
end

-- Pinned 줄: 왼쪽 이름, 오른쪽 `모델 이름·effort·권한 모드`
local function pinned_line(r, selected, dim, width, name_w)
  return name_desc_line(r.pinned.name, r.desc, selected, nil, dim, width, name_w)
end

-- 안내 줄의 조각들 (m은 커서 줄)
local function hint(w, m, width)
  local function plain(text) return { { trunc(text, width), "FloatHint" } } end
  local filter = w.filter
  if st.guide == "login" then return plain(NVIM and TEXT.hint_login_nvim or TEXT.hint_login) end
  if st.guide == "missing" then return plain(NVIM and TEXT.hint_missing_nvim or TEXT.hint_missing) end
  if st.sending then return plain(TEXT.sending) end
  if m and m.login and not untouched(w, m) then return plain((NVIM and not filter) and TEXT.hint_login_nvim or TEXT.hint_login) end
  if opens_new(m) or untouched(w, m) then
    local enter = trunc(untouched(w, m) and TEXT.hint_untouched or string.format(TEXT.hint_new, agent_name(row_agent(m))), width)
    local rest = NVIM and (filter and TEXT.hint_new_rest_nvim_filter or TEXT.hint_new_rest_nvim) or TEXT.hint_new_rest
    return { { enter, "SpecNew" }, { trunc(rest, sat(width - W(enter))), "FloatHint" } }
  end
  if not NVIM then return plain(TEXT.hint) end
  return plain(filter and TEXT.hint_nvim_filter or TEXT.hint_nvim)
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
    -- 줄들이 지난번 그린 뒤 바뀌었으면(Pinned 목록, 늦게 온 모델 목록, 로그인) 커서를 먼저 같은 줄에 (같은 고리의 다른 on_ui가 먼저 그려도).
    -- 그 줄이 없어졌으면 다시 골라야 한다: 움직이지 않았으면 처음 줄로, 움직였으면 같은 영역의 가까운 줄로 가되 거기를 연 자리로 삼는다
    local fp = rows_fp()
    if st.rows_fp ~= fp then
      local before = st.rows_fp
      st.rows_fp = fp
      local same = before == nil or place_cursor(w, st.cursor_key, st.cursor_area)
      local at = cursor_model(w)
      if before ~= nil and not st.moved then
        -- 다른 에이전트의 줄에 서 있던 것은 지금 에이전트의 목록이 없어서다: 왔으면 거기로
        if not same or at and not at.pinned and at.agent ~= agent_of() then go_home(w) end
      elseif not same then
        st.open_key, st.model0, st.moved, w.hold = row_key(at), at and at.value, false, false
      elseif at and at.typed then
        -- 치던 글에 맞는 지금 에이전트의 모델이 이제 있으면 그리로 (거르다 Enter는 맞은 첫 줄)
        local home = home_row(w)
        if row_area(rows_of(w)[home + 1]) == agent_of() then w.cursor = home end
      end
    end
    local rows, lines = view_of(w)
    w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
    local m = rows[w.cursor + 1]
    -- 커서 줄 (위에 줄이 늘고 줄어도 같은 줄에 다시 둔다), 창을 연 자리에서 움직였나 (마우스로 누른 줄도 고른 것: w.hold)
    st.cursor_key, st.cursor_area = row_key(m), row_area(m)
    if st.placed and (st.cursor_key ~= st.open_key or w.hold) then st.moved = true end
    -- 모델 줄이 지금 spec이면 표시
    local cur_value = (s.spec and s.spec.model) or nil
    -- effort·권한 줄: Pinned 줄이면 그 항목의 값 (고치지 않는다), 아니면 고른 것
    local target, eff, from, perm = chosen_of(m)
    local tail = { { { "" } }, effort_line(target, inner, eff), permission_line(inner, from, perm, opens_new(m)), { { "" } } }
    if st.error then tail[#tail + 1] = { { trunc(st.error, inner), "SpecDiffers" } } end
    tail[#tail + 1] = hint(w, m, inner)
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
          local current = cur_value ~= nil and r.agent == agent_of() and r.value == cur_value
          line = model_line(r, l.row - 1 == w.cursor, current, inner, name_w)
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
    if untouched(w, m) then return w:close() end
    if m and m.login then
      w:close()
      return P.action("agent.login", { agent = m.agent })
    end
    local s = status()
    local sp = s.spec or {}
    local args = {}
    if opens_new(m) then return M.start(w, m) end
    if m and m.pinned then
      -- Pinned 줄: 그 항목에 적은 칸 가운데 지금과 다른 칸만 (모델·effort는 세션 spec과, 권한은 지금 모드와 맞댄다)
      local p = m.pinned
      if p.model and p.model ~= sp.model then args.model = p.model end
      if p.effort and p.effort ~= sp.effort then args.effort = p.effort end
      local pm = p.permission_mode and canon(p.permission_mode)
      if pm and pm ~= st.perm0 then args.permission_mode = pm end
      return M.send(w, args)
    end
    -- 모델: 고른 것(커서를 옮겼거나 값을 받아 열었다)이 spec과 다를 때. spec이 없으면 처음 커서 모델(에이전트가 알린 모델)과도 달라야 한다
    if m and (st.moved or st.args_model == m.value) and m.value ~= sp.model and (sp.model ~= nil or st.args_model or m.value ~= st.model0) then args.model = m.value end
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

-- 그 줄의 에이전트·모델·effort·권한 모드로 새 세션 (지금 세션의 폴더에, 지금 window에 열린다. 보던 세션은 그대로). 고르지 않은 칸은 넘기지
-- 않는다: 코어가 설정대로 정한다
function M.start(w, m)
  local args = { agent = row_agent(m) }
  if m.pinned then
    args.model, args.effort = m.pinned.model, m.pinned.effort
    args.permission_mode = m.pinned.permission_mode and canon(m.pinned.permission_mode)
  else
    local n, lv = new_pick(m.agent), levels(m)
    args.model, args.permission_mode = m.value, n.perm
    if n.effort and (has(lv, n.effort) or #lv == 0 and m.typed) then args.effort = n.effort end
  end
  w:close()
  P.action("session.new", args)
end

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
  if m and (m.pinned or m.login) then return end
  local lv = levels(m)
  if #lv == 0 then return end
  if opens_new(m) then
    local n = new_pick(m.agent)
    n.effort = lv[math.min(math.max((has(lv, n.effort) or (d > 0 and 0 or #lv + 1)) + d, 1), #lv)]
    st.moved = true
    return w:render()
  end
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
  if m and (m.pinned or m.login) then return end
  if opens_new(m) then
    -- 고르지 않음에서 시작해 한 바퀴 돌면 다시 고르지 않음
    local n, modes = new_pick(m.agent), permission_modes(m.agent)
    local i = ((has(modes, n.perm) or 0) + d) % (#modes + 1)
    n.perm = modes[i]
    st.moved = true
    return w:render()
  end
  local modes = permission_modes(agent_of())
  local i = has(modes, st.perm) or 0
  i = ((i - 1 + d) % #modes) + 1
  st.perm = modes[i]
  w:render()
end

-- 판 보이기·감추기 (커서는 같은 줄에, 감춰지면 가까운 줄로)
function M.toggle_versions(w)
  local m = cursor_model(w)
  st.show_versions = not st.show_versions
  place_cursor(w, row_key(m), row_area(m))
  w:render()
end

-- 거르기 줄 켜기·끄기 (끄면 거르는 글은 지운다. 커서는 같은 모델에: 거르다 찾은 판이면 감춰도 그 줄은 남긴다)
function M.toggle_filter(w)
  if st.guide then return end
  local m = cursor_model(w)
  if m and not m.typed and not m.pinned and not m.login and w.filter then st.keep[row_key(m)] = true end
  w:set_filter(not w.filter)
  place_cursor(w, row_key(m), row_area(m))
  w:render()
end

-- 안내 창: 로그인 안 됨·CLI 없음 (거르기 줄 없이, 글은 창 폭에 감는다)
function M.render_guide(w)
  local sw, sh = C.screen()
  local width = math.min(math.max(sat(sw - 4), 24), 72)
  local inner = sat(width - 4)
  local a = agents()[agent_of()] or {}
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
    para(login_command(agent), "Dim")
    if st.checking then para(TEXT.login_checking, "Dim") end
  end
  out[#out + 1] = { { "" } }
  if st.error then para(st.error, "SpecDiffers") end
  out[#out + 1] = hint(w, nil, inner)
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
    st = { id = seq, args = args, guide = guide, keep = {}, new = {}, checking = guide == "login" and recheck ~= false }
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
    -- 세션이 없으면 받은 effort는 새 세션의 것
    new = { [agent_of()] = no_session() and { effort = args.effort } or nil },
    show_versions = false,
    rows_fp = rows_fp(),
  }
  st.perm = st.perm0
  -- 감춰도 보일 판: spec·받은 값 (처음 커서의 것은 go_home이)
  if sp.model then st.keep[sp.model] = true end
  if args.model then st.keep[args.model] = true end
  -- 처음 커서 (first_key), 모르면 에이전트 영역의 첫 줄. 받은 값이나 spec이 목록에 없으면 거르는 글로 (입력한 값 줄: 사용자가 그 이름을 적었다)
  local _, _, missing = first_key()
  local text = missing or ""
  -- porchr-nvim 조작은 거르기 줄 없이 연다 (받은 값이 목록에 없으면 그 글을 보이려고 켠다)
  picker.filter = (not NVIM) or text ~= ""
  picker:open(text)
  picker.top = 0
  go_home(picker)
  picker:render()
  -- 로그인 안 된 에이전트의 영역이 있으면 그사이 로그인했는지 코어에 다시 묻는다 (바뀌면 on_ui("agents")로 다시 그린다)
  if recheck ~= false then
    for _, a in ipairs(group_agents()) do
      if problem(a) == "login" then P.fetch("agent_check", { agent = a }, function() end) end
    end
  end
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
