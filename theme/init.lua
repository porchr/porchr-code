-- porchr-code theme 플러그인: 기본 테마와 nerd 아이콘 세트 (플러그인 API 3).
-- 테마 파일은 이 폴더의 themes/*.toml이다 (porchr-ui가 읽는다: 이 Lua는 테마를 고르지 않고 기본값만 놓는다).
-- 고르는 차례는 설정 파일 [ui] theme > porchr.opt.theme(이 플러그인이 놓은 기본값, 사용자 init.lua가 바꿀 수 있다) > 색 없는 기본.
-- 아이콘 세트는 설정 파일 [ui] icons > porchr.opt.icons > "plain"으로 porchr-ui가 고른다. 이 플러그인은 "nerd" 세트를 정의만 한다
-- (Nerd Fonts v3 글리프, 글꼴은 터미널 몫).

if porchr.opt.theme == nil or porchr.opt.theme == "" then
  porchr.opt.theme = "terminal"
end

-- 엔진이 대화 글·옮기는 동안의 내장 부품(보드·알림)에 쓰는 아이콘(이름은 porchr-ui src/icons.rs의 아이콘 이름)과,
-- 이 묶음의 부품 플러그인이 porchr.icons.get으로 읽는 아이콘 (트리: FolderClosed·FolderOpen·Picked, 트리·세션 고르기 창: SessionDeleting).
-- 도는 아이콘(돌고 있는 세션·턴 진행)은 두 세트 모두 Claude Code와 같은 애니메이션이라 여기 없다.
-- 2026-11-04~18 CaskaydiaCove Nerd Font에 다 있는 것을 확인했다
porchr.icons.set("nerd", {
  SessionIdle = "\u{f444}",    -- nf-oct-dot_fill (쉼·끝남은 작은 점)
  SessionWaiting = "\u{f059}", -- nf-fa-question_circle
  SessionExited = "\u{f4c3}",  -- nf-oct-dot
  SessionDeleting = "\u{f1f8}", -- nf-fa-trash (지우는 중, 트리·세션 고르기 창. plain은 ✗)
  FolderClosed = "\u{e5ff}",   -- nf-custom-folder (neo-tree 기본)
  FolderOpen = "\u{e5fe}",     -- nf-custom-folder_open
  Picked = "\u{f00c}",         -- nf-fa-check
  ToolRunning = "\u{f252}",    -- nf-fa-hourglass_half
  ToolDone = "\u{f00c}",       -- nf-fa-check
  ToolFailed = "\u{f00d}",     -- nf-fa-times
  ToolUnknown = "\u{f128}",    -- nf-fa-question
  Plan = "\u{f0ae}",           -- nf-fa-tasks
  Permission = "\u{f023}",     -- nf-fa-lock
  Question = "\u{f059}",       -- nf-fa-question_circle
  Error = "\u{f071}",          -- nf-fa-exclamation_triangle
  AgentWaiting = "\u{f0f3}",   -- nf-fa-bell
  Background = "\u{f085}",     -- nf-fa-cogs
  Mail = "\u{f0e0}",           -- nf-fa-envelope
  MailReport = "\u{f112}",     -- nf-fa-reply
  FlowGate = "\u{f064}",       -- nf-fa-share
  FlowReport = "\u{f090}",     -- nf-fa-sign_in
  Subs = "\u{f0e8}",           -- nf-fa-sitemap
  Forked = "\u{f402}",         -- nf-oct-repo_forked
  Adopted = "\u{f02fa}",       -- nf-md-import
  AutoWaiting = "\u{f252}",    -- nf-fa-hourglass_half
  AutoContinued = "\u{f04b}",  -- nf-fa-play
  AutoStopped = "\u{f04d}",    -- nf-fa-stop
  BoardDecision = "\u{f02e}",  -- nf-fa-bookmark
  BoardQuestion = "\u{f059}",  -- nf-fa-question_circle
  BoardTodo = "\u{f096}",      -- nf-fa-square_o
  BoardDone = "\u{f046}",      -- nf-fa-check_square_o
  BoardNote = "\u{f24a}",      -- nf-fa-sticky_note_o
  BoardCustom = "\u{f02b}",    -- nf-fa-tag
  NotifyWarn = "\u{f071}",     -- nf-fa-exclamation_triangle
  NotifyError = "\u{f057}",    -- nf-fa-times_circle
  -- 도구 종류 (도구 블록에서 상태 아이콘 뒤. 없는 종류는 ToolKindOther)
  ToolKindRead = "\u{f0f6}",       -- nf-fa-file_text_o
  ToolKindEdit = "\u{f040}",       -- nf-fa-pencil
  ToolKindDelete = "\u{f1f8}",     -- nf-fa-trash
  ToolKindMove = "\u{f0ec}",       -- nf-fa-exchange
  ToolKindSearch = "\u{f002}",     -- nf-fa-search
  ToolKindExecute = "\u{f120}",    -- nf-fa-terminal
  ToolKindThink = "\u{f0eb}",      -- nf-fa-lightbulb_o
  ToolKindFetch = "\u{f0ac}",      -- nf-fa-globe
  ToolKindSwitchMode = "\u{f013}", -- nf-fa-cog
  ToolKindOther = "\u{f0ad}",      -- nf-fa-wrench
})

-- 배경 그림 (옵션 porchr.opt.background, 사용자 init.lua에서): { transcript = 경로, input = 경로 }. PNG·GIF, 절대 경로나 ~/.
-- 대화 창·입력창 글 아래(z = -1: 테마가 칠한 바탕 위, 글 아래)에 창 글 칸을 채우게(fit = "cover") 놓는다. 기본은 없음.
-- 사용자 init.lua는 이 플러그인 뒤에 읽으니 처음 화면 크기를 받을 때 놓는다. 글 아래 그림을 그리지 않는 곳(그림을 못 그리는
-- 터미널, 상대 놓기를 모르는 바깥 터미널의 tmux 안: porchr.image.support().under_text = false)에서도 놓아 두고 한 번 알린다 (엔진이
-- 그리지 않는다). 다른 놓기(z·fit·상자)는
-- 사용자 init.lua에서 porchr.image.place로 직접
local ko = type(porchr.lang) == "function" and porchr.lang() == "ko"
local bg_placed = false
porchr.on_ui("resize", function()
  if bg_placed then return end
  bg_placed = true
  local bg = porchr.opt.background
  if type(bg) ~= "table" then return end
  local any = false
  for _, win in ipairs({ "transcript", "input" }) do
    local path = bg[win]
    if type(path) == "string" and path ~= "" then
      local img, why = porchr.image.load(path)
      if img then
        porchr.image.place(img, { win = win, z = -1, fit = "cover" })
        any = true
      else
        porchr.notify(why, "warn")
      end
    end
  end
  if any and not porchr.image.support().under_text then
    porchr.notify(ko and "배경 그림: 이 터미널에서는 글 아래 그림을 그리지 않는다" or "Background image: this terminal doesn't draw images under the text")
  end
end)
