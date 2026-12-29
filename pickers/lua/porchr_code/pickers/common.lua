-- porchr-code pickers: 세션 고르기·세션 찾기·이름 바꾸기 창이 같이 쓰는 것 (플러그인 API 3)
-- 글 폭·자르기·세션 이름·상태 칸은 옮기기 전 엔진(porchr-ui view.rs·sessions.rs)과 같은 셈이다
local P = porchr
local str_width = P.str.width

local M = {}

local ko = type(P.lang) == "function" and P.lang() == "ko"
function M.L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

-- 글 폭 (ASCII만이면 바이트 수)
function M.W(s)
  if not s:find("[\128-\255]") then return #s end
  return str_width(s)
end
function M.sat(n) return n > 0 and n or 0 end

-- 엔진의 truncate와 같다: 줄바꿈은 빈칸, 넘치면 …
function M.trunc(s, w)
  s = (s or ""):gsub("\n", " ")
  if M.W(s) <= w then return s end
  if w <= 0 then return "…" end
  return P.str.truncate(s, w, "…")
end

-- 앞을 잘라 폭에 맞춘다 (…로 시작: 긴 폴더 경로는 뒤쪽이 중요하다)
function M.truncate_left(s, width)
  if M.W(s) <= width then return s end
  local chars = {}
  for _, c in utf8.codes(s) do chars[#chars + 1] = utf8.char(c) end
  local out, w = {}, 1
  for k = #chars, 1, -1 do
    local cw = M.W(chars[k])
    if w + cw > width then break end
    w = w + cw
    table.insert(out, 1, chars[k])
  end
  return "…" .. table.concat(out)
end

-- 홈 폴더는 ~로 줄인다 (홈이 /Users/a면 /Users/ab는 그대로)
function M.home_short(path)
  local home = (os.getenv("HOME") or ""):gsub("/+$", "")
  if home ~= "" and (path == home or path:sub(1, #home + 1) == home .. "/") then
    return "~" .. path:sub(#home + 1)
  end
  return path
end

-- 유니코드 소문자·앞뒤 빈칸 떼기 (엔진 porchr.str: Lua string.lower·%s는 ASCII만)
function M.lower(s) return P.str.lower(s or "") end
function M.trim(s) return P.str.trim(s or "") end
-- 빈칸이 든 글인가 (유니코드 빈칸도)
function M.has_space(s)
  for _, g in ipairs(P.str.graphemes(s or "")) do
    if P.str.trim(g) == "" then return true end
  end
  return false
end
-- 끝 글자 모음 하나를 뗀다 (NFD 한글·결합 문자도 한 덩어리: 옮기기 전 엔진 거르는 칸의 BS와 같다)
function M.drop_last(s)
  local g = P.str.graphemes(s or "")
  g[#g] = nil
  return table.concat(g)
end

-- 에이전트의 보이는 이름: 코어가 알린 CLI 이름, 모르면(옛 코어) 아는 이름
local AGENTS = { claude = "Claude Code", grok = "Grok", antigravity = "Antigravity", codex = "Codex" }
function M.agent_label(agent)
  local a = (P.agents and P.agents() or {})[agent]
  return a and a.display_name or AGENTS[agent] or agent
end

-- 한국어 글이면 이름 뒤에 을·를 (`claude를`, `grok을`, `codex를`): 영어 이름의 끝 글자가 모음이나 x(…스)면 를
function M.as_object(name)
  if not ko then return name end
  return name .. (name:lower():match("[aeiouxy]$") and "를" or "을")
end

-- 세션 id 앞 8자
function M.short(id) return (id or ""):sub(1, 8) end

-- 세션의 보이는 이름 (이름이 없으면 세션 id 8자)
function M.label(i) return i.title or M.short(i.session_id) end

-- 이름 앞 출처 아이콘을 붙인 이름: fork한 세션 ⑂, 이어받은 세션 ⤷ (앞 세션 쪽·/clear로 갈린 세션은 없다)
function M.label_with_icon(i)
  local a, ic = i.adopted_from, nil
  if type(a) == "table" then
    ic = a.fork and P.icons.get("Forked") or P.icons.get("Adopted")
  elseif i.forked_from ~= nil then
    ic = P.icons.get("Forked")
  end
  if ic then return ic .. " " .. M.label(i) end
  return M.label(i)
end

-- 상태 칸 (세 글자, 엔진이 글자 수로 채웠다)
function M.pad3(s)
  local n = utf8.len(s) or #s
  if n < 3 then return s .. string.rep(" ", 3 - n) end
  return s
end
-- 도는 아이콘 (점자 스피너·80ms, 엔진의 도는 아이콘과 같은 칸·같은 시각으로 돈다)
local SPINNER = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
M.SPIN = {}
for k, f in ipairs(SPINNER) do M.SPIN[k] = M.pad3(f) end

-- 턴이 도나
function M.in_turn(i) return i.state == "running" or i.state == "awaiting_permission" end

-- 상태 칸 조각 { 글, 이름표[, anim] }: 답 대기 수가 먼저, 도는 세션은 도는 아이콘, 쉬지만 백그라운드 작업이 남은 세션은 다른 아이콘 (트리와 같다)
function M.state_chunk(i)
  -- 지우는 중 (트리와 같은 아이콘·이름표): 답 대기·도는 것보다 먼저
  if i.deleting then return { M.pad3(P.icons.get("SessionDeleting", "✗")), "TreeDeleting" } end
  if (i.waiting or 0) > 0 then return { M.pad3(P.icons.get("SessionWaiting") .. i.waiting), "PickerWaiting" } end
  if M.in_turn(i) then return { M.SPIN[1], "StateRunning", anim = { frames = M.SPIN, ms = 80 } } end
  if i.state == "idle" and (i.background_task_count or 0) > 0 then return { M.pad3(P.icons.get("SessionBackground", "↻")), "StateIdle" } end
  if i.state == "idle" then return { M.pad3(P.icons.get("SessionIdle")), "StateIdle" } end
  return { M.pad3(P.icons.get("SessionExited")), "StateExited" }
end

-- 화면 크기
function M.screen()
  local s = (P.state() or {}).screen or {}
  return s.width or 80, s.height or 24
end

-- 지금 보는 세션 (porchr.sessions()의 current, 없으면 nil)
function M.current()
  for _, i in ipairs(P.sessions() or {}) do
    if i.current then return i end
  end
end

-- 유닉스 밀리초 → 이 컴퓨터 시간대의 MM-DD HH:MM (`porchr search`와 같은 모양)
function M.local_time(ms) return os.date("%m-%d %H:%M", math.floor((ms or 0) / 1000)) end

-- 엔진 키 표기 (`<enter>` → `<CR>`)
function M.norm(k)
  local ok, v = pcall(P.keymap.normalize, k)
  if ok and type(v) == "string" then return v end
  return k
end

-- 이름표: 답 대기 수는 굵게, 지금 세션 이름은 굵게 (옮기기 전 엔진 세션 줄과 같다)
P.hl.set("PickerWaiting", { link = "StateWaiting", bold = true, default = true })
P.hl.set("PickerCurrent", { link = "TreeCurrent", bold = true, default = true })
-- 지우는 중인 세션의 아이콘 (트리 플러그인과 같은 기본값: 트리를 꺼도 색이 있게)
P.hl.set("TreeDeleting", { link = "Error", default = true })
-- 떠 있는 고르기 창 테두리: 떠 있는 창 테두리를 굵게 (select.lua와 같다)
P.hl.set("ListBorder", { link = "FloatBorder", bold = true, default = true })

return M
