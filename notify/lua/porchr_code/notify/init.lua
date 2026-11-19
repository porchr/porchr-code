-- porchr-code notify: 데스크톱 알림을 언제·어떤 글로 낼지 (플러그인 API 3). 내보내기(벨·OSC 9·OSC 777, tmux 안이면 감싸기)는 엔진의
-- porchr.desktop_notify이고, 방법은 설정 파일 [ui] notify다.
--
-- 지금은 턴 끝을 알린다 (권한 요청·질문 알림은 아직 엔진이 낸다):
-- - 보는 세션: 턴 끝 이벤트(turn_ended)로. 끝남·오류로 끝남·에이전트가 턴 도중에 끝남을 가르고, 사용자가 멈춘 턴은 알리지 않는다.
--   세션을 열 때 다시 받는 지난 이벤트는 건너뛴다 (porchr.state().replay_seq)
-- - 다른 세션: 설정 파일 [ui] notify_scope = "all"일 때, 엔진이 알려 준 턴을 마친 세션(on_ui("sessions")의 ended)으로
-- - 설정 파일 [ui] notify_turn_end = false면 턴 끝은 알리지 않는다
-- 제목은 `porchr · <세션 이름>`. 이 플러그인을 끄면([ui] disable = ["porchr-code.notify"]) 턴 끝 알림이 없다
local P = porchr
local model = require("porchr_code.notify.model")

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  turn_ended = L("턴이 끝났다", "Turn finished"),
  turn_failed = L("턴이 오류로 끝났다", "Turn ended with an error"),
  agent_exited = L("에이전트가 턴 도중에 끝났다", "The agent exited during the turn"),
}

local M = { model = model, text = TEXT }

-- 알림 설정 (설정 파일 [ui] notify·notify_scope·notify_turn_end)
local function settings()
  local st = P.state() or {}
  return st, st.notify or {}
end

local function label_of(id)
  for _, s in ipairs(P.sessions() or {}) do
    if s.session_id == id then return model.label(s) end
  end
  return model.label({ session_id = id })
end

local function send(id, what)
  P.desktop_notify("porchr · " .. label_of(id), what)
end

-- 보는 세션의 턴 끝
P.on("turn_ended", function(ev)
  local st, n = settings()
  if ev.seq <= (st.replay_seq or 0) or n.method == "off" or n.turn_end == false then return end
  local what = model.turn_end(ev.payload or {}, TEXT)
  if what then send(ev.sessionId, what) end
end)

-- 다른 세션의 턴 끝 (notify_scope = "all"). 보는 세션은 위의 턴 끝 이벤트가 알린다
P.on_ui("sessions", function(ev)
  local st, n = settings()
  if n.method == "off" or n.turn_end == false or n.scope ~= "all" then return end
  for _, e in ipairs(ev.ended or {}) do
    if e.session_id ~= st.session_id then send(e.session_id, model.ended(e, TEXT)) end
  end
end)

return M
