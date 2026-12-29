-- porchr-code statusline의 줄 규칙: 머리줄·진행 줄·작업 줄·sub 줄·바닥 안내 줄을 조각 줄로 만든다 (그리기·이벤트는 init.lua).
-- 받은 값(porchr.status()·usage()·sessions()·state())을 고치지 않고 표현만 정한다. 조각 = { 글, 이름표 }
local M = {}

-- 도는 아이콘 (점자 스피너, 한 방향으로 돈다, 80ms마다. 엔진의 다른 도는 아이콘과 같은 칸·같은 시작)
M.SPIN = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
M.SPIN_MS = 80

local W, TRUNC, GRAPHEMES
function M.setup(width, truncate, graphemes)
  W, TRUNC = width, truncate
  -- 글자 모음으로 나누기 (없으면 UTF-8 글자로: 시험·옛 엔진)
  GRAPHEMES = graphemes or function(s)
    local t = {}
    for _, c in utf8.codes(s) do t[#t + 1] = utf8.char(c) end
    return t
  end
end

-- 한 줄로 (줄바꿈은 빈칸) 폭에 맞춰 자른다 (넘치면 …)
local function truncate(s, w)
  s = tostring(s or ""):gsub("\n", " ")
  return TRUNC(s, math.max(w, 0), "…")
end
M.truncate = truncate

local function sat(n) return n > 0 and n or 0 end

local function spans_width(spans)
  local n = 0
  for _, sp in ipairs(spans) do n = n + W(sp[1]) end
  return n
end
M.spans_width = spans_width

-- ── 값 → 글 (Claude Code 상태줄·진행 줄과 같은 모양) ──

-- 걸린 시간 (Claude Code formatDuration): 30s, 1m 5s, 1h 2m 3s, 1d 2h 3m. 초는 반올림
function M.duration(ms)
  local d = ms // 86400000
  local h = ms % 86400000 // 3600000
  local m = ms % 3600000 // 60000
  local s = (ms % 60000 + 500) // 1000
  if s == 60 then s = 0; m = m + 1 end
  if m == 60 then m = 0; h = h + 1 end
  if h == 24 then h = 0; d = d + 1 end
  if d > 0 then return string.format("%dd %dh %dm", d, h, m) end
  if h > 0 then return string.format("%dh %dm %ds", h, m, s) end
  if m > 0 then return string.format("%dm %ds", m, s) end
  return string.format("%ds", s)
end

-- 토큰 수 (Claude Code formatNumber): 1000 아래는 그대로, 위는 소수 한 자리 1.2k·12.3k·1.2m (끝 .0은 뺀다)
function M.count(n)
  local function short(v, unit)
    local t = string.format("%.1f", math.floor(v * 10 + 0.5) / 10)
    t = t:gsub("%.0$", "")
    return t .. unit
  end
  if n <= 999 then return tostring(n) end
  if n <= 999949 then return short(n / 1e3, "k") end
  return short(n / 1e6, "m")
end

-- 진행 줄 괄호 안: `9s · ↓ 1.2k tokens` (받은 글자 수 ÷ 4가 토큰, 반올림. 0이면 빠진다). 둘 다 없으면 nil
function M.detail(secs, chars)
  local parts = {}
  if secs then parts[#parts + 1] = M.duration(secs * 1000) end
  if chars then
    local t = (chars + 2) // 4
    if t > 0 then parts[#parts + 1] = "↓ " .. M.count(t) .. " tokens" end
  end
  if #parts == 0 then return nil end
  return table.concat(parts, " · ")
end

-- 한도 창이 풀릴 때까지 남은 시간: 2d5h, 3h12m, 12m. 지났으면 nil
function M.countdown(resets_at, now)
  local left = resets_at - now
  if left <= 0 then return nil end
  local d, h, m = left // 86400, left % 86400 // 3600, left % 3600 // 60
  if d > 0 and h == 0 then return d .. "d" end
  if d > 0 then return d .. "d" .. h .. "h" end
  if h > 0 and m == 0 then return h .. "h" end
  if h > 0 then return h .. "h" .. m .. "m" end
  return m .. "m"
end

-- 남은 시간의 색: 1시간 안 / 12시간 안 / 그 밖
function M.reset_hl(resets_at, now)
  local left = sat(resets_at - now)
  if left < 3600 then return "ResetSoon" end
  if left < 43200 then return "ResetMid" end
  return "ResetFar"
end

-- 쓴 비율의 색: 에이전트가 알린 창 상태 (막힘은 경고 색, 경고는 주의 색)
function M.status_hl(status)
  if status == "rejected" then return "HeaderAlert" end
  if status == "allowed_warning" then return "UsageHigh" end
  return "HeaderText"
end

function M.effort_hl(level)
  if level == "low" or level == "minimal" or level == "none" then return "EffortLow" end
  if level == "medium" then return "EffortMedium" end
  if level == "high" then return "EffortHigh" end
  return "EffortMax"
end

-- 풀리는 때가 없는 옛 기록의 창이 낡았나: 받은 때에서 창 길이(5시간·7일)가 지났다
function M.stale_legacy(name, received, now)
  local len = ({ five_hour = 5 * 3600, seven_day = 7 * 86400 })[name]
  if not len then return false end
  return received + len <= now
end

local function pct(u)
  if u == nil then return "?" end
  return string.format("%.0f%%", u * 100)
end

-- 모드를 고르지 않은 Codex 세션이 셋에 맞지 않으면 코어는 그 CLI의 설정을 그대로 알린다: `승인 정책/샌드박스/승인하는 쪽`. 묻지 않는 것(코어의
-- asks_nothing과 같은 규칙: 사용자가 만든 권한 묶음 profile:<이름>은 무엇을 허용하는지 모른다)은 bypass의 색, 사용자에게 다 묻지는 않는 것은 auto의 색
local function codex_settings_hl(mode)
  local approval, sandbox, reviewer = mode:match("^([^/]+)/(.+)/([^/]+)$")
  if not approval then return nil end
  if approval ~= "untrusted" and (sandbox == "danger-full-access" or sandbox:find("^profile:")) then return "PermissionDanger" end
  if approval == "never" or sandbox == "workspace-write" or reviewer == "auto_review" then return "PermissionAuto" end
  return nil
end

-- 사람에게 보이는 권한 모드: Claude Code 모드 줄의 글리프 + 이름 (안쪽 값 default는 manual), 그 색 이름표
function M.permission_badge(mode)
  local t = {
    auto = { "⏵⏵", "auto", "PermissionAuto" },
    plan = { "⏸", "plan", "PermissionPlan" },
    acceptEdits = { "⏵⏵", "acceptEdits", "PermissionAcceptEdits" },
    ["accept-edits"] = { "⏵⏵", "accept-edits", "PermissionAcceptEdits" }, -- Antigravity의 이름
    -- 모드를 고르지 않은 Antigravity 세션을 그 CLI 설정(toolPermission)이 느슨하게 돌릴 때: 코어가 그 설정의 이름을 알린다
    ["always-proceed"] = { "⏵⏵", "always-proceed", "PermissionDanger" },
    ["proceed-in-sandbox"] = { "⏵⏵", "proceed-in-sandbox", "PermissionAuto" },
    bypassPermissions = { "⏵⏵", "bypass", "PermissionDanger" },
    default = { "⏸", "manual", "PermissionDefault" },
    manual = { "⏸", "manual", "PermissionDefault" },
  }
  local own = codex_settings_hl(mode)
  local b = t[mode] or { own and "⏵⏵" or "⏵", mode, own or "PermissionDefault" }
  return b[1] .. " " .. b[2], b[3]
end

local STATE_HL = { idle = "HeaderStateIdle", running = "HeaderStateRunning", awaiting_permission = "HeaderStateWaiting" }

-- 흐름 단계 표시 `② 분석` (1~20은 원 숫자)
local function circled(n)
  if n >= 1 and n <= 20 then return utf8.char(0x2460 + n - 1) end
  return n .. "."
end

-- 이름 앞 출처 아이콘: fork한 세션 ⑂, 이어받은 세션 ⤷
function M.origin_icon(info, icons)
  if info == nil then return nil end
  local a = info.adopted_from
  if a then return a.fork and icons.forked or icons.adopted end
  if info.forked_from then return icons.forked end
  return nil
end

-- ── 머리줄 ──
-- 조각 묶음 하나. 폭이 모자라면 keep이 낮은 것부터 빼고, 짧은 모양(short)이 있으면 빼기 전에 그것으로 바꾼다
local function part(keep, spans, short) return { keep = keep, spans = spans, short = short } end
local function part_width(p) return spans_width(p.spans) end

-- 에이전트가 spec 모델로 돌고 있나: 알린 모델 id가 spec 값이거나 그 값이 가리키는 모델 id (목록 porchr.models()의 resolved_model).
-- 알린 id 끝의 `[1m]` 같은 꼬리는 떼고 맞댄다
function M.runs_spec(s, models, value)
  if not s.model or not value then return false end
  local id = s.model:gsub("%[[^%]]*%]$", "")
  if value == s.model or value == id then return true end
  for _, m in ipairs(models or {}) do
    if m.value == value then return m.resolved_model ~= nil and (m.resolved_model == id or m.resolved_model == s.model) end
  end
  return false
end

-- 왼쪽 (사용자 Claude Code 상태줄과 같은 차례·색): [모델] | 폴더 | 브랜치 | ctx | ses | wk | eff. 모르는 칸은 빠진다
function M.header_left(c, now)
  local s = c.status
  local text = "HeaderText"
  local v = {}
  -- 모델·effort는 porchr의 값 (세션 spec: 세션에서 고른 값 → 설정 파일, 띄우기 전에도), 정한 것이 없는 칸만 에이전트가 알린 값.
  -- 에이전트가 받아들였지만 다르게 알린 칸은 경고 표시와 알린 값을 옆에 (porchr는 다시 덮어쓰지 않는다)
  local sp = s.spec or {}
  local reported = s.model_name or s.model
  -- 에이전트가 spec 모델로 돌고 있으면(알린 모델이 그 값이고 다르다는 표시가 없다) 그 CLI가 알린 표시 이름: 별칭 `default`도 지금 모델
  -- 이름으로. 아직 가지 않은 spec(띄우기 전, 다음에 띄울 때, 턴 끝, 막 보냄)은 spec 값의 이름
  local m = reported
  if sp.model and (sp.model_differs or not M.runs_spec(s, c.models, sp.model)) then m = sp.model_name or sp.model end
  if m then
    local spans = { { "[" .. m .. "]", "HeaderTitle" } }
    if sp.model and sp.model_differs and reported then
      local short = { spans[1] }
      spans[#spans + 1] = { " " .. string.format(c.text.spec_differs, reported), "HeaderSpecDiffers" }
      v[#v + 1] = part(8, spans, { spans = short, keep = 8 })
    else
      v[#v + 1] = part(8, spans)
    end
  end
  local cwd = s.cwd or ""
  local folder = cwd:match("([^/]+)/*$") or cwd
  if folder ~= "" then v[#v + 1] = part(3, { { folder, text } }) end
  if c.branch then v[#v + 1] = part(4, { { c.branch, text } }) end
  if s.context then
    -- Claude Code 상태줄처럼 0.5에서 올리고 0~100에서 자른다. 색도 보이는 값으로
    local ctx = math.max(0, math.min(100, math.floor(s.context * 100 + 0.5)))
    v[#v + 1] = part(8, { { "ctx " .. ctx .. "%", ctx >= 80 and "UsageHigh" or text } })
  end
  -- 코어가 모든 세션에서 모은 값, 없으면(옛 코어, 올린 직후) 이 세션이 받은 값
  local limits = (c.usage or {})[s.agent or "claude"] or s.rate_limit
  if limits then
    local received = (limits.ts or 0) // 1000
    for _, name in ipairs({ "five_hour", "seven_day" }) do
      local w
      for _, x in ipairs(limits.windows or {}) do
        if x.name == name then w = x; break end
      end
      if w and w.utilization ~= nil then
        -- 풀리는 때가 지난 창은 낡은 값이라 뺀다. 풀리는 때가 없는 옛 기록은 받은 때에서 창 길이가 지났으면 뺀다
        local left = w.resets_at and M.countdown(w.resets_at, now)
        local skip = (w.resets_at and left == nil) or (w.resets_at == nil and M.stale_legacy(name, received, now))
        if not skip then
          local u = math.min(w.utilization, 1.0)
          local label = (name == "five_hour" and "ses " or "wk ") .. pct(u)
          local spans = { { label, M.status_hl(w.status) } }
          if left then
            local short = { spans[1] }
            spans[#spans + 1] = { " ", text }
            spans[#spans + 1] = { "(" .. left .. ")", M.reset_hl(w.resets_at, now) }
            v[#v + 1] = part(5, spans, { spans = short, keep = 7 })
          else
            v[#v + 1] = part(7, spans)
          end
        end
      end
    end
  end
  -- effort: spec 값, 없으면 에이전트가 알린 값 (모델을 아직 모르면 기다린다: effort는 모델의 값이다)
  local effort = sp.effort or (s.model and s.effort)
  if effort then
    local spans = { { "eff ", text }, { effort, M.effort_hl(effort) } }
    -- 다르게 알렸다: 알린 effort가 없어도 (effort를 받지 않는 모델) 그렇다고
    if sp.effort and sp.effort_differs then
      spans[#spans + 1] = { " " .. string.format(c.text.spec_differs, s.effort or c.text.spec_none), "HeaderSpecDiffers" }
    end
    v[#v + 1] = part(5, spans)
  end
  -- 턴 중에 바꿔 턴 끝에 보낼 spec: 위 값은 아직 에이전트에 가지 않았다
  if sp.pending and (sp.model or sp.effort) then
    v[#v + 1] = part(4, { { c.text.spec_pending, "HeaderSpecPending" } })
  end
  return v
end

-- 찾은 결과 (nvim의 `/글  W [1/12]`). 칠하기를 끄면 없다
local function search_info(search)
  if not search or search.index == nil then return nil end
  local prompt = search.backward and "?" or "/"
  local v = { { "  " }, { prompt .. truncate(search.pattern, 24), "Dim" }, { " " } }
  if search.wrapped then v[#v + 1] = { "W ", "SearchWrap" } end
  v[#v + 1] = { "[" .. search.index .. "/" .. search.total .. "]" }
  return v
end

-- 오른쪽 (porchr 것): 찾은 결과·버전 차이·끊김, 권한 모드 · 세션 id · 상태 · sub · 흐름 단계 (세션 이름은 header가 붙인다)
function M.header_right(c)
  local s = c.status
  local v = {}
  local found = search_info(c.search)
  if found then v[#v + 1] = part(9, found) end
  if s.compat then v[#v + 1] = part(10, { { s.compat.tag, "HeaderAlert" } }) end
  if not s.connected then v[#v + 1] = part(10, { { c.text.disconnected, "HeaderAlert" } }) end
  -- 세션이 없는 탭 (welcome): 권한 모드·세션 id·상태 대신 welcome
  if s.session_id == nil then
    v[#v + 1] = part(10, { { "welcome", "Dim" } })
    return v
  end
  -- 실제 모드(에이전트가 알린 것)가 먼저: 세션 안에서 바꾼 모드(Shift+Tab·계획 모드 끝내기)도 porchr가 이어 띄울 때 넘기는 모드다.
  -- 아직 모르면 porchr가 넘긴 값, 띄우기 전이면 띄울 때 넘길 값 (requested_mode). 둘 다 모르면 글리프 없이 id부터
  local mode = s.permission_mode or s.requested_mode
  if mode then
    local t, h = M.permission_badge(mode)
    v[#v + 1] = part(9, { { t, h } })
  end
  -- 세션 id 8자: 늘, 흐리게, 권한 바로 오른쪽
  v[#v + 1] = part(10, { { (s.session_id or ""):sub(1, 8), "Dim" } })
  local state = s.state or "idle"
  v[#v + 1] = part(10, { { state, STATE_HL[state] or "HeaderStateExited" } })
  local info = c.me
  -- sub면 그 main
  if info and info.parent_session_id then
    v[#v + 1] = part(6, { { string.format(c.text.sub_of, info.parent_session_id:sub(1, 8)), "TreeFolder" } })
  end
  -- 흐름의 단계면 그 단계 (이름은 에이전트가 정할 수 있어서 길면 줄인다)
  if info and info.flow_step and info.flow_step.index then
    v[#v + 1] = part(6, { { truncate(circled(info.flow_step.index) .. " " .. (info.flow_step.name or ""), 24), "Info" } })
  end
  return v
end

local LSEP, RSEP = 3, 3 -- " | ", " · "

-- 머리줄 한 줄 (폭 width의 조각 목록). 왼쪽은 에이전트 값, 오른쪽은 porchr 것과 세션 이름. 좁으면 이름이 먼저 준다: 남는 칸이 있으면
-- 30칸까지, 모자라면 8칸까지 줄고, 그래도 모자라 권한·id·상태(keep 9 이상)까지 빼야 하면 이름을 먼저 뺀다. 그 뒤 다른 조각까지 빠져
-- 3칸 이상 남으면 이름이 그 칸을 쓴다 (세션 id와 상태가 아직 보일 때만). buttons = { left = 조각, right = 조각 } (없으면 nil)
function M.header(c, width, now, buttons)
  local full = width
  -- 버튼 칸만큼 가운데가 좁다
  if buttons then
    if buttons.left then width = width - W(buttons.left[1]) end
    if buttons.right then width = width - W(buttons.right[1]) end
    width = sat(width)
  end
  local s = c.status
  local left = M.header_left(c, now)
  local right = M.header_right(c)
  local st_name = s.state or "idle"
  local info = c.me
  local icon = M.origin_icon(info, c.icons)
  local title = (info and info.title) or ""
  -- 아이콘 뒤에는 늘 빈칸 (글리프가 한 칸보다 넓게 그려져도 다음 글자를 덮지 않게)
  local icon_w = icon and (W(icon) + 1) or 0
  local name_w = icon_w + W(title)
  local function sum(list, sep)
    local n = 0
    for _, p in ipairs(list) do n = n + part_width(p) end
    return n + sep * math.max(#list - 1, 0)
  end
  local function total(name_min)
    local nw = name_min > 0 and (name_min + (#right == 0 and 0 or RSEP)) or 0
    return sum(left, LSEP) + sum(right, RSEP) + nw + (#left == 0 and 0 or 2)
  end
  local function least(list)
    local bi, bk
    for i, p in ipairs(list) do
      -- 가장 덜 중요한 것 (같으면 뒤의 것)
      if bk == nil or p.keep <= bk then bi, bk = i, p.keep end
    end
    return bi, bk
  end
  local function shrink(list, i)
    local p = list[i]
    if p.short then
      p.spans, p.keep, p.short = p.short.spans, p.short.keep, nil
    else
      table.remove(list, i)
    end
  end
  local name_min = math.min(name_w, 8)
  while total(name_min) > width do
    local li, lk = least(left)
    local ri, rk = least(right)
    local lowest = lk
    if rk ~= nil and (lowest == nil or rk < lowest) then lowest = rk end
    if name_min > 0 and (lowest == nil or lowest >= 9) then
      -- 권한·id·상태를 빼기 전에 이름을 뺀다
      name_min = 0
    elseif li and ri and lk < rk then
      shrink(left, li)
    elseif ri then
      shrink(right, ri)
    elseif li then
      shrink(left, li)
    else
      break
    end
  end
  -- 이름 칸: 남는 칸(30칸까지). 세션 id나 상태까지 빠졌으면 쓰지 않는다 (이름이 id보다 오래 남지 않게)
  local function kept(text)
    for _, p in ipairs(right) do
      for _, sp in ipairs(p.spans) do
        if sp[1] == text then return true end
      end
    end
    return false
  end
  local id_and_state = kept((s.session_id or ""):sub(1, 8)) and kept(st_name)
  local sep = #right == 0 and 0 or RSEP
  local room = math.max(math.min(sat(width - (total(0) + sep)), 30), name_min)
  if room < math.min(name_w, 3) or (name_min == 0 and not id_and_state) then room = 0 end
  local lspans, rspans = {}, {}
  for i, p in ipairs(left) do
    if i > 1 then lspans[#lspans + 1] = { " | ", "HeaderText" } end
    for _, sp in ipairs(p.spans) do lspans[#lspans + 1] = sp end
  end
  for i, p in ipairs(right) do
    if i > 1 then rspans[#rspans + 1] = { " · ", "Dim" } end
    for _, sp in ipairs(p.spans) do rspans[#rspans + 1] = sp end
  end
  if name_w > 0 and room > 0 then
    if #right > 0 then rspans[#rspans + 1] = { " · ", "Dim" } end
    local name = ""
    if icon and room >= icon_w then name = icon .. " " end
    name = name .. truncate(title, room - W(name))
    rspans[#rspans + 1] = { name, "Dim" }
  end
  return M.join(lspans, rspans, full, buttons)
end

-- 왼쪽 조각 + 빈칸 + 오른쪽 조각으로 폭 width 한 줄. 버튼(buttons.left·right)은 양 끝, 버튼 칸만큼 가운데가 좁다
function M.join(lspans, rspans, width, buttons)
  local line = {}
  if buttons and buttons.left then line[#line + 1] = buttons.left end
  for _, sp in ipairs(lspans) do line[#line + 1] = sp end
  local lw = spans_width(line)
  local tail = {}
  for _, sp in ipairs(rspans) do tail[#tail + 1] = sp end
  if buttons and buttons.right then tail[#tail + 1] = buttons.right end
  local rw = spans_width(tail)
  if lw + rw < width then line[#line + 1] = { string.rep(" ", width - lw - rw) } end
  for _, sp in ipairs(tail) do line[#line + 1] = sp end
  return line
end

-- ── 입력창 제목 (엔진 창 input의 틀): ` 입력 · NORMAL · d2 ` ──
-- 모드 이름표(조작 플러그인의 모드), 누르는 중인 키(vim showcmd)는 입력창에 포커스가 있을 때만. 조작 플러그인이 없으면(모드가 없다) ` 입력 `
-- 찾기 줄 (`/글`, 머리줄 자리): porchr.cmdline()을 폭 하나의 조각 줄로. 오른쪽은 치는 동안 찾은 결과 (` W [1/5] `·` [없음] `).
-- 커서 앞 글이 칸을 넘으면 앞을 잘라 커서가 보이게 한다. 돌려주는 것: 줄, 터미널 커서 칸 (엔진이 그리던 찾기 줄과 같은 셈)
local function trunc_chars(s, width)
  s = s:gsub("\n", " ")
  if W(s) <= width then return s end
  local out, w = {}, 0
  for _, c in utf8.codes(s) do
    local ch = utf8.char(c)
    local cw = W(ch)
    if w + cw + 1 > width then break end
    out[#out + 1] = ch
    w = w + cw
  end
  return table.concat(out) .. "…"
end

function M.cmdline(cl, width, text)
  local t = cl.text or ""
  local right = ""
  if t ~= "" and cl.incsearch then
    if cl.found then
      right = string.format(" %s[%d/%d] ", cl.found.wrapped and "W " or "", cl.found.index, cl.found.total)
    else
      right = text.cmdline_not_found
    end
  end
  local room = math.max(width - (W(right) + 2), 1)
  local cur = math.min(cl.cursor or #t, #t)
  -- 커서 앞 글을 보이는 첫 글자 (바이트, 1부터). 글자 모음 하나씩 넘긴다 (NFD 한글·ZWJ 그림 글자가 모음 가운데서 시작하지 않게)
  local from = 1
  if W(t:sub(1, cur)) >= room then
    for _, g in ipairs(GRAPHEMES(t:sub(1, cur))) do
      if W(t:sub(from, cur)) < room or from > cur then break end
      from = from + #g
    end
  end
  local shown = trunc_chars(t:sub(from), room)
  local used = 1 + W(shown)
  local pad = sat(width - (used + W(right)))
  local line = {
    { cl.prompt or "/", "CmdlinePrompt" },
    { shown },
    { string.rep(" ", pad) },
    { right, cl.found and "Dim" or "NotFound" },
  }
  local col = math.min(1 + W(t:sub(from, cur)), math.max(width - 1, 0))
  return line, col
end

-- session: 입력창이 보내는 세션의 이름 (보이는 window가 그 세션 하나면 nil: init.lua put_input_title)
function M.input_title(st, text, session)
  local mode = st.mode_label and (" · " .. st.mode_label) or ""
  local keys = (st.showcmd and st.focus == "input") and (" · " .. st.showcmd) or ""
  local to = session and (" → " .. session) or ""
  return " " .. text.input .. to .. mode .. keys .. " "
end

-- ── 진행 줄 (대화 창 맨 아래): 턴 진행·답 대기·다른 세션 답 대기·판 차이·MCP 연결 중. 글은 설정 lang과 상관없이 영어 하나 ──
-- 보여 줄 것이 없으면 nil
function M.progress(c)
  local s = c.status
  local st = c.state
  local detail = "AgentDetail"
  local parts = {}
  local function key(k, what)
    if k then parts[#parts + 1] = { { k .. " to " .. what, detail } } end
  end
  if s.asks then
    local what = "Waiting for permission"
    if s.asks.kind == "plan" then what = "Waiting for plan approval" elseif s.asks.kind == "question" then what = "Waiting for your answer" end
    parts[#parts + 1] = { { c.icons.waiting .. " " .. what .. " (" .. s.asks.count .. ")", "AgentWaiting" } }
    if st.focus ~= "permission" then key(c.keys.answer, "answer") end
  elseif s.in_turn and s.turn then
    local word = ({ tool = "Running a tool", writing = "Writing" })[s.turn.doing] or "Thinking"
    local frames = {}
    for i, f in ipairs(M.SPIN) do frames[i] = f .. " " .. word .. "…" end
    local head = { { frames[1], "AgentVerb", anim = { frames = frames, ms = M.SPIN_MS } } }
    local d = M.detail(s.turn.seconds, s.turn.chars)
    if d then head[#head + 1] = { " (" .. d .. ")", detail } end
    parts[#parts + 1] = head
    if s.turn.tool then parts[#parts + 1] = { { s.turn.tool, detail } } end
    key(c.keys.stop, "stop")
  end
  local others = s.waiting_others or 0
  if others > 0 then
    parts[#parts + 1] = { { others == 1 and "1 other session waiting" or (others .. " other sessions waiting"), "AgentWaiting" } }
    key(c.keys.go_waiting, "go")
  end
  -- 새 porchr를 깔았는데 코어는 옛것이 돈다 (코어를 끄는 것은 사용자가 정한다)
  if s.core_gap then
    parts[#parts + 1] = { { "porchr " .. s.core_gap.installed .. " installed · core " .. s.core_gap.running .. " running", "AgentWaiting" } }
    parts[#parts + 1] = { { "porchr stop when no turn is running", detail } }
  end
  -- MCP 연결 상태는 턴을 시작할 때 온다. 턴이 끝난 뒤의 "연결 중"은 낡은 값이라 보이지 않는다
  local mcp = s.mcp_pending or 0
  if mcp > 0 and s.in_turn then parts[#parts + 1] = { { "Connecting MCP servers (" .. mcp .. ")", detail } } end
  if not st.input_visible and st.mode_label then table.insert(parts, 1, { { st.mode_label, "AgentMode" } }) end
  if #parts == 0 then return nil end
  local line = { { "  " } }
  for i, p in ipairs(parts) do
    if i > 1 then line[#line + 1] = { " · ", detail } end
    for _, sp in ipairs(p) do line[#line + 1] = sp end
  end
  return line
end

-- 토큰 수: 1000 미만은 그대로, 넘으면 41.8k
local function tokens(n)
  if n < 1000 then return tostring(n) end
  return string.format("%.1fk", n / 1000)
end

-- 키 안내 꼬리 (`Space ab 가기`): 앞 글 뒤에 무엇 하나의 앞 몇 칸이라도 들어갈 때만
local function tail_hint(k, go, head, sep, width)
  if not k then return "" end
  local t = k .. " " .. go
  if W(head) + 2 * W(sep) + 4 + W(t) <= width then return t end
  return ""
end

-- 백그라운드 작업 줄 (입력창 밑): `↻ 백그라운드 2 · 종류 설명 (도구 3 · 토큰 41.8k) · … · Space ab 가기`. 종류·설명은 받은 글 그대로,
-- 서브에이전트가 띄운 작업은 ↳. 폭이 모자라면 작업 쪽 끝을 …로 줄이고 앞(수)과 키 안내는 남긴다. 도는 작업이 없으면 nil
function M.background(c, width)
  local tasks = c.status.background_tasks or {}
  if #tasks == 0 then return nil end
  local text = c.text
  local head = "  " .. c.icons.background .. " " .. string.format(text.background_count, #tasks)
  local sep = " · "
  local tail = tail_hint(c.keys.tasks, text.go, head, sep, width)
  local left = sat(width - (W(head) + (tail == "" and 0 or (W(sep) + W(tail))) + 1))
  local ids = {}
  for _, t in ipairs(tasks) do ids[t.task_id] = true end
  local spans = { { head, "AgentBusy" } }
  local cut = false
  for _, t in ipairs(tasks) do
    local child = t.parent_task_id ~= nil and ids[t.parent_task_id]
    local kind = (child and "↳ " or "") .. (t.subagent_type or t.task_type)
    local desc = (t.description and t.description ~= "") and (" " .. t.description) or ""
    local nums = {}
    if t.tool_uses then nums[#nums + 1] = string.format(text.background_tools, t.tool_uses) end
    if t.total_tokens then nums[#nums + 1] = string.format(text.background_tokens, tokens(t.total_tokens)) end
    local prog = #nums == 0 and "" or (" (" .. table.concat(nums, " · ") .. ")")
    -- 구분 + 종류 앞 두 칸도 못 들어가면 이 작업부터 뺀다
    if left < W(sep) + 2 then cut = true; break end
    spans[#spans + 1] = { sep, "Dim" }
    left = left - W(sep)
    if W(kind) > left then spans[#spans + 1] = { truncate(kind, left) }; break end
    left = left - W(kind)
    spans[#spans + 1] = { kind }
    if W(desc) > left then
      if left > 1 then spans[#spans + 1] = { truncate(desc, left), "Dim" } else cut = true end
      break
    end
    left = left - W(desc)
    spans[#spans + 1] = { desc, "Dim" }
    -- 진행 수가 다 들어가지 않으면 거기서 멈춘다 (괄호 안에서 자르지 않는다)
    if W(prog) > left then cut = true; break end
    left = left - W(prog)
    spans[#spans + 1] = { prog, "Dim" }
  end
  if cut then spans[#spans + 1] = { "…", "Dim" } end
  if tail ~= "" then
    spans[#spans + 1] = { sep, "Dim" }
    spans[#spans + 1] = { tail, "Dim" }
  end
  return spans
end

-- 지금 세션의 main에 딸린 sub 가운데 턴 중이거나 우편함에 전할 글이 있는 것 (만든 차례)
function M.running_subs(sessions, session_id)
  local by = {}
  for _, i in ipairs(sessions or {}) do by[i.session_id] = i end
  local me = by[session_id]
  local main = session_id
  if me and me.parent_session_id and by[me.parent_session_id] then main = me.parent_session_id end
  local v, at = {}, {}
  for k, i in ipairs(sessions or {}) do
    local turning = i.state == "running" or i.state == "awaiting_permission"
    if i.parent_session_id == main and (turning or (i.queued_messages or 0) > 0) then
      v[#v + 1] = i
      at[i] = k
    end
  end
  -- 만든 차례, 같으면 목록 차례 그대로
  table.sort(v, function(a, b)
    if a.created_ts ~= b.created_ts then return a.created_ts < b.created_ts end
    return at[a] < at[b]
  end)
  return v
end

-- 도는 sub 줄 (입력창 밑): `⇉ 도는 sub 2 · 이름 도는 중 · 이름 답 대기 1 · Space as 가기`. 지금 세션은 지금 색. 없으면 nil
function M.subs(c, width)
  local subs = M.running_subs(c.sessions, c.status.session_id)
  if #subs == 0 then return nil end
  local text = c.text
  local head = "  " .. c.icons.subs .. " " .. string.format(text.subs_count, #subs)
  local sep = " · "
  local tail = tail_hint(c.keys.subs, text.go, head, sep, width)
  local left = sat(width - (W(head) + (tail == "" and 0 or (W(sep) + W(tail))) + 1))
  local spans = { { head, "AgentBusy" } }
  local cut = false
  for _, i in ipairs(subs) do
    local waiting = i.waiting or 0
    local state
    if waiting > 0 then
      state = string.format(text.peer_waiting, waiting)
    elseif i.state == "running" or i.state == "awaiting_permission" then
      state = text.peer_running
    else
      state = string.format(text.peer_queued, i.queued_messages or 0)
    end
    local name = i.title or i.session_id:sub(1, 8)
    local style = i.session_id == c.status.session_id and "TreeCurrent" or nil
    if left < W(sep) + 2 then cut = true; break end
    spans[#spans + 1] = { sep, "Dim" }
    left = left - W(sep)
    state = " " .. state
    if W(name) + W(state) > left then
      spans[#spans + 1] = { truncate(name, left), style }
      cut = W(name) <= left
      break
    end
    left = left - (W(name) + W(state))
    spans[#spans + 1] = { name, style }
    spans[#spans + 1] = { state, waiting > 0 and "StateWaiting" or "Dim" }
  end
  if cut then spans[#spans + 1] = { "…", "Dim" } end
  if tail ~= "" then
    spans[#spans + 1] = { sep, "Dim" }
    spans[#spans + 1] = { tail, "Dim" }
  end
  return spans
end

-- ── 바닥 안내 줄 ──
-- (중요도, 안내) 목록에서 중요한 것부터 폭에 넣고 원래 차례로 ` · `로 잇는다
function M.fit_hints(items, width)
  local order = {}
  for i = 1, #items do order[i] = i end
  table.sort(order, function(a, b)
    if items[a][1] ~= items[b][1] then return items[a][1] < items[b][1] end
    return a < b
  end)
  local chosen, used = {}, 0
  for _, i in ipairs(order) do
    local w = W(items[i][2]) + (used == 0 and 0 or 3)
    if used + w <= width then
      chosen[i] = true
      used = used + w
    end
  end
  local out = {}
  for i, it in ipairs(items) do
    if chosen[i] then out[#out + 1] = it[2] end
  end
  return table.concat(out, " · ")
end

-- 바닥 안내 줄 (글, 이름표): 코어와 끊김 → 답 창(내장 키맵) → 키를 묶은 플러그인의 모드 안내 → 창마다 내장 키맵 안내
function M.footer(c, width)
  local f = c.text.footer
  if not c.status.connected then
    return M.fit_hints({ { 0, f.disconnected }, { 2, f.retrying }, { 1, f.restart_core }, { 1, f.quit } }, width), "ErrorMsg"
  end
  local focus = c.state.focus
  if focus == "permission" and c.hints == nil then
    return M.fit_hints({ { 0, f.answer_pane }, { 1, f.leave }, { 2, f.elsewhere }, { 3, f.stop }, { 1, f.quit } }, width), "Dim"
  end
  if c.hints ~= nil then
    -- 키를 묶은 플러그인의 모드: 이 모드에 묶인 키를 정의한 차례로. 나가기 키는 플러그인이 설명을 따로 주지 않은 줄과 같은 모양으로 더한다
    local items = {}
    for i, h in ipairs(c.hints) do items[#items + 1] = { math.min(i - 1, 200), h } end
    if c.keys.quit then
      local q = c.keys.quit .. " " .. c.text.quit_label
      local have = false
      for _, h in ipairs(c.hints) do
        if h == q then have = true end
      end
      if not have then items[#items + 1] = { 0, q } end
    end
    return M.fit_hints(items, width), "Dim"
  end
  local by = {
    input = { { 0, f.send }, { 4, f.newline }, { 2, f.to_transcript }, { 5, f.clear }, { 3, f.stop }, { 6, f.sessions }, { 7, f.new_session }, { 8, f.tree }, { 1, f.quit } },
    transcript = { { 0, f.blocks }, { 3, f.first_last }, { 2, f.fold }, { 1, f.to_input }, { 4, f.stop }, { 1, f.quit } },
    permission = { { 0, f.choose }, { 0, f.confirm }, { 1, f.leave }, { 1, f.elsewhere }, { 2, f.stop } },
    tree = { { 0, f.choose }, { 0, f.open }, { 2, f.delete }, { 1, f.to_input }, { 3, f.close_tree }, { 1, f.quit } },
  }
  return M.fit_hints(by[focus] or { { 1, f.quit } }, width), "Dim"
end

return M
