-- porchr-code pickers: 세션의 모델·effort·권한 모드 창 "session_spec" (동작 session.spec, 플러그인 API 3)
--
-- porchr가 띄우는 에이전트 CLI에 넘기는 모델·effort·권한 모드(세션 spec)를 고른다. 입력창 `/model [값]`·`/effort [값]`도 에이전트에
-- 보내지 않고 이 동작이다 (slash.lua의 표, `{ model }`·`{ effort }`: 그 값을 골라 둔 채로 연다). 키로는 조작 플러그인이 묶는다 (porchr-nvim <leader>bm).
--
-- - 목록은 에이전트 CLI가 알린 모델 그대로 (porchr.models(): 이름·설명, 모델마다 받는 effort). porchr가 모델 목록을 따로 들고 있지 않다.
--   에이전트 이름 머리 줄(Claude) 아래 별칭(그 값이 가리키는 모델 id가 따로 있다: default·opus·sonnet …)은 늘 보이고, 고정 판(값이 곧 그
--   CLI가 알린 모델 id: claude-opus-4-8 …)은 감춰 두었다가 보이고 감춘다 (porchr-nvim 조작 H). 가르는 것은 이름이 아니라 값과 모델 id다.
--   spec·받은 값·처음 커서의 모델이 고정 판이면 감춰도 그 줄은 보인다. 거르는 글이 있으면 고정 판까지 거른다
-- - 거르기: porchr-nvim 조작은 거르기 줄 없이 열고 Ctrl+F로 켜고 끈다 (끄면 거르는 글은 지운다). 거르기 줄이 없으면 j k 모델, h l effort,
--   gg G 맨 위·아래, H 고정 판 보이기·감추기, q 닫기 (두벌식 자모도: h l은 ㅗ ㅣ). 다른 조작(normal, 조작 플러그인 없음)은 치면 거른다
--   (Claude Code처럼). 목록에 없는 이름을 쓰면 그 글이 맨 아래 줄 (입력한 값: 그대로 넘긴다)
-- - effort 줄은 커서 모델이 받는 것, 고른 것은 머리줄과 같은 색 (Effort*). 권한 줄은 머리줄과 같은 글리프·이름·색 (Permission*): Claude
--   Code가 `default`로 알리는 모드는 `manual` (그 CLI가 `--permission-mode`·모드 바꾸기에 받는 이름이라 고르면 `manual`을 보낸다)
-- - 지금 값·spec·받아들였지만 다름·턴 끝에 바뀜은 머리줄이 보인다 (이 창에 따로 줄을 두지 않는다)
-- - ↑↓ 모델, ←→ 커서 모델의 effort (그 모델이 받는 것만), Tab·Shift+Tab 권한 모드, Enter 정하기 (porchr.action("session.spec.set")),
--   Esc 닫기. 바꾼 칸만 보낸다: 모델은 커서를 옮겼거나 값을 받아 연 때, effort는 ←→를 눌렀거나 값을 받아 연 때, 권한은 바꿨을 때
-- - 코어의 답: 맞으면 닫는다 (턴 중이면 코어가 턴 끝에 보낸다: 머리줄에 "턴 끝에 바뀜"). 거절이면 엔진이 알리고 창은 남아 그 글을 보인다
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
  pinned = L("고정 판", "Pinned versions"),
  pinned_more = L("+ 고정 판 %d개 (H)", "+ %d pinned versions (H)"),
  pinned_more_typed = L("+ 고정 판 %d개 (글자로 찾기)", "+ %d pinned versions (type to find)"),
  effort = L("effort", "effort"),
  effort_none = L("이 모델은 effort를 받지 않는다", "This model takes no effort"),
  effort_unset = L("(고르지 않음)", "(not chosen)"),
  permission = L("권한", "permission"),
  sending = L("보내는 중…", "Sending…"),
  hint = L("↑↓ 모델 · ←→ effort · Tab 권한 · Enter 정하기 · Esc 닫기", "↑↓ model · ←→ effort · Tab permission · Enter set · Esc close"),
  hint_nvim = L("j k 모델 · h l effort · Tab 권한 · H 고정 판 · Ctrl+F 거르기 · Enter 정하기 · q 닫기",
    "j k model · h l effort · Tab permission · H pinned · Ctrl+F filter · Enter set · q close"),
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
  key_extra = L("모델 창: effort·권한 고르기, 고정 판, 거르기 줄", "Model window: choose effort·permission, pinned versions, filter line"),
  -- 로그인 안 됨·CLI 없음 안내 (창 전체)
  login_title = L("%s에 로그인하지 않았다", "%s is not logged in"),
  login_body = L("로그인한 뒤에 모델·effort·권한을 고른다", "Log in first, then choose the model, effort and permission"),
  login_enter = L("Enter  로그인", "Enter  log in"),
  login_key = L(" (%s)", " (%s)"),
  login_shell = L("셸에서: porchr login", "In a shell: porchr login"),
  login_checking = L("로그인을 다시 보는 중…", "Checking the login again…"),
  missing_title = L("%s(%s)를 찾지 못했다", "Couldn't find %s (%s)"),
  missing_body = L("설치했는지, 코어의 PATH에 있는지 확인", "Check that it is installed and on the core's PATH"),
  hint_login = L("Enter 로그인 · Esc 닫기", "Enter log in · Esc close"),
  hint_login_nvim = L("Enter 로그인 · q 닫기", "Enter log in · q close"),
  hint_missing = L("Esc 닫기", "Esc close"),
  hint_missing_nvim = L("q 닫기", "q close"),
}

-- 권한 모드: Claude Code 터미널의 Shift+Tab 차례 (`default`는 그 CLI가 받는 이름 manual. 받지 않는 모드면 코어가 거절 글을 돌려준다)
local PERMISSION_MODES = { "manual", "acceptEdits", "plan", "bypassPermissions", "auto" }

-- 머리줄(statusline)과 같은 권한 모드 글리프·이름·이름표, effort 이름표
local BADGE = {
  manual = { "⏸", "manual", "PermissionDefault" },
  auto = { "⏵⏵", "auto", "PermissionAuto" },
  plan = { "⏸", "plan", "PermissionPlan" },
  acceptEdits = { "⏵⏵", "acceptEdits", "PermissionAcceptEdits" },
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

-- 에이전트 이름 머리 줄, 안내 글의 CLI 이름
local AGENT_NAME = { claude = "Claude" }
local CLI_NAME = { claude = "Claude Code" }

local M = { text = TEXT, permission_modes = PERMISSION_MODES }

P.hl.set("SpecDiffers", { link = "Warn", default = true })
P.hl.set("SpecLabel", { link = "Dim", default = true })
P.hl.set("SpecAgent", { link = "PickerPrompt", bold = true, default = true })
-- 머리줄(statusline)과 같은 이름표: 그 플러그인을 꺼도 이 창의 색이 남게 같은 기본값 (테마·사용자가 정한 것을 덮지 않는다)
for name, link in pairs({ EffortLow = "Dim", EffortMedium = "Normal", EffortHigh = "Warn", EffortMax = "Ok",
  PermissionDefault = "Dim", PermissionAuto = "Warn", PermissionPlan = "Accent", PermissionAcceptEdits = "Info" }) do
  P.hl.set(name, { link = link, default = true })
end
P.hl.set("PermissionDanger", { link = "Error", bold = true, default = true })

-- 창이 열린 동안의 고른 것: 받은 인자, 처음 커서 모델, effort(고른 값·눌렀나), 권한(처음·지금), 감춰도 보일 고정 판, 고정 판을 보이나,
-- 보내는 중, 거절 글
local st = { keep = {} }

local function models() return P.models() or {} end
local function status() return P.status() or {} end

local function model_name(m) return m.display_name or m.value end

-- 보는 세션의 에이전트와 그 CLI 상태 (porchr.agents(): 모르면 nil)
local function agent_of() return status().agent or "claude" end
local function agent_status() return (P.agents() or {})[agent_of()] end

-- 창 전체를 안내로 바꿀 까닭: "missing"(CLI를 찾지 못함)·"login"(로그인 안 됨)·nil(목록)
function M.guide()
  local a = agent_status()
  if not a then return nil end
  if a.found == false then return "missing" end
  if a.login == false then return "login" end
  return nil
end

-- 고정 판: 값이 곧 그 CLI가 알린 모델 id (모델 id를 모르면 별칭처럼 늘 보인다)
local function pinned(m) return m.resolved_model ~= nil and m.value == m.resolved_model end

-- 보이는 것: rows = 고를 수 있는 줄 (별칭 → 보이는 고정 판 → 입력한 값 { value = 글, typed = true }), lines = 그리는 차례
-- ({ row = 번호 } 또는 { head = 조각 줄 }). 거르는 글이 목록의 어느 값과도 같지 않으면 맨 아래에 입력한 값 줄: 거르다 Enter를 누르면
-- 맞은 첫 모델로 간다 (친 글 조각이 모델 이름으로 가지 않게). 맞는 모델이 없으면 그 줄 하나
local function view_of(w)
  local f = C.trim(w:text())
  local lf = C.lower(f)
  local aliases, pins, exact = {}, {}, false
  for _, m in ipairs(models()) do
    if m.value == f then exact = true end
    local hay = C.lower(m.value .. " " .. (m.display_name or "") .. " " .. (m.description or ""))
    if lf == "" or hay:find(lf, 1, true) then
      if pinned(m) then pins[#pins + 1] = m else aliases[#aliases + 1] = m end
    end
  end
  -- 별칭이 하나도 없는 목록이면 고정 판을 감추지 않는다 (감출 까닭이 없다)
  local all = st.show_pinned or f ~= "" or #aliases == 0
  local rows, lines, hidden = {}, {}, 0
  local function add(m)
    rows[#rows + 1] = m
    lines[#lines + 1] = { row = #rows }
  end
  if #aliases + #pins > 0 then
    local s = status()
    lines[#lines + 1] = { head = { { AGENT_NAME[s.agent or "claude"] or s.agent or "", "SpecAgent" } } }
  end
  for _, m in ipairs(aliases) do add(m) end
  if all and f == "" and #pins > 0 then lines[#lines + 1] = { head = { { "  " .. TEXT.pinned, "Dim" } } } end
  for _, m in ipairs(pins) do
    if all or st.keep[m.value] then add(m) else hidden = hidden + 1 end
  end
  if hidden > 0 then
    -- H는 거르기 줄이 없을 때만 (거르기 줄이 있으면 글자로 찾는다)
    local more = (NVIM and not w.filter) and TEXT.pinned_more or TEXT.pinned_more_typed
    lines[#lines + 1] = { head = { { "  " .. string.format(more, hidden), "Dim" } } }
  end
  if f ~= "" and not exact then add({ value = f, typed = true }) end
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

-- 커서를 그 값의 줄로 (없으면 그대로, 줄 수 안으로)
local function place_cursor(w, value)
  local rows = rows_of(w)
  for k, m in ipairs(rows) do
    if value ~= nil and m.value == value then
      w.cursor = k - 1
      return
    end
  end
  w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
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

-- effort 줄: 커서 모델이 받는 것을 차례로, 고른 것은 [ ]와 머리줄의 effort 색
local function effort_line(m, width)
  local lv = levels(m)
  local head = label(TEXT.effort)
  if m and not m.typed and #lv == 0 then return { head, { TEXT.effort_none, "Dim" } } end
  if #lv == 0 then
    -- 입력한 값 줄: 받는 effort를 모른다 (고른 값이 있으면 그대로 보인다)
    return { head, { st.effort or TEXT.effort_unset, st.effort and effort_hl(st.effort) or "Dim" } }
  end
  local parts = { head }
  for i, l in ipairs(lv) do
    if i > 1 then parts[#parts + 1] = { " · ", "Dim" } end
    if l == st.effort then parts[#parts + 1] = { "[" .. l .. "]", effort_hl(l) } else parts[#parts + 1] = { l, "Dim" } end
  end
  if not has(lv, st.effort) then parts[#parts + 1] = { "  " .. TEXT.effort_unset, "Dim" } end
  return fit(parts, width)
end

-- 권한 줄: 머리줄과 같은 글리프·이름·색. 바꿨으면 처음 모드 → 고른 모드
local function permission_line(width)
  local parts = { label(TEXT.permission) }
  if st.perm0 and st.perm ~= st.perm0 then
    local t0, h0 = badge(st.perm0)
    parts[#parts + 1] = { t0, h0 }
    parts[#parts + 1] = { " → ", "Dim" }
  end
  if st.perm then
    local t, h = badge(st.perm)
    parts[#parts + 1] = { t, h }
  else
    parts[#parts + 1] = { "-", "Dim" }
  end
  return fit(parts, width)
end

local function row_name(m) return m.typed and (m.value .. " " .. TEXT.typed) or model_name(m) end

-- 모델 줄: 이름 칸(name_w, 줄마다 같게)과 설명 (없으면 표시 이름과 다른 값)
local function model_line(m, selected, current, width, name_w)
  local c = { { selected and "❯ " or "  ", "PickerCursor" } }
  local name = trunc(row_name(m), name_w)
  c[#c + 1] = { name, current and "PickerCurrent" or (selected and { bold = true } or nil) }
  local desc = m.description or (m.display_name and m.display_name ~= m.value and m.value) or ""
  if desc ~= "" then
    local pad = string.rep(" ", sat(name_w - W(name)) + 2)
    c[#c + 1] = { trunc(pad .. desc, sat(width - 2 - W(name))), "Dim" }
  end
  return c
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
  render = function(w)
    if st.guide then return M.render_guide(w) end
    local sw, sh = C.screen()
    local width = math.min(math.max(sat(sw - 4), 24), 100)
    local inner = sat(width - 4)
    local s = status()
    local rows, lines = view_of(w)
    w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
    local m = rows[w.cursor + 1]
    -- 모델 줄이 지금 spec이면 표시
    local cur_value = (s.spec and s.spec.model) or nil
    local tail = { { { "" } }, effort_line(m, inner), permission_line(inner), { { "" } } }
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
    while top > 0 and lines[top].head and ci - top < list_h do top = top - 1 end
    w.top = math.max(math.min(top, sat(#lines - list_h)), 0)
    local out = {}
    if #rows == 0 then
      out[#out + 1] = { { "  " .. (#models() == 0 and (NVIM and TEXT.no_models_nvim or TEXT.no_models) or TEXT.none), "Dim" } }
    end
    -- 이름 칸: 가장 긴 이름, 폭의 절반까지
    local name_w = 1
    for _, r in ipairs(rows) do name_w = math.max(name_w, W(row_name(r))) end
    name_w = math.min(name_w, math.max(math.floor(sat(inner - 2) / 2), 12))
    local shown = 0
    for i = w.top + 1, math.min(w.top + list_h, #lines) do
      local l = lines[i]
      if l.head then
        out[#out + 1] = l.head
      else
        local r = rows[l.row]
        local line = model_line(r, l.row - 1 == w.cursor, cur_value ~= nil and r.value == cur_value, inner, name_w)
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
    -- 모델: 커서 모델이 spec과 다를 때. spec이 없으면 처음 커서 모델(에이전트가 알린 모델)에서 옮겼거나 값을 받아 연 때만
    if m and m.value ~= sp.model and (sp.model ~= nil or st.args_model or m.value ~= st.model0) then args.model = m.value end
    -- effort: 고른 것이 그 모델이 받는 것일 때만 (모르는 모델이면 고른 그대로)
    if st.effort and st.effort_touched and st.effort ~= sp.effort then
      local lv = levels(m)
      if #lv == 0 and (not m or m.typed) or has(lv, st.effort) then args.effort = st.effort end
    end
    -- 모델을 바꾸면 코어가 spec의 effort를 다시 보낸다 (effort를 고르지 않았으면 모델만)
    if st.perm and st.perm ~= st.perm0 then args.permission_mode = st.perm end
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
      keys["H"] = browse(function(w) M.toggle_pinned(w) end)
      keys["<C-f>"] = function(w) M.toggle_filter(w) end
    end
    return keys
  end)(),
})
M.picker = picker

-- effort를 커서 모델이 받는 것 가운데 한 칸 옮긴다 (고른 것이 없거나 받지 않는 값이면 지금 값에서, 없으면 첫 칸부터)
function M.step_effort(w, d)
  if st.guide then return end
  local m = cursor_model(w)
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

function M.step_permission(w, d)
  if st.guide then return end
  local i = has(PERMISSION_MODES, st.perm) or 0
  i = ((i - 1 + d) % #PERMISSION_MODES) + 1
  st.perm = PERMISSION_MODES[i]
  w:render()
end

-- 고정 판 보이기·감추기 (커서는 같은 모델에, 감춰지면 가까운 줄로)
function M.toggle_pinned(w)
  local m = cursor_model(w)
  st.show_pinned = not st.show_pinned
  place_cursor(w, m and m.value)
  w:render()
end

-- 거르기 줄 켜기·끄기 (끄면 거르는 글은 지운다. 커서는 같은 모델에: 거르다 찾은 고정 판이면 감춰도 그 줄은 남긴다)
function M.toggle_filter(w)
  if st.guide then return end
  local m = cursor_model(w)
  if m and not m.typed and w.filter then st.keep[m.value] = true end
  w:set_filter(not w.filter)
  place_cursor(w, m and m.value)
  w:render()
end

-- 안내 창: 로그인 안 됨·CLI 없음 (거르기 줄 없이, 글은 창 폭에 감는다)
function M.render_guide(w)
  local sw, sh = C.screen()
  local width = math.min(math.max(sat(sw - 4), 24), 72)
  local inner = sat(width - 4)
  local a = agent_status() or {}
  local agent = agent_of()
  local name = CLI_NAME[agent] or agent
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
    para(TEXT.login_shell, "Dim")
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
    show_pinned = false,
  }
  st.perm = st.perm0
  -- 처음 커서: 받은 값 → spec → 에이전트가 알린 모델 (목록의 값·실제 id와 맞대어). 받은 값이 목록에 없으면 거르는 글로 (입력한 값 줄)
  local want = args.model or sp.model
  local list = models()
  local at
  for _, m in ipairs(list) do
    if want and m.value == want then at = m; break end
  end
  if not at and not want and s.model then
    for _, m in ipairs(list) do
      if not pinned(m) and m.resolved_model == s.model then at = m; break end
    end
    for _, m in ipairs(list) do
      if not at and (m.value == s.model or m.resolved_model == s.model) then at = m end
    end
  end
  -- 감춰도 보일 고정 판: spec·받은 값·처음 커서
  if sp.model then st.keep[sp.model] = true end
  if want then st.keep[want] = true end
  if at then st.keep[at.value] = true end
  local text = (want and not at) and want or ""
  -- porchr-nvim 조작은 거르기 줄 없이 연다 (받은 값이 목록에 없으면 그 글을 보이려고 켠다)
  picker.filter = (not NVIM) or text ~= ""
  picker:open(text)
  picker.top = 0
  if text ~= "" then
    -- 받은 값이 목록에 없으면 그 값(입력한 값 줄, 맨 아래)에 커서: 사용자가 그 이름을 적었다
    picker.cursor = math.max(#rows_of(picker) - 1, 0)
  else
    picker.cursor = 0
    place_cursor(picker, at and at.value)
  end
  picker:render()
  local m = cursor_model(picker)
  st.model0 = m and m.value
end

P.action.register("session.spec", function(ctx)
  if picker:is_open() then return picker:close() end
  M.open(ctx and ctx.args)
end, { desc = L("모델·effort·권한 모드 (세션 spec)", "Model·effort·permission mode (session spec)"), count = false })

-- spec·알린 값이 바뀌면 다시 그린다 (권한 모드의 처음 값은 연 때 것)
P.on_ui("status", function() picker:render() end)

-- 에이전트 CLI 상태가 바뀌면: 안내와 목록이 바뀌어야 하면 받은 인자 그대로 다시 연다 (로그인했다 → 목록, 로그인 안 됨을 알렸다 → 안내)
P.on_ui("agents", function()
  if not picker:is_open() then return end
  if M.guide() == st.guide then return picker:render() end
  local args = st.args
  picker:close()
  M.open(args, false)
end)

return M
