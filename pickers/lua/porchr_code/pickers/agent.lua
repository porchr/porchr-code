-- porchr-code pickers: 에이전트를 골라 새 세션 (`session.new_agent`, 플러그인 API 3, porchr.ui.select 위에)
--
-- session.new(Ctrl+N 등)는 기본 에이전트(설정 파일 default_agent)로 바로 연다. 이 창은 코어가 띄울 수 있는 에이전트(porchr.agents()) 가운데
-- 하나를 고른다. 줄은 이름, 판과 상태(기본·찾지 못함·로그인 안 됨). 처음 커서는 기본 에이전트가 아닌 첫 줄이다 (기본은 session.new가 연다).
-- - Enter: 지금 세션의 폴더에 그 에이전트의 새 세션 (porchr.action("session.new", { agent })). 그 에이전트의 권한 모드를 아직 고르지 않았으면
--   엔진이 처음 실행 창을 띄운다. 찾지 못한 CLI면 열지 않고 알린다
-- - 로그인하지 않았으면 그래도 연다: 모델 창(session.spec)이 로그인 안내다
local P = porchr
local C = require("porchr_code.pickers.common")
local L = C.L

local TEXT = {
  title = L(" 새 세션 · 에이전트 고르기 ", " New session · Pick an agent "),
  hint = L("Enter 이 에이전트로 새 세션 · Esc 닫기", "Enter new session with this agent · Esc close"),
  empty = L("에이전트 목록을 받지 못했다 (코어가 옛 판일 수 있다)", "No agent list (the core may be an older version)"),
  default = L("기본", "default"),
  missing = L("찾지 못함", "not found"),
  logged_out = L("로그인 안 됨", "not logged in"),
  not_found = L("%s(%s)를 찾지 못했다: 설치했는지, 코어의 PATH에 있는지 본다", "Couldn't find %s (%s): check that it is installed and on the core's PATH"),
}

local M = { text = TEXT }

-- 줄들: 기본 에이전트가 맨 위, 찾지 못한 것은 맨 아래, 나머지는 이름 차례 (처음 커서가 깔지 않은 에이전트에 가지 않게)
function M.items()
  local out = {}
  for _, a in pairs(P.agents() or {}) do out[#out + 1] = a end
  table.sort(out, function(a, b)
    if a.default ~= b.default then return a.default == true end
    if (a.found == false) ~= (b.found == false) then return b.found == false end
    return a.agent < b.agent
  end)
  return out
end

function M.cells(a)
  local notes = {}
  if a.version then notes[#notes + 1] = a.version end
  if a.default then notes[#notes + 1] = TEXT.default end
  if a.found == false then
    notes[#notes + 1] = TEXT.missing
  elseif a.login == false then
    notes[#notes + 1] = TEXT.logged_out
  end
  return { C.agent_label(a.agent), table.concat(notes, " · ") }
end

P.action.register("session.new_agent", function()
  local items = M.items()
  P.ui.select(items, {
    prompt = TEXT.title,
    hint = TEXT.hint,
    empty = TEXT.empty,
    filter = false,
    cursor = math.min(2, math.max(#items, 1)),
    format_item = M.cells,
  }, function(a)
    if not a then return end
    if a.found == false then return P.notify(string.format(TEXT.not_found, C.agent_label(a.agent), a.command or a.agent), "warn") end
    P.action("session.new", { agent = a.agent })
  end)
end, { desc = L("새 세션 (에이전트 고르기)", "New session (pick agent)"), count = false })

return M
