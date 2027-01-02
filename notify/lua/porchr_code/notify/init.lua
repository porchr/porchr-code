-- porchr-code notify: 데스크톱 알림을 언제·어떤 글로 낼지 (플러그인 API 3). 내보내기(벨·OSC 9·OSC 777, tmux 안이면 감싸기)는 엔진의
-- porchr.desktop_notify이고, 방법은 설정 파일 [ui] notify다.
--
-- 사용자가 볼 일이 있을 때만 알린다. 종류마다 설정 파일 [ui]에서 켜고 끈다 (porchr.state().notify):
-- - 답 대기(권한 요청·질문·계획 승인·잡아 둔 글, notify_wait 기본 켬): 엔진이 알려 준 새로 생긴 답 대기(on_ui("sessions")의 waits: 붙을
--   때 이미 기다리던 것은 없다)로. 다른 세션의 답 대기는 화면 알림으로도 (다음 답 대기 세션으로 가는 키와 같이, 설정과 상관없이)
-- - 턴 끝: 엔진이 알려 준 턴을 마친 세션(on_ui("sessions")의 ended: 끝난 때의 턴을 연 것·끝 까닭·백그라운드 작업 수)으로. 보는 세션도
--   같다 (세션을 다시 띄울 때 다시 받는 지난 이벤트와 상관없다). 턴을 연 것으로 종류를 고른다: 사용자가 보낸 글로 연 턴(notify_turn_end
--   기본 켬), 다른 porchr 세션이 보낸 글로 연 턴(main이 띄운 sub의 턴 등, notify_message_turn_end 기본 끔), 흐름 넘기기로 연 턴
--   (notify_flow_turn_end 기본 끔). 에이전트가 스스로 연 턴(백그라운드 작업이 끝났다는 알림을 받았을 때 등)은 알리지 않는다.
--   끝남·오류로 끝남·에이전트가 턴 도중에 끝남을 가르고, 사용자가 멈춘 턴·이 화면에서 프로세스를 닫아 끝난 턴은 알리지 않는다
-- - 백그라운드 작업이 남으면 미룬다: 알릴 턴이 잘 끝났는데 그 세션에 백그라운드 작업이 남았으면 그때는 알리지 않고, 그 세션이 턴 밖이고
--   백그라운드 작업이 없어졌을 때 한 번 알린다 (사이에 에이전트가 스스로 연 턴이 돌아도). 그사이 알릴 턴이 또 끝나면 그것으로 바뀐다.
--   오류로 끝남·에이전트가 끝남은 미루지 않는다. 미룬 채 끝남(프로세스를 닫았다·에이전트가 죽었다·코어가 다시 떴다)·지우는 중이 되면
--   알리지 않고 버린다 (작업이 다 끝난 것이 아니다)
-- - main이 sub에 맡긴 일도 백그라운드 작업처럼 본다 (notify_message_turn_end를 껐을 때, 기본): 알릴 턴이 잘 끝났는데 그 세션이 띄운 sub
--   (spawned_by)가 그 세션이 보낸 글로 연 턴이 돌거나(답 대기도) 그런 sub의 끝 보고가 와 있으면(그 sub가 main의 글로 턴을 마친 것을 보고
--   기억해 둔다: 우편함에 있거나 그 글로 연 main 턴이 돈다) 미룬다. 그 sub의 끝 보고로 이어 간 main 턴의 끝(다른 세션이 보낸 글로 연 턴:
--   따로 알리지 않는다)도 이어서 미루고, main이 쉬고 우편함이 비고 백그라운드 작업과 일하는 sub가 없을 때 "턴과 sub 세션의 일이 끝났다"를 한
--   번. 이어 간 턴이 오류로 끝났거나 에이전트가 끝났으면 그때 알리고 미룬 것은 버린다. sub의 답 대기는 따로 알린다 (미룬 것은 그대로).
--   그 일의 백그라운드 작업을 남긴 채 쉬는 sub는 기다리지 않는다 (개발 서버면 영영 오지 않는다). 대신 저마다 맞는 말로 두 번 알린다: 그때는
--   "턴이 끝났다. sub 세션에 백그라운드 작업이 남았다", 작업이 끝나 sub가 스스로 이어 한 일의 보고로 연 main 턴이 끝나면 "턴과 sub 세션의 일이
--   끝났다"(다른 작업이 아직 남았으면 앞의 말). "끝났다"는 그 순간 남은 작업이 없을 때만 말한다. 둘째는 처음에 그 일을 시킨 턴의 종류 설정을
--   따른다 (흐름 넘기기로 연 턴이면 notify_flow_turn_end). 이미 남았다고 말한 작업뿐이면 그 뒤 main에 보낸 글의 턴 끝은 보통처럼 알린다.
--   사용량 한도로 쉬는 sub·지운 sub·닫은 sub는 일하는 중이 아니다 (한도가 풀려 이어 간 뒤의 끝은 따로 알리지 않는다). notify_message_turn_end를
--   켰으면 sub 때문에 미루지 않는다 (sub의 턴 끝·이어 간 턴의 끝을 따로 받는다)
-- - notify_scope = "this"(기본)면 보는 세션 것만, "all"이면 모든 세션 것 (종류 설정은 그대로 따른다: "all"이어도 다른 세션이 보낸 글로 연
--   턴의 끝은 notify_message_turn_end를 켜야 알린다). 턴 끝은 끝난 때 본다. [ui] notify = "off"면 데스크톱 알림·벨이 없다
-- 제목은 `porchr · <세션 이름>`. 이 플러그인을 끄면([ui] disable = ["porchr-code.notify"]) 답 대기·턴 끝 알림이 없다.
--
-- 화면의 알림 창(porchr.notify와 엔진의 알림을 대화 창 오른쪽 위에 몇 초)도 이 플러그인이다: notices.lua. 끄면 엔진이 알림을 창 없이 맨 아래
-- 줄 끝에 보인다
--
-- 소리 (옵션 porchr.opt.sounds, 사용자 init.lua에서, 기본은 없음): { turn_end = 경로, error = 경로, wait = 경로, volume = 0~1 }.
-- 데스크톱 알림과 같은 때 낸다 (답 대기 → wait, 턴 끝 → turn_end, 오류로 끝남·에이전트가 턴 도중에 끝남 → error. 같은 종류 설정·
-- notify_scope·미루기를 따른다). [ui] notify = "off"여도 낸다 (그것은 데스크톱 알림을 내보내는 길이다). 경로는 절대 경로나 ~/ (사용자
-- init.lua는 이 플러그인 뒤에 읽으니 처음 화면 크기를 받을 때 읽는다). 한 번에 같은 소리는 하나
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
  turn_and_tasks = L("턴과 백그라운드 작업이 끝났다", "The turn and its background tasks finished"),
  turn_and_subs = L("턴과 sub 세션의 일이 끝났다", "The turn and the work of its sub sessions finished"),
  turn_left_tasks = L("턴이 끝났다. sub 세션에 백그라운드 작업이 남았다", "Turn finished. Background tasks are still running in a sub session"),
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

-- 알림 설정 (설정 파일 [ui] notify·notify_scope와 종류마다 켜고 끄기)
local function settings()
  local st = P.state() or {}
  return st, st.notify or {}
end

-- 종류 설정이 켜져 있나 (없으면 기본값)
local function enabled(n, key)
  local v = n[key]
  if v == nil then v = model.default[key] end
  return v == true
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

-- 미룬 턴 끝 알림: 세션 id → { sound = 낼 소리 이름, subs = sub에 맡긴 일도 기다리나 } (백그라운드 작업·sub의 일이 다 끝나면 알린다)
local deferred = {}
M.deferred = deferred

-- main id → { [sub id] = true | "own" | "error" }: main이 띄운 sub가 main이 맡긴 일로 연 턴을 마쳤다 (값은 model.owed_value. 그 끝 보고가 main
-- 우편함에 있거나 그 글로 연 main 턴이 돈다). main이 턴 밖이고 우편함이 비면 뺀다
local owed = {}
M.owed = owed

-- 백그라운드 작업을 남긴 sub (model.note_tasks), main id → { [작업이 남았다고 알린 sub id] = 그때 알린 턴의 종류 }, main id → 지금 하는 일을 시킨
-- 턴의 종류 (종류는 알림 설정 이름)
local had, told, root = {}, {}, {}
M.had, M.told, M.root = had, told, root

P.on_ui("sessions", function(ev)
  local st, n = settings()
  local ended = ev.ended or {}
  local kinds = {}
  local function alert(id, what, sound)
    kinds[#kinds + 1] = sound
    if n.method ~= "off" then send(id, what) end
  end
  local mine = function(id) return n.scope == "all" or id == st.session_id end
  -- 새로 생긴 답 대기: 데스크톱 알림·소리 (notify_wait, notify_scope), 다른 세션 것은 화면 알림도
  for _, w in ipairs(ev.waits or {}) do
    local what = model.wait(w, TEXT)
    if enabled(n, "wait") and mine(w.session_id) then alert(w.session_id, what, "wait") end
    if w.session_id ~= st.session_id then
      local k = P.keymap.lookup("session.next_waiting")
      local hint = k and (" (" .. k .. " " .. TEXT.hint_go .. ")") or ""
      P.notify(string.format(TEXT.other_waiting, label_of(w.session_id), what, hint))
    end
  end
  if #ended == 0 and not next(deferred) and not next(owed) and not next(had) then
    if #kinds > 0 then play(kinds) end
    return
  end
  -- 세션 목록의 지금 값
  local list, by = P.sessions() or {}, {}
  for _, s in ipairs(list) do by[s.session_id] = s end
  model.note_tasks(had, ended, list, by, os.time())
  -- sub에 맡긴 일로 미루나: notify_message_turn_end를 켰으면 sub의 턴 끝을 따로 받으니 미루지도, 남은 작업을 말하지도 않는다
  local wait_subs = not enabled(n, "message_turn_end")
  -- 잘 끝난 턴 하나를 알린다. sub에 작업이 남았으면 그렇다고 한다: 아직 말하지 않은 작업이 있거나, sub에 맡긴 일까지 끝났다고 말할 참(`subs`)이면
  local function finish(id, text, subs, key)
    local left = wait_subs and model.left(list, id, had, os.time()) or nil
    for sub in pairs(left or {}) do
      local before = (told[id] or {})[sub]
      if subs or not before then text = TEXT.turn_left_tasks end
      left[sub] = before or key
    end
    told[id] = left
    alert(id, text, "turn_end")
  end
  -- main이 띄운 sub가 main이 맡긴 일로 연 턴을 마쳤다: 그 끝 보고가 main으로 간다 (main의 턴 끝보다 뒤에 적힌 sub의 끝도 먼저 본다)
  for _, e in ipairs(ended) do
    local main_id = model.report_from(e, list)
    if main_id then
      local o = owed[main_id] or {}
      owed[main_id] = o
      o[e.session_id] = model.owed_value(e, o[e.session_id])
      -- main이 그 sub에 일을 더 맡겼다: 작업이 남았으면 새로 말한다
      if told[main_id] and e.opener == "session" then told[main_id][e.session_id] = nil end
    end
  end
  -- 턴을 마친 세션 (보는 세션도): 턴을 연 것으로 종류를 고르고, 백그라운드 작업이나 sub에 맡긴 일이 남았으면 미룬다
  for _, e in ipairs(ended) do
    local id, key = e.session_id, model.turn_kind(e)
    local d = deferred[id]
    -- sub의 끝 보고로 연 턴인가, 그것이 알릴 만한 결과면 어느 sub의 것인가 (처음에 그 일을 시킨 턴의 종류를 따른다)
    local from = e.from_session_id or ""
    local from_sub = e.opener == "session" and owed[id] ~= nil and owed[id][from] ~= nil
    local result = wait_subs and model.result(e, owed[id] or {}, told[id] or {}, by[id]) or nil
    local said = result and (told[id] or {})[result]
    if result then
      key = said or root[id] or model.default_kind(by[id])
    elseif key and not from_sub and not (by[from] and by[from].spawned_by == id) then
      -- 자기 sub가 보낸 글로 연 턴은 앞의 일을 잇는 것이다
      root[id] = key
    end
    if wait_subs and d and d.subs and (from_sub or result) then
      -- sub의 끝 보고 등으로 이어 간 main 턴: 미룬 것을 이어서 미룬다. 오류로 끝났거나 에이전트가 끝났으면 바로 (볼 일이 있다)
      local what, sound = model.ended(e, TEXT)
      if sound == "error" then
        deferred[id] = nil
        alert(id, what, sound)
      end
    elseif key and enabled(n, key) and (mine(id) or said) then
      -- 작업이 남았다고 알린 일의 결과는 그사이 다른 세션을 보고 있어도 (미룬 알림과 같다)
      local what, sound = model.ended(e, TEXT)
      if what and sound ~= "turn_end" then
        deferred[id] = nil
        alert(id, what, sound)
      elseif what then
        -- 진짜 결과일 때만 일이 끝났다고 한다. 오류나 프로세스가 끝났다는 보고면 턴이 끝났다고만
        local subs = result ~= nil and owed[id] ~= nil and owed[id][result] == "own" and not model.dropped(by[result])
        local busy = wait_subs and key ~= "message_turn_end" and e.state ~= "exited" and model.delegated(by[id], list, owed[id] or {})
        if model.defer(e, sound) or busy then
          deferred[id] = { sound = sound, subs = busy or subs, key = key }
        else
          deferred[id] = nil
          finish(id, subs and TEXT.turn_and_subs or what, subs, key)
        end
      end
    end
  end
  -- 기다릴 끝 보고가 없는 main은 잊는다 (턴 밖이고 우편함이 비었다, 목록에서 빠졌다)
  for id in pairs(owed) do
    if model.no_reports(by[id]) or next(owed[id]) == nil then owed[id] = nil end
  end
  -- 미룬 턴 끝: 그 세션이 쉬고 백그라운드 작업이 없어졌으면(sub에 맡긴 일도 기다리면 우편함이 비고 일하는 sub도 없으면) 한 번. 끝남·지우는
  -- 중이 되거나 목록에서 빠진 세션은 알리지 않고 버린다 (작업이 다 끝난 것이 아니라 프로세스와 같이 끝났다)
  for id, d in pairs(deferred) do
    local s = by[id]
    if model.dropped(s) then
      deferred[id] = nil
    elseif model.settled(s) then
      if wait_subs and model.any_working(list, id) then
        -- 자기 작업을 기다리는 사이 sub가 일을 이었다: 그 끝 보고까지
        d.subs = true
      elseif not d.subs or model.subs_settled(s, list) then
        deferred[id] = nil
        finish(id, d.subs and TEXT.turn_and_subs or TEXT.turn_and_tasks, d.subs, d.key)
      end
    end
  end
  for _, t in ipairs({ told, root }) do
    for id in pairs(t) do
      if by[id] == nil then t[id] = nil end
    end
  end
  if #kinds > 0 then play(kinds) end
end)

return M
