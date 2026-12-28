-- porchr-code pickers: 처음 실행 창 (새 세션의 권한 모드, 플러그인 API 3). 창 이름은 "setup".
--
-- 엔진(porchr-ui)과 나누는 것:
-- - 창은 엔진이 연다 (켤 때 코어가 "창이 필요하다"고 하면 저절로, 동작 setup.permission으로 다시). porchr.setup.get()으로 읽고(셋의 설명·
--   Claude Code 경고 원문은 코어가 준 글 그대로) porchr.setup.claim으로 맡는다. 이 창이 지금 창을 맡아 글이 다 보이지 않으면(이 플러그인이
--   없다·고장 났다) 엔진이 최소판(같은 글·키, 색 없이)을 띄운다
-- - 답은 porchr.setup.answer로: 엔진은 지난 그림에 다 보인 이 창에만, 사용자가 누른 키로만, 치던 글 뒤의 첫 답은 받지 않는다 (받지 않으면 그 까닭을
--   알린다). 답은 코어가 state 폴더에 둔다. Esc는 porchr.setup.close: 아무것도 기억하지 않는다. 그 뒤가 어떻게 되는지는 엔진이 s.esc로
--   알린다 (later 답도 설정 파일 값도 없어 다음에 켤 때 다시 · skip 켤 때의 조작 쪽, 이번에는 건너뛰고 권한 모드로 · keep 바꾸지 않고 닫기): 바닥 안내 글이 그대로 따른다
-- - 창이 떠 있는 동안 키는 모두 이 창으로 온다 (포커스와 상관없이, 묶지 않은 키는 엔진이 삼킨다)
-- 셋은 manual → auto → bypass (더 묻는 쪽부터), 처음에는 고른 줄이 없다 (추천 표시 없음). ↑↓·Ctrl+N/P나 1~3으로 고른 뒤 Enter.
-- 낮은 화면이면 덜 중요한 줄(안내 글·빈 줄·나중에 바꾸기)부터 빼고, 셋과 경고가 다 들어가지 않으면 까닭만 보이고 Esc만 받는다.
-- 그리는 모양은 옮기기 전 엔진 창 그대로다 (화면 가운데, 폭 화면-4를 24~88, 테두리 AskBorder 굵게)
-- 조작 고르기 쪽 (kind = "keymap"): 켤 때의 처음 실행이면 권한 모드 앞에 깔린 조작 플러그인을 묻는다 (이름 차례, 처음엔 고른 줄 없음, 설명은 그
-- 플러그인 매니페스트의 글). 고르면 엔진이 답을 코어에 남기고 플러그인을 다시 읽는다 (이 Lua 상태는 버려진다). 키·가드는 권한 모드 쪽과 같다
local P = porchr
local C = require("porchr_code.pickers.common")
local L, W, sat = C.L, C.W, C.sat

local TEXT = {
  title = L(" 처음 실행 · 권한 모드 ", " First run · Permission mode "),
  question = L("%s 어떤 권한 모드로 띄울까", "Which permission mode should %s start in?"),
  intro = L("porchr가 띄우는 %s에 --permission-mode로 넘긴다. %s 설정 파일은 고치지 않는다",
    "porchr passes it to %s as --permission-mode. %s's settings files are not changed"),
  -- 그 인자가 없는 CLI (Antigravity: 띄운 뒤 ACP로 걸고, bypass는 다른 인자다. Codex: 턴마다 싣는 설정이다)
  intro_other = L("porchr가 %s의 세션을 열 때마다 이 모드로 건다. %s 설정 파일은 고치지 않는다",
    "porchr sets it on each %s session it opens. %s's settings files are not changed"),
  config_wins = L("설정 파일 값(%s)이 이긴다: [%s] default_permission_mode. 여기서 고른 답은 그 값을 지운 뒤에 쓰인다",
    "The config file value (%s) wins: [%s] default_permission_mode. The answer chosen here is used once that value is removed"),
  current_tag = L(" (지금)", " (current)"),
  copied_from = L("(%s에서 그대로 옮겼다)", "(copied as is from the %s)"),
  later = L("나중에 바꾸기: %sporchr setup. 고른 답은 새 세션부터 쓴다 (이미 띄운 세션은 그대로)",
    "To change later: %sporchr setup. The answer applies to new sessions (sessions already started stay as they are)"),
  hint = L("↑↓·1~3 고르기 · Enter 정하기 · %s", "↑↓·1~3 choose · Enter set · %s"),
  too_small = L("창이 작아서 다 보이지 않는다 (%d줄 넘게 필요). 터미널을 키우면 고를 수 있다",
    "The window is too small to show everything (needs more than %d lines). Make the terminal bigger to choose"),
  -- Esc가 하는 일 (엔진의 s.esc, 엔진 최소판과 같은 글): 조작은 처음 실행에만 물으니 조작 쪽 Esc 뒤 권한 모드에 답하면 다시 묻지 않는다
  esc_later = L("Esc 다음에 다시", "Esc ask again later"),
  esc_skip = L("Esc 이번에는 건너뛰기", "Esc skip for now"),
  esc_skip_keeps = L("Esc 이번에는 건너뛰기 (%s 그대로)", "Esc skip for now (keeps %s)"),
  esc_keep = L("Esc 바꾸지 않고 닫기", "Esc close without changing"),
  -- 조작 고르기 쪽 (엔진 최소판과 같은 글)
  keymap_title = L(" 처음 실행 · 조작 ", " First run · Controls "),
  keymap_question = L("porchr-ui를 어떤 조작으로 쓸까", "How do you want to control porchr-ui?"),
  keymap_intro = L("고른 조작 플러그인이 키(모드와 키 묶음)를 정한다. porchr 설정 파일은 고치지 않는다: 답은 state 폴더에 둔다",
    "The control plugin you pick sets the keys (modes and key bindings). porchr's config file is not changed: the answer is kept in the state folder"),
  keymap_forced_cli = L("지금은 --plugin이 이긴다: 여기서 고른 답은 --plugin 없이(설정 파일 [ui] plugins도 없이) 띄울 때 쓰인다",
    "--plugin wins now: the answer chosen here is used when porchr-ui starts without --plugin (and without [ui] plugins)"),
  keymap_forced_config = L("설정 파일 [ui] plugins가 이긴다: 여기서 고른 답은 [ui] plugins를 지운 뒤에 쓰인다",
    "The config file's [ui] plugins wins now: the answer chosen here is used once [ui] plugins is removed"),
  keymap_later = L("나중에 바꾸기: %sporchr setup --keymap <이름> · 설정 파일 [ui] plugins (적으면 그것이 이긴다)",
    "To change later: %sporchr setup --keymap <name> · [ui] plugins in the config file (when it is there, it wins)"),
  keymap_hint = L("↑↓·1~%d 고르기 · Enter 정하기 · %s", "↑↓·1~%d choose · Enter set · %s"),
}

-- `--permission-mode`를 받는 CLI
local TAKES_FLAG = { claude = true, grok = true }

local M = { text = TEXT }

local WIN = "setup"
local buf = P.buf.create()
-- 지금 창 번호·고른 줄(1부터, 처음엔 없다)·창이 작아 다 보이지 않나
local st = { id = nil, cursor = nil, too_small = false }

-- 이름표: 경고 제목은 주의 색 굵게 (테마가 정하지 않으면)
P.hl.set("SetupWarnTitle", { link = "Warn", bold = true, default = true })
P.hl.set("SetupBorder", { link = "AskBorder", bold = true, default = true })

P.win.open(buf, {
  name = WIN,
  float = { relative = "screen", row = 0, col = 0, width = 24, height = 3, zindex = 250 },
  border = "single",
  padding = { 0, 1 },
  winhl = { FloatBorder = "SetupBorder" },
  focusable = false,
})
P.win.hide(WIN, true)

local function wrap(text, width) return P.str.wrap(text or "", math.max(width, 1)) end

local function styled(text, width, hl)
  local out = {}
  for _, l in ipairs(wrap(text, width)) do out[#out + 1] = { hl and { l, hl } or { l } } end
  return out
end

-- 첫 줄에 머리표를 붙이고 다음 줄은 같은 폭만큼 들여 쓴다
local function prefixed(head, text, width, head_hl, hl)
  local pw = W(head)
  local out = {}
  for k, l in ipairs(wrap(text, width - pw)) do
    local first = k == 1 and head or string.rep(" ", pw)
    local h = k == 1 and head_hl or nil
    out[#out + 1] = { h and { first, h } or { first }, hl and { l, hl } or { l } }
  end
  return out
end

local function extend(t, more)
  for _, l in ipairs(more) do t[#t + 1] = l end
end

-- Esc 안내: 엔진이 알린 일 그대로 (esc가 없는 엔진이면 옛 글 "다음에 다시")
local function esc_text(s)
  if s.esc == "skip" then
    return s.loaded and string.format(TEXT.esc_skip_keeps, s.loaded) or TEXT.esc_skip
  elseif s.esc == "keep" then
    return TEXT.esc_keep
  end
  return TEXT.esc_later
end

local function render()
  local s = P.setup.get()
  if not s then
    if st.id then
      P.win.hide(WIN, true)
      st.id, st.cursor = nil, nil
    end
    return
  end
  -- 새 창이면 고른 줄을 비운다 (다시 열어도 지금 답을 미리 고르지 않는다)
  if st.id ~= s.id then st.id, st.cursor = s.id, nil end
  local sw, sh = C.screen()
  local w = math.min(math.min(math.max(sat(sw - 4), 24), 88), sw)
  local inner = math.max(w - 4, 1)
  local agent = s.agent or ""
  local keymap = s.kind == "keymap"
  -- 늘 보일 것: 제목, 읽지 못한 것·설정 파일이 이긴다는 것, 셋과 경고, 키 안내
  local title, intro
  local notes = {}
  if keymap then
    title = styled(TEXT.keymap_question, inner, { bold = true })
    intro = styled(TEXT.keymap_intro, inner, "Dim")
    if s.forced == "cli" then extend(notes, styled(TEXT.keymap_forced_cli, inner, "Warn")) end
    if s.forced == "config" then extend(notes, styled(TEXT.keymap_forced_config, inner, "Warn")) end
  else
    title = styled(string.format(TEXT.question, C.as_object(agent)), inner, { bold = true })
    intro = styled(string.format(TAKES_FLAG[agent] and TEXT.intro or TEXT.intro_other, agent, agent), inner, "Dim")
    for _, e in ipairs(s.errors or {}) do extend(notes, styled(e, inner, "Warn")) end
    if s.config_value then extend(notes, styled(string.format(TEXT.config_wins, s.config_value, agent), inner, "Warn")) end
  end
  local rows = {}
  for i, c in ipairs(s.choices or {}) do
    local selected = st.cursor == i
    local mark = selected and "❯ " or "  "
    local now = c.current and TEXT.current_tag or ""
    local head = mark .. i .. ". "
    local sel = selected and "AskSelected" or nil
    local desc = c.description or ""
    -- 설명이 없는 조작 플러그인은 조작 모양 이름을 (엔진 최소판과 같다)
    if keymap and desc == "" then desc = "(" .. (c.style or "") .. ")" end
    extend(rows, prefixed(head, c.choice .. now .. "  " .. desc, inner, sel, sel))
    local wn = c.warning
    if wn then
      local pad = string.rep(" ", W(head))
      extend(rows, prefixed(pad, wn.title or "", inner, nil, "SetupWarnTitle"))
      for _, l in ipairs(wn.lines or {}) do extend(rows, prefixed(pad, l, inner, nil, "Warn")) end
      if wn.url then extend(rows, prefixed(pad, wn.url, inner, nil, "Dim")) end
      extend(rows, prefixed(pad, string.format(TEXT.copied_from, wn.source or ""), inner, nil, "Dim"))
    end
  end
  local k = P.keymap.lookup(keymap and "setup.keymap" or "setup.permission")
  local later = styled(string.format(keymap and TEXT.keymap_later or TEXT.later, k and (k .. " · ") or ""), inner, "Dim")
  local esc = esc_text(s)
  local hint = styled(keymap and string.format(TEXT.keymap_hint, #(s.choices or {}), esc) or string.format(TEXT.hint, esc), inner, "AskHint")
  local avail = sat(sh - 2)
  local full, compact = {}, {}
  for _, part in ipairs({ title, intro, notes, { { { "" } } }, rows, { { { "" } } }, later, hint }) do extend(full, part) end
  for _, part in ipairs({ title, notes, rows, hint }) do extend(compact, part) end
  local body
  if #full <= avail then
    body, st.too_small = full, false
  elseif #compact <= avail then
    body, st.too_small = compact, false
  else
    st.too_small = true
    body = styled(string.format(TEXT.too_small, #compact + 2), inner, "Warn")
    extend(body, styled(esc, inner, "AskHint"))
    while #body > math.max(avail, 1) do body[#body] = nil end
  end
  local h = math.min(#body + 2, sh)
  P.buf.set_lines(buf, body)
  P.win.set_config(WIN, {
    title = { { keymap and TEXT.keymap_title or TEXT.title } },
    float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - w) / 2), width = w, height = h, zindex = 250 },
  })
  P.win.hide(WIN, false)
  -- 맡기는 다 그린 뒤에 (그리다 오류가 나면 맡지 않아 엔진 최소판이 뜬다)
  P.setup.claim(s.id)
end
M.render = render

-- 고른 줄 (1부터). 고른 줄이 없으면 ↓는 첫 줄, ↑는 마지막 줄부터. 끝에서는 멈춘다
local function step(d)
  local s = P.setup.get()
  if not s or st.too_small then return false end
  local n = #(s.choices or {})
  if n == 0 then return false end
  if not st.cursor then
    st.cursor = d > 0 and 1 or n
  else
    st.cursor = math.max(1, math.min(n, st.cursor + d))
  end
  render()
end

local function key(lhs, f)
  P.keymap.set("normal", lhs, f, { win = WIN, hidden = true })
end

key("<Esc>", function()
  local s = P.setup.get()
  if s then P.setup.close(s.id) end
end)
key("<Up>", function() return step(-1) end)
key("<Down>", function() return step(1) end)
key("<C-p>", function() return step(-1) end)
key("<C-n>", function() return step(1) end)
for i = 1, 9 do
  key(tostring(i), function()
    local s = P.setup.get()
    -- 없는 번호·다 보이지 않을 때는 받지 않는 키 (치던 글자처럼 다음 답을 막는다)
    if not s or st.too_small or i > #(s.choices or {}) then return false end
    st.cursor = i
    render()
  end)
end
key("<CR>", function()
  local s = P.setup.get()
  -- 고르지 않은 Enter는 아무것도 하지 않는다. 다 보이지 않으면 정하지 못한다
  if not s or st.too_small or not st.cursor then return end
  local c = s.choices[st.cursor]
  if not c then return end
  -- 엔진이 받지 않으면(다 보이지 않는다, 치던 글 뒤) 그 까닭을 알린다 (말없이 버리지 않게)
  local ok, why = P.setup.answer(s.id, c.choice)
  if not ok and why then P.notify(why, "warn") end
end)

P.on_ui("setup", render)
P.on_ui("resize", render)

return M
