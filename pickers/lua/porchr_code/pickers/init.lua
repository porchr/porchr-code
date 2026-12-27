-- porchr-code pickers: 키·입력에 붙어 뜨는 창 (플러그인 API 3).
-- - which-key 창 "which_key": 앞 키(leader 등)를 누르고 잠깐 있으면 다음에 누를 수 있는 키 (which_key.lua)
-- - 자동완성 메뉴 "completion"·설명 창 "completion_docs": 슬래시 명령·낱말·@ 경로 후보와 고른 명령의 설명 (completion.lua)
-- - 고르기 창 "ui_select"·글 받는 창 "ui_input": porchr.ui.select·porchr.ui.input (vim.ui 모양, 뒤에 읽은 플러그인이 덮을 수 있다, select.lua)
-- - 목록 창: 키맵 목록·창 도움말·지난 알림·테마 고르기·흐름 보기·세션 정보·구독 사용량 (같은 이름의 동작, porchr.ui.select 위에, lists.lua)
-- - 세션 고르기 "session_pick"(session.pick)·세션 이름 바꾸기 "session_rename"(session.rename)·세션 찾기 "session_search"(search.sessions):
--   sessions.lua·search.lua (거르는 줄이 위에 있는 고르기 창은 pick_win.lua, 같이 쓰는 셈은 common.lua). 세션 찾기는 porchr.fetch("search")로
--   코어 색인에서 찾고 porchr.action("search.go")로 그 결과에 간다. 이 플러그인이 없으면 그 창들도 없다 (그 키는 등록한 플러그인이 없다고 알린다)
-- - 보낸 글 찾기 "history_search"(search.history, history.lua): porchr.fetch("prompt_history")로 사용자가 보낸 글에서 찾고, 고른 글은
--   porchr.action("input.set")으로 입력창에 넣는다 (보내지 않는다)
-- - 폴더 골라 새 세션 "session_folder"(session.new_folder, folder.lua: 폴더는 porchr.fs로 읽는다)·에이전트 세션 이어받기 "session_adopt"
--   (session.adopt, adopt.lua: 목록은 porchr.fetch("agent_sessions"), 이어받기는 porchr.action("session.adopt_id"), 충돌 창은 엔진 확인 창
--   session.adopt_conflict). 이 플러그인이 없으면 그 창들도 없다 (그 키는 등록한 플러그인이 없다고 알린다)
-- - 에이전트 골라 새 세션(session.new_agent, agent.lua, porchr.ui.select 위에): 목록은 porchr.agents(), 만들기는 porchr.action("session.new")
-- - 모델·effort·권한 모드 창 "session_spec"(session.spec, spec.lua): porchr.models()·porchr.status().spec을 그리고 정하면
--   porchr.action("session.spec.set")으로 코어에. 입력창 /model·/effort도 이 동작이다 (slash.lua). 이 플러그인이 없으면 이 창도 없다
-- - porchr가 맡는 입력창 슬래시 명령의 표 (slash.lua, porchr.slash.register): /model·/effort·/plan·/login·/status·/resume·/branch·
--   /tasks·/help·/exit을 Claude에 보내지 않고 porchr 동작으로 (이 플러그인이 없으면 그 명령은 Claude에 그대로 간다)
-- - canvas 고르기(canvas.pick)·buffer 고르기(buffer.pick) (canvas.lua, porchr#46): .porchr/canvas/ 캔버스·세션 폴더 .md를 porchr.fs로 읽어
--   porchr.action("canvas.open")으로, 이 탭 buffer 목록(porchr.tabs())을 porchr.action("buffer.select")로
-- - 휴지통(trash.view, trash.lua, porchr.ui.select 위에): 목록은 porchr.fetch("trash"), 되살리기·영구히 지우기는 porchr.action("trash.restore")·
--   porchr.action("trash.empty") (지우기는 엔진의 확인 창을 거친다)
-- - 처음 실행 창 "setup" (setup.lua): 엔진이 연 창을 porchr.setup.get()으로 읽어 그리고 porchr.setup.claim으로 맡는다. 답은 porchr.setup.answer로
--   (엔진이 지킨다). 이 플러그인이 없거나 고장 나면 엔진이 최소판 처음 실행 창을 띄운다
--
-- 엔진(porchr-ui)과 나누는 것: 무엇을 띄우고(언제·어떤 키·어떤 후보) 무엇을 넣나와 키는 엔진이 갖는다. 이 플러그인은 엔진이 읽어 준 것
-- (porchr.keys.pending()·porchr.completion())을 그린다. 자동완성 메뉴는 그린 뒤 porchr.completion.claim으로 맡는다: 이 플러그인이 없거나
-- 고장 나 맡지 않으면 엔진이 색 없는 최소판 메뉴를 그린다 (설명 창 없이). which-key 창은 이 플러그인이 없으면 뜨지 않는다 (키는 그대로 돈다).
-- 목록 창은 엔진이 읽어 준 것(porchr.keymap.list()·porchr.flows() …)으로 이 플러그인이 글과 창을 정한다: 이 플러그인이 없으면 목록 창도 없다
-- (그 키는 등록한 플러그인이 없다고 알린다). 찾기 줄(/)은 머리줄 자리의 statusline 플러그인이 그린다
local M = {
  which_key = require("porchr_code.pickers.which_key"),
  completion = require("porchr_code.pickers.completion"),
  select = require("porchr_code.pickers.select"),
  lists = require("porchr_code.pickers.lists"),
  sessions = require("porchr_code.pickers.sessions"),
  search = require("porchr_code.pickers.search"),
  history = require("porchr_code.pickers.history"),
  folder = require("porchr_code.pickers.folder"),
  adopt = require("porchr_code.pickers.adopt"),
  agent = require("porchr_code.pickers.agent"),
  setup = require("porchr_code.pickers.setup"),
  spec = require("porchr_code.pickers.spec"),
  slash = require("porchr_code.pickers.slash"),
  canvas = require("porchr_code.pickers.canvas"),
  trash = require("porchr_code.pickers.trash"),
}
return M
