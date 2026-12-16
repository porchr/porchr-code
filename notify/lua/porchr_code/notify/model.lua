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

-- 미룬 턴 끝을 알리지 않고 버리나 (세션 목록의 지금 값, 목록에 없으면 nil): 목록에서 빠졌다, 끝남(프로세스를 닫았다·에이전트가 죽었다·코어가
-- 다시 떴다: 작업은 다 끝난 것이 아니라 같이 끝났다), 지우는 중
function M.dropped(s)
  return s == nil or s.state == "exited" or s.deleting == true
end

return M
