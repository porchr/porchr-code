-- porchr-code notify의 글 규칙: 받은 값(턴을 마친 세션·세션 목록)을 고치지 않고 알림 글만 고른다. 에이전트의 글은 넣지 않는다
-- (잘라 넣으면 편집이 된다: 출력은 편집하지 않고 모두 보여 준다)
local M = {}

-- 세션의 보이는 이름 (이름이 없으면 세션 id 앞 8글자): 세션 고르기·트리와 같다
function M.label(s)
  if s.title then return s.title end
  return tostring(s.session_id or ""):sub(1, 8)
end

-- 새로 생긴 답 대기(`on_ui("sessions")`의 waits 한 줄) → 알림 글: 권한 요청은 도구 제목, 질문은 질문 글 그대로 (자르는 것은 엔진의 알림 내보내기)
function M.wait(w, text)
  if w.kind == "plan" then return text.plan end
  if w.kind == "held" then return string.format(text.held, w.text or "") end
  if w.kind == "question" then return string.format(text.question, w.text or "") end
  return string.format(text.permission, w.text or "")
end

-- 턴을 마친 세션(`on_ui("sessions")`의 ended 한 줄)의 종류 → 그것을 켜고 끄는 알림 설정 이름 (`porchr.state().notify`의 칸), 알리지 않는
-- 종류면 nil: 사용자가 보낸 글로 연 턴은 turn_end, 다른 porchr 세션이 보낸 글로 연 턴은 message_turn_end, 흐름 넘기기로 연 턴은
-- flow_turn_end, 에이전트가 스스로 연 턴·이 판이 모르는 종류는 nil. 턴을 연 것이 없으면(옛 코어) turn_end (전처럼 모든 턴 끝)
local KIND = { user = "turn_end", session = "message_turn_end", flow = "flow_turn_end" }
function M.turn_kind(e)
  if e.opener == nil then return "turn_end" end
  return KIND[e.opener]
end

-- 알림 설정의 기본값 (설정 파일 [ui]에 없을 때, 엔진이 늘 넣는다)
M.default = { wait = true, turn_end = true, message_turn_end = false, flow_turn_end = false }

-- 턴을 마친 세션 한 줄 → 알림 글과 소리 이름 (옵션 sounds의 칸), 알리지 않으면 nil: 사용자가 멈춘 턴(`cancelled`: 멈췄거나 다른 곳에서
-- 지웠다), 사용자가 이 화면에서 프로세스를 닫아 끝난 턴(closed), 글을 보내지 못해 턴 없이 쉼으로 돌아온 것(턴을 연 것은 있는데 끝 까닭이
-- 없다)은 알리지 않는다. 에이전트가 턴 도중에 끝남(`process_exited`, 끝 까닭 없이 끝남)·오류로 끝남은 error, 그 밖은 turn_end
function M.ended(e, text)
  if e.closed or e.stop_reason == "cancelled" then return nil end
  if e.stop_reason == "process_exited" or (e.state == "exited" and e.stop_reason == nil) then return text.agent_exited, "error" end
  if e.opener ~= nil and e.stop_reason == nil then return nil end
  if e.is_error then return text.turn_failed, "error" end
  return text.turn_ended, "turn_end"
end

-- 턴 끝 알림을 미루나: 잘 끝난 턴인데 그때 백그라운드 작업이 남았다 (오류·에이전트가 끝남은 바로 알린다: 볼 일이 있다)
function M.defer(e, sound)
  return sound == "turn_end" and (e.background_task_count or 0) > 0 and e.state ~= "exited"
end

-- 미룬 턴 끝을 알릴 때가 됐나 (세션 목록의 지금 값): 턴 밖(쉼)이고 백그라운드 작업이 없다
function M.settled(s)
  return s.state == "idle" and (s.background_task_count or 0) == 0
end

-- 턴 중인 상태 (권한 요청·질문을 기다리는 것도 턴 안이다)
local IN_TURN = { running = true, awaiting_permission = true }

-- main이 맡긴 일의 턴인가 (세션의 turn이나 ended 한 줄): main이 보낸 글로 열었거나(session), 그 일을 이어 에이전트가 스스로 열었다(agent:
-- 그 끝도 main에 보고하는 턴이면 코어가 `from_session_id`에 그 main을 적는다)
local function turn_for(t, main_id)
  return t ~= nil and main_id ~= nil and (t.opener == "session" or t.opener == "agent") and t.from_session_id == main_id
end

-- 세션 목록의 sub 하나가 main(`main_id`)의 일을 하는 중인가: main이 띄웠고(`spawned_by`) main이 맡긴 일의 턴이 돈다 (권한 요청·질문을
-- 기다리는 것도). 사용자가 만든 sub, 사용자가 sub에 보낸 글로 연 턴은 아니다. sub 우편함에 쌓인 글은 세지 않는다 (띄우지 못해 남은 글이면
-- 끝없이 미루게 된다. main이 sub를 띄우는 글은 `session_spawn`이 돌아오기 전에 턴을 연다)
function M.working_for(s, main_id)
  return s.spawned_by == main_id and not s.deleting and IN_TURN[s.state] == true and turn_for(s.turn, main_id)
end

-- main의 일을 하는 sub가 있나
function M.any_working(list, main_id)
  for _, s in ipairs(list) do
    if M.working_for(s, main_id) then return true end
  end
  return false
end

-- 이 턴 끝(`on_ui("sessions")`의 ended 한 줄)이 main이 띄운 sub가 main이 맡긴 일로 연 턴의 끝인가 (`list`: 세션 목록의 지금 값). 그렇다면
-- 그 main id: 그 끝 보고가 main으로 간다 (보고는 sub의 턴 끝보다 먼저 main 우편함에 든다)
function M.report_from(e, list)
  if not turn_for(e, e.from_session_id) then return nil end
  for _, s in ipairs(list) do
    if s.session_id == e.session_id then
      return s.spawned_by == e.from_session_id and e.from_session_id or nil
    end
  end
  return nil
end

-- 마지막 백그라운드 작업이 끝난 뒤 이만큼(초)은 sub에 일이 남은 것으로 본다: 작업 목록은 바로 비지만 그 결과로 여는 턴은 첫 글이 올 때 열린다
-- (Claude Code에서 재니 대개 2~3초, 길게는 8초. 코어의 `session.wait`도 이만큼 더 기다린다)
M.ending = 10

-- main이 맡긴 일을 하다 백그라운드 작업을 남긴 채 턴을 마친 sub들을 적는다. `had`: sub id → { main = 그 main id, zero = 작업 수가 0이 된 때 }.
-- 다른 세션의 글로 연 턴은 그대로 둔다 (남은 작업은 여전히 main이 맡긴 것이다). 사용자가 이어받았거나 프로세스가 끝났으면 뺀다
function M.note_tasks(had, ended, list, by, now)
  for _, e in ipairs(ended) do
    local main_id = M.report_from(e, list)
    if main_id then
      had[e.session_id] = e.state ~= "exited" and (e.background_task_count or 0) > 0 and { main = main_id } or nil
    end
  end
  for id, h in pairs(had) do
    local s = by[id]
    if M.dropped(s) or (s.turn ~= nil and s.turn.opener == "user") then
      had[id] = nil
    elseif s.state ~= "idle" or (s.background_task_count or 0) > 0 then
      h.zero = nil
    else
      h.zero = h.zero or now
    end
  end
end

-- main이 맡긴 일의 백그라운드 작업을 남긴 채 쉬는 sub들 ({ [sub id] = true }, 없으면 nil). 마지막 작업이 막 끝나 곧 그 결과로 턴을 열 sub도
function M.left(list, main_id, had, now)
  local out
  for _, s in ipairs(list) do
    local h = had[s.session_id]
    local for_main = (h ~= nil and h.main == main_id) or turn_for(s.turn, main_id)
    if s.spawned_by == main_id and not s.deleting and s.state == "idle" and for_main then
      if (s.background_task_count or 0) > 0 or (h ~= nil and h.zero ~= nil and now - h.zero < M.ending) then
        out = out or {}
        out[s.session_id] = true
      end
    end
  end
  return out
end

-- sub의 턴 끝(ended 한 줄)을 `owed`에 적는 값: main이 보낸 글로 연 턴이면 true, 그 일을 이어 스스로 연 턴이면 "own"(진짜 결과), 그것이 오류로
-- 끝났으면 "error" (사용량 한도면 porchr가 이어 갈 수 있다: 일이 끝난 것이 아니다). `before`: 아직 main이 받지 않은 앞 보고의 값
function M.owed_value(e, before)
  if e.opener == "agent" then return e.is_error and "error" or "own" end
  return before or true
end

-- 다른 세션의 글로 연 main 턴의 끝(ended 한 줄)이 알릴 만한 sub의 보고로 연 턴의 끝이면 그 sub id, 아니면 nil: sub가 일을 이어 스스로 연 턴의
-- 보고를 받았다, 또는 작업이 남았다고 알린(`told`) sub가 보낸 글이다 (그 작업이 프로세스와 함께 끝났다는 보고 등). 여러 sub의 보고를 한
-- 턴에 받으면 보낸 세션은 첫 글의 것뿐이라, main이 쉬고 우편함이 비었으면 온 보고를 모두 본다 (`m`: main의 지금 값)
function M.result(e, owed, told, m)
  local from = e.opener == "session" and e.from_session_id or nil
  if from == nil then return nil end
  local function news(v) return v == "own" or v == "error" end
  if news(owed[from]) or told[from] then return from end
  if owed[from] == nil or not M.no_reports(m) then return nil end
  for id, v in pairs(owed) do
    if news(v) then return id end
  end
  return nil
end

-- 그 일을 시킨 턴의 종류를 보지 못했을 때 (porchr-ui를 다시 켰다): 흐름의 둘째 단계부터는 흐름 넘기기로 연 세션이다
function M.default_kind(m)
  local f = m and m.flow_step
  return f and (f.index or 1) > 1 and "flow_turn_end" or "turn_end"
end

-- main(세션 목록의 지금 값)의 턴 끝 알림을 sub 때문에 미루나: 일하는 sub가 있다, 또는 sub의 끝 보고가 main에 와 있다 (`owed`: main의 글로 턴을
-- 마쳤는데 main이 아직 그 보고로 턴을 마치지 않은 sub id 모음. 우편함에 글이 있거나, 그 sub의 글로 연 main 턴이 이미 돈다)
function M.delegated(m, list, owed)
  if m == nil then return false end
  if M.any_working(list, m.session_id) then return true end
  local t = m.turn
  if IN_TURN[m.state] and t and t.opener == "session" and owed[t.from_session_id or ""] then return true end
  return (m.queued_messages or 0) > 0 and next(owed) ~= nil
end

-- sub 때문에 미룬 턴 끝을 알릴 때가 됐나 (main의 지금 값, [`M.settled`]와 같이): main의 우편함이 비었고 일하는 sub가 없다
function M.subs_settled(m, list)
  return (m.queued_messages or 0) == 0 and not M.any_working(list, m.session_id)
end

-- main에 올 끝 보고가 더 없나 (main의 지금 값, 목록에 없으면 nil): 턴 밖이고 우편함이 비었다 (보고는 그 턴 안에서 `session_wait`가 받았거나,
-- 이어 간 턴이 받았거나, 보내지 않았다)
function M.no_reports(m)
  return m == nil or (not IN_TURN[m.state] and (m.queued_messages or 0) == 0)
end

-- 미룬 턴 끝을 알리지 않고 버리나 (세션 목록의 지금 값, 목록에 없으면 nil): 목록에서 빠졌다, 끝남(프로세스를 닫았다·에이전트가 죽었다·코어가
-- 다시 떴다: 작업은 다 끝난 것이 아니라 같이 끝났다), 지우는 중
function M.dropped(s)
  return s == nil or s.state == "exited" or s.deleting == true
end

return M
