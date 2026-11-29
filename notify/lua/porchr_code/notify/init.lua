-- porchr-code notify: 데스크톱 알림을 언제·어떤 글로 낼지 (플러그인 API 3). 내보내기(벨·OSC 9·OSC 777, tmux 안이면 감싸기)는 엔진의
-- porchr.desktop_notify이고, 방법은 설정 파일 [ui] notify다.
--
-- 답 대기(권한 요청·질문·계획 승인·잡아 둔 글)와 턴 끝을 알린다:
-- - 답 대기: 엔진이 알려 준 새로 생긴 답 대기(on_ui("sessions")의 waits: 붙을 때 이미 기다리던 것은 없다)로. 보는 세션 것, 설정 파일
--   [ui] notify_scope = "all"이면 다른 세션 것도. 다른 세션의 답 대기는 화면 알림으로도 (다음 답 대기 세션으로 가는 키와 같이)
-- - 턴 끝, 보는 세션: 턴 끝 이벤트(turn_ended)로. 끝남·오류로 끝남·에이전트가 턴 도중에 끝남을 가르고, 사용자가 멈춘 턴은 알리지 않는다.
--   세션을 열 때 다시 받는 지난 이벤트는 건너뛴다 (porchr.state().replay_seq)
-- - 턴 끝, 다른 세션: notify_scope = "all"일 때, 엔진이 알려 준 턴을 마친 세션(on_ui("sessions")의 ended)으로
-- - 설정 파일 [ui] notify_turn_end = false면 턴 끝은 알리지 않는다 (답 대기는 알린다), [ui] notify = "off"면 데스크톱 알림·벨이 없다
-- 제목은 `porchr · <세션 이름>`. 이 플러그인을 끄면([ui] disable = ["porchr-code.notify"]) 답 대기·턴 끝 알림이 없다.
--
-- 화면의 알림 창(porchr.notify와 엔진의 알림을 대화 창 오른쪽 위에 몇 초)도 이 플러그인이다: notices.lua. 끄면 엔진이 알림을 창 없이 맨 아래
-- 줄 끝에 보인다
--
-- 소리 (옵션 porchr.opt.sounds, 사용자 init.lua에서, 기본은 없음): { turn_end = 경로, error = 경로, wait = 경로, volume = 0~1 }.
-- 데스크톱 알림과 같은 때 낸다 (답 대기 → wait, 턴 끝 → turn_end, 오류로 끝남·에이전트가 턴 도중에 끝남 → error. notify_scope·
-- notify_turn_end를 따른다). [ui] notify = "off"여도 낸다 (그것은 데스크톱 알림을 내보내는 길이다). 경로는 절대 경로나 ~/ (사용자 init.lua는
-- 이 플러그인 뒤에 읽으니 처음 화면 크기를 받을 때 읽는다). 한 번에 같은 소리는 하나
local P = porchr
local model = require("porchr_code.notify.model")
local notices = require("porchr_code.notify.notices")

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  permission = L("권한 요청: %s", "Permission request: %s"),
  plan = L("계획 승인", "Plan approval"),
  held = L("잡아 둔 글: %s", "Held message: %s"),
  question = L("질문: %s", "Question: %s"),
  other_waiting = L("다른 세션이 답을 기다린다: %s · %s%s", "Another session is waiting for an answer: %s · %s%s"),
  hint_go = L("가기", "go"),
  turn_ended = L("턴이 끝났다", "Turn finished"),
  turn_failed = L("턴이 오류로 끝났다", "Turn ended with an error"),
  agent_exited = L("에이전트가 턴 도중에 끝났다", "The agent exited during the turn"),
}

local M = { model = model, text = TEXT, notices = notices }

-- 소리 이름 → porchr.sound 번호 (처음 화면 크기를 받을 때 읽는다: 사용자 init.lua가 옵션을 놓은 뒤)
local sounds
local function load_sounds()
  sounds = {}
  local o = P.opt.sounds
  if type(o) ~= "table" then return end
  for _, k in ipairs({ "turn_end", "error", "wait" }) do
    if type(o[k]) == "string" and o[k] ~= "" then
      local id, why = P.sound.load(o[k])
      if id then sounds[k] = id else P.notify(why, "warn") end
    end
  end
end

-- 이 고리 한 번에 낼 소리 (같은 소리는 한 번)
local function play(kinds)
  if not sounds then load_sounds() end
  local o = type(P.opt.sounds) == "table" and P.opt.sounds or {}
  local v = tonumber(o.volume)
  local opts = v and { volume = math.max(0, math.min(1, v)) } or nil
  local done = {}
  for _, k in ipairs(kinds) do
    if sounds[k] and not done[k] then
      done[k] = true
      P.sound.play(sounds[k], opts)
    end
  end
end

P.on_ui("resize", function()
  if not sounds then load_sounds() end
end)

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
  if ev.seq <= (st.replay_seq or 0) or n.turn_end == false then return end
  local sound = model.turn_end_sound(ev.payload or {})
  if sound then play({ sound }) end
  if n.method == "off" then return end
  local what = model.turn_end(ev.payload or {}, TEXT)
  if what then send(ev.sessionId, what) end
end)

P.on_ui("sessions", function(ev)
  local st, n = settings()
  local kinds = {}
  -- 새로 생긴 답 대기: 보는 세션 것(notify_scope = "all"이면 다른 세션 것도)은 데스크톱 알림·소리, 다른 세션 것은 화면 알림도
  for _, w in ipairs(ev.waits or {}) do
    local what = model.wait(w, TEXT)
    if n.scope == "all" or w.session_id == st.session_id then
      kinds[#kinds + 1] = "wait"
      if n.method ~= "off" then send(w.session_id, what) end
    end
    if w.session_id ~= st.session_id then
      local k = P.keymap.lookup("session.next_waiting")
      local hint = k and (" (" .. k .. " " .. TEXT.hint_go .. ")") or ""
      P.notify(string.format(TEXT.other_waiting, label_of(w.session_id), what, hint))
    end
  end
  -- 다른 세션의 턴 끝 (notify_scope = "all"). 보는 세션은 위의 턴 끝 이벤트가 알린다
  if n.turn_end ~= false and n.scope == "all" then
    for _, e in ipairs(ev.ended or {}) do
      if e.session_id ~= st.session_id then
        kinds[#kinds + 1] = e.state == "exited" and "error" or "turn_end"
        if n.method ~= "off" then send(e.session_id, model.ended(e, TEXT)) end
      end
    end
  end
  if #kinds > 0 then play(kinds) end
end)

return M
