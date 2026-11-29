-- porchr-code notify의 글 규칙: 받은 값(턴 끝 이벤트·세션 목록)을 고치지 않고 알림 글만 고른다. 에이전트의 글은 넣지 않는다
-- (잘라 넣으면 편집이 된다: 출력은 편집하지 않고 모두 보여 준다)
local M = {}

-- 세션의 보이는 이름 (이름이 없으면 세션 id 앞 8글자): 세션 고르기·트리와 같다
function M.label(s)
  if s.title then return s.title end
  return tostring(s.session_id or ""):sub(1, 8)
end

-- 보는 세션의 턴 끝 이벤트(`turn_ended`의 payload) → 알림 글. 사용자가 멈춘 턴(`cancelled`: 멈췄거나 다른 곳에서 지웠다)은 nil
function M.turn_end(p, text)
  if p.stopReason == "cancelled" then return nil end
  if p.stopReason == "process_exited" then return text.agent_exited end
  if p.isError then return text.turn_failed end
  return text.turn_ended
end

-- 보는 세션의 턴 끝 이벤트 → 낼 소리 이름 (옵션 sounds의 칸): 멈춘 턴은 nil, 오류로 끝남·에이전트가 턴 도중에 끝남은 error
function M.turn_end_sound(p)
  if p.stopReason == "cancelled" then return nil end
  if p.stopReason == "process_exited" or p.isError then return "error" end
  return "turn_end"
end

-- 새로 생긴 답 대기(`on_ui("sessions")`의 waits 한 줄) → 알림 글: 권한 요청은 도구 제목, 질문은 질문 글 그대로 (자르는 것은 엔진의 알림 내보내기)
function M.wait(w, text)
  if w.kind == "plan" then return text.plan end
  if w.kind == "held" then return string.format(text.held, w.text or "") end
  if w.kind == "question" then return string.format(text.question, w.text or "") end
  return string.format(text.permission, w.text or "")
end

-- 다른 세션이 턴을 마쳤다 (`on_ui("sessions")`의 ended 한 줄: 쉼이면 턴 끝, 끝남이면 에이전트가 턴 도중에 끝났다)
function M.ended(e, text)
  if e.state == "exited" then return text.agent_exited end
  return text.turn_ended
end

return M
