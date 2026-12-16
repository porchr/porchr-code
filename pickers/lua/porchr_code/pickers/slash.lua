-- porchr-code pickers: porchr가 맡는 입력창 슬래시 명령의 표 (porchr.slash.register, 플러그인 API 3).
--
-- porchr는 Claude Code를 `-p`로 띄워서, 터미널 claude의 화면 명령 중 여럿(`/login`·`/status`·`/resume` …)은 Claude Code에 보내면
-- `Unknown command`다. 그중 porchr에 같은 기능이 있는 것을 그 동작으로 잇는다: 입력창에서 보낸 글이 이 표의 명령이면 엔진은 Claude에
-- 보내지 않고 그 동작을 부른다 (턴 중에도, 쓴 명령은 입력창에서 지운다). 슬래시 메뉴에는 이 명령이 `(porchr)` 표시로 보이고, 같은 이름의
-- Claude 명령은 가린다. 표에 없는 명령은 그대로 Claude에 간다 (모르는 명령이면 Claude Code의 글이 그대로 보인다).
--
-- 명령 뒤 글은 `arg`가 있는 명령만 받는다 (`/model sonnet` → 그 모델을 골라 둔 창, `/resume 1a2b` → 그 글로 거른 이어받기 창). 받지 않는
-- 명령 뒤에 글이 있으면(`/plan 이걸 계획해줘`) Claude에 그대로 간다.
local P = porchr
local L = require("porchr_code.pickers.common").L

local M = {}

-- 이름, 부를 동작, 늘 주는 인자, 뒤 글을 받을 칸, 다른 이름, 인자 힌트, 설명
M.commands = {
  { name = "model", action = "session.spec", arg = "model", hint = "[model]",
    desc = L("이 세션의 모델·effort·권한 모드 창", "Model, effort and permission mode of this session") },
  { name = "effort", action = "session.spec", arg = "effort", hint = "[level]",
    desc = L("이 세션의 모델·effort·권한 모드 창 (effort)", "Model, effort and permission mode of this session (effort)") },
  { name = "plan", action = "session.spec.set", args = { permission_mode = "plan" },
    desc = L("권한 모드를 plan으로", "Switch the permission mode to plan") },
  { name = "login", action = "agent.login",
    desc = L("Claude Code 로그인 (porchr login)", "Log in to Claude Code (porchr login)") },
  { name = "status", action = "session.info",
    desc = L("세션 정보: spec, 에이전트 판·로그인", "Session info: spec, agent version and login") },
  { name = "resume", action = "session.adopt", arg = "text", aliases = { "continue" }, hint = "[id or name]",
    desc = L("Claude Code 대화 이어받기", "Adopt a Claude Code conversation") },
  { name = "branch", action = "session.fork",
    desc = L("이 대화를 잇는 새 세션 (fork)", "Fork: a new session that continues this conversation") },
  { name = "tasks", action = "tasks.jump", aliases = { "bashes" },
    desc = L("백그라운드 작업으로", "Go to the background tasks") },
  { name = "help", action = "keymap.list",
    desc = L("키맵 목록", "Keymaps") },
  { name = "exit", action = "quit", aliases = { "quit" },
    desc = L("porchr-ui 닫기 (그 뒤 코어는 설정 [core] on_ui_quit대로)", "Quit porchr-ui (the core then follows [core] on_ui_quit)") },
}

for _, c in ipairs(M.commands) do
  P.slash.register(c.name, { action = c.action, args = c.args, arg = c.arg, aliases = c.aliases, hint = c.hint, desc = c.desc })
end

return M
