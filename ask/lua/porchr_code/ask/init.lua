-- porchr-code ask: 답 고르기 창 (플러그인 API 3). 권한 요청·질문(AskUserQuestion)·계획 승인·흐름 넘기기의 사용자의 문·잡아 둔 우편함 글에
-- 답한다. 창 이름은 "permission" (porchr-nvim·안내서·사용자 init.lua가 기대는 이름), 자리는 layout 플러그인이 정한다 (대화 창과 입력창
-- 사이, 내용만큼 화면의 60%까지).
--
-- 엔진(porchr-ui)과 나누는 것:
-- - 요청은 porchr.asks()로 읽고 맨 앞 요청을 porchr.ask.claim으로 맡는다. 이 창이 맨 앞 요청을 맡아 보이지 않으면(이 플러그인이 없다·
--   고장 났다·창이 숨었다) 엔진이 최소판 답 고르기를 띄운다
-- - 답은 porchr.ask.respond·edit_report로 코어에 간다. 엔진은 보이기 시작한 뒤 잠깐과 이 창이 받지 않은 글자 키 바로 뒤의 Enter로 부른
--   답을 받지 않는다 (한글 상태 ㅛ+Enter): 그 까닭을 창에 보인다 (porchr.ask.ready)
-- - 새 요청이 오면 포커스를 이 창으로 옮기는 것(입력창이 비어 있을 때)은 엔진이 한다
-- 키: ↑↓·Ctrl+P/N 고르기(nvim 조작이면 j k도), 숫자 바로 답, Enter 확정, Esc 나가기(요청은 기다린다), ←→ 질문 사이, Space 여러 개 고르기에서
-- 체크, PgUp/PgDn 본문(계획·보고·글) 넘기기, Home·End. **글자 키는 답이 아니다.** 이 창이 받지 않는 키(Tab, Space(leader), Ctrl+h/j/k/l …)는
-- 조작 플러그인·내장 키맵으로 간다. 답 줄 규칙은 model.lua
local P = porchr
local model = require("porchr_code.ask.model")

local M = { model = model }

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  permission_title = L(" 권한 요청%s ", " Permission request%s "),
  plan_title = L(" 계획 승인%s ", " Plan approval%s "),
  flow_gate_title = L(" 흐름 넘기기%s ", " Flow handoff%s "),
  held_title = L(" 잡아 둔 글%s ", " Held message%s "),
  question_title = L(" %s의 질문%s ", " %s's question%s "),
  more = L(" (+%d개 더)", " (+%d more)"),
  plan_wants_approval = L("Claude가 계획을 승인받으려 한다", "Claude wants approval for a plan"),
  flow_gate_changed = L("요청 뒤에 보고 파일을 고쳤다: 승인하면 이 글이 넘어간다", "The report file was edited after the request: approving hands off this text"),
  flow_gate_file = L("보고 파일: %s", "Report file: %s"),
  flow_gate_edit_desc = L("$EDITOR로 보고 파일을 열고, 닫으면 승인 (:cq는 그만두기)", "opens the report file in $EDITOR, approves when it closes (:cq cancels)"),
  permission_deletes = L("지우는 파일: %s", "Deletes: %s"),
  permission_more_lines = L("… (%d줄 더, 대화 창의 도구 블록에서 펼친다)", "… (%d more lines, expand the tool block in the conversation)"),
  question_n_title = L("질문 %d/%d · %s", "Question %d/%d · %s"),
  question_n = L("질문 %d/%d", "Question %d/%d"),
  question = L("질문", "Question"),
  question_multi = L("여러 개 고를 수 있다", "You can choose several"),
  reject_with_message = L("거절하고 할 말 쓰기…", "Reject and write a message…"),
  other = L("직접 쓰기…", "Write your own…"),
  write_number = L("수 쓰기…", "Write a number…"),
  write = L("답 쓰기…", "Write an answer…"),
  skip = L("건너뛰기", "Skip"),
  decline = L("답하지 않기", "Don't answer"),
  decline_desc = L("질문을 닫는다", "Closes the question"),
  range_min_label = L("%s 이상", "%s or more"),
  range_max_label = L("%s 이하", "%s or less"),
  text_reject_reason = L("거절 이유 (에이전트에게 보여 준다)", "Reason for rejecting (shown to the agent)"),
  text_other = L("직접 쓴 답", "Your own answer"),
  text_answer = L("답", "Answer"),
  text_hint = L("%s · Enter 보내기 · Esc 그만두기", "%s · Enter send · Esc cancel"),
  waits = L("요청은 기다린다%s", "The request waits%s"),
  key_answer_pane = L("답 창으로", "to answer pane"),
  text_mode_hint = L("글을 쓰고 Enter · Esc 줄 고르기로", "Write, then Enter · Esc back to choosing"),
  hint_choose = L("↑↓ 고르기 · 1~%d 바로 답", "↑↓ choose · 1~%d answer now"),
  hint_check = L("Space 체크 · Enter 다음", "Space check · Enter next"),
  hint_confirm = L("Enter 확정", "Enter confirm"),
  hint_questions = L("←→ 질문", "←→ questions"),
  hint_plan = L("PgUp/PgDn 계획", "PgUp/PgDn plan"),
  hint_held = L("PgUp/PgDn 글", "PgUp/PgDn message"),
  hint_flow = L("PgUp/PgDn 보고", "PgUp/PgDn report"),
  hint_leave = L("Esc 나가기 (요청은 기다린다)", "Esc leave (the request waits)"),
  body_more = L("… %d/%d줄 (PgDn 더 보기)", "… %d/%d lines (PgDn for more)"),
  -- model.lua가 쓰는 주의 글
  no_such_answer = L("%d번 답은 없다", "No answer %d"),
  empty_answer = L("비어 있다. 쓰거나 Esc (건너뛰기는 Esc 뒤 줄에서)", "It's empty. Write something or Esc (Skip is among the rows after Esc)"),
  need_number = L("수를 쓴다", "Write a number"),
  range_between = L("%s~%s 사이의 수다", "Must be a number from %s to %s"),
  range_min = L("%s 이상이다", "Must be %s or more"),
  range_max = L("%s 이하다", "Must be %s or less"),
  out_of_range = L("범위 밖이다", "Out of range"),
}
M.text = TEXT

-- 묻는 에이전트의 이름 (Claude Code는 짧게 Claude)
local function asker()
  local agent = (P.status() or {}).agent or "claude"
  if agent == "claude" then return "Claude" end
  local a = (P.agents and P.agents() or {})[agent]
  return a and a.display_name or (agent:gsub("^%l", string.upper))
end

-- 이름표: 엔진 이름표 AskBorder·AskSelected·AskHint·Asking·Warn·Dim을 쓴다. 포커스가 있을 때의 테두리만 이 플러그인 것 (테마가 정하지 않으면 AskBorder + 굵게)
P.hl.set("AskBorderFocused", { link = "AskBorder", bold = true }, { default = true })

local WIN = "permission"
local buf = P.buf.create()
P.win.open(buf, {
  name = WIN,
  border = "single",
  padding = { 0, 1 },
  winhl = { WinBorder = "AskBorderFocused", WinBorderNC = "AskBorder" },
  -- 숫자 접두·연산자보다 이 창의 키가 먼저 (숫자는 바로 답), 받지 않는 키는 조작 플러그인으로
  keys_first = true,
  -- 창 커서 = 고른 답 줄 (엔진은 그 줄이 보일 때만 이 창이 요청을 보인다고 친다: 낮은 창에서 보이지 않는 줄을 확정하지 않게). 칠하지는 않는다
  cursor = "plugin",
})
P.win.hide(WIN, true)

-- 지금 맨 앞 요청과 그 상태
local ask, st = nil, nil
-- 마지막으로 정한 창 설정 (바뀔 때만 다시 정한다: 정할 때마다 배치를 다시 푼다)
local shown = { title = nil, content = nil, prompt = nil, hidden = true }

local function focused() return (P.state() or {}).focus == WIN end

local function wrap(text, width)
  return P.str.wrap(text or "", math.max(width, 1))
end

-- 첫 줄에 머리표를 붙이고 다음 줄은 같은 폭만큼 들여 쓴다
local function prefixed(head, text, width, head_style, style)
  local pw = P.str.width(head)
  local out = {}
  for k, l in ipairs(wrap(text, width - pw)) do
    -- 다음 줄의 들여쓰기는 꾸밈 없이 (머리표만 머리 꾸밈)
    if k == 1 then
      out[#out + 1] = { { head, head_style }, { l, style } }
    else
      out[#out + 1] = { { string.rep(" ", pw) }, { l, style } }
    end
  end
  return out
end

local function styled(text, width, style)
  local out = {}
  for _, l in ipairs(wrap(text, width)) do out[#out + 1] = { { l, style } } end
  return out
end

local function extend(t, more)
  for _, l in ipairs(more) do t[#t + 1] = l end
end

local BOLD = { bold = true }

-- 답 줄 하나의 이름과 설명
local function row_text(row)
  local f = model.field(st, ask)
  if row.kind == "option" then
    local o = ask.options[row.i]
    if ask.kind == "flow_gate" and o.option_id == ask.edit_option_id then return o.name, TEXT.flow_gate_edit_desc end
    return o.name, nil
  elseif row.kind == "reject_msg" then
    return TEXT.reject_with_message, nil
  elseif row.kind == "choice" then
    local o = f and f.options[row.i]
    return o and o.title or "", o and o.description
  elseif row.kind == "other" then
    return TEXT.other, nil
  elseif row.kind == "write" then
    if f and f.kind == "number" then
      local lo, hi = f.minimum, f.maximum
      local range = nil
      if lo ~= nil and hi ~= nil then
        range = model.display(lo) .. "~" .. model.display(hi)
      elseif lo ~= nil then
        range = string.format(TEXT.range_min_label, model.display(lo))
      elseif hi ~= nil then
        range = string.format(TEXT.range_max_label, model.display(hi))
      end
      return TEXT.write_number, range
    end
    return TEXT.write, nil
  elseif row.kind == "skip" then
    return TEXT.skip, nil
  end
  return TEXT.decline, TEXT.decline_desc
end

-- 창의 본문(제목 아래, 넘기며 보는 것)과 제목
local function body_and_title(width, count)
  local more = count > 1 and string.format(TEXT.more, count - 1) or ""
  local body = {}
  if ask.kind == "plan" then
    body[1] = { { TEXT.plan_wants_approval, BOLD } }
    extend(body, P.markdown.lines(ask.text or "", width))
    return body, string.format(TEXT.plan_title, more)
  elseif ask.kind == "flow_gate" then
    -- 코어가 붙인 제목(앞뒤 단계)과 보고 전부. 승인하면 넘어가는 것은 그때의 보고 파일 글이다 (요청 뒤에 고쳤으면 그 글)
    extend(body, prefixed("", ask.title, width, nil, BOLD))
    if ask.report_changed then extend(body, styled(TEXT.flow_gate_changed, width, "Warn")) end
    extend(body, P.markdown.lines(ask.report or "", width))
    extend(body, styled(string.format(TEXT.flow_gate_file, ask.report_path_short or ask.report_path or ""), width, "Dim"))
    return body, string.format(TEXT.flow_gate_title, more)
  elseif ask.kind == "held" then
    extend(body, prefixed("", ask.title, width, nil, BOLD))
    extend(body, styled(ask.text or "", width, nil))
    return body, string.format(TEXT.held_title, more)
  elseif ask.kind == "question" then
    local n = model.question_count(ask)
    local f = model.field(st, ask)
    if f then
      local head
      if f.title and n > 1 then
        head = string.format(TEXT.question_n_title, st.question, n, f.title)
      elseif f.title then
        head = f.title
      elseif n > 1 then
        head = string.format(TEXT.question_n, st.question, n)
      else
        head = TEXT.question
      end
      body[#body + 1] = { { head, "Asking" } }
      extend(body, prefixed("", f.description or "", width, nil, BOLD))
      if f.hint then extend(body, styled(f.hint, width, "Dim")) end
      if f.kind == "multi" then body[#body + 1] = { { TEXT.question_multi, "Dim" } } end
    end
    return body, string.format(TEXT.question_title, asker(), more)
  end
  -- 권한 요청: 지우는 파일 (제목보다 먼저: 파일이 많으면 제목만으로 화면이 찬다), 도구 제목(엔진 글: 대화 창 블록 제목과 같다)과 무엇을
  -- 하려는가 (네 줄이 넘으면 세 줄과 안내)
  if ask.deletes and #ask.deletes > 0 then
    extend(body, styled(string.format(TEXT.permission_deletes, table.concat(ask.deletes, ", ")), width, "Warn"))
  end
  extend(body, prefixed("", ask.title, width, nil, BOLD))
  local d = styled(ask.detail or "", width, "Dim")
  if #d > 4 then
    local extra = #d - 3
    d = { d[1], d[2], d[3], { { string.format(TEXT.permission_more_lines, extra), "Dim" } } }
  end
  if (ask.detail or "") ~= "" then extend(body, d) end
  return body, string.format(TEXT.permission_title, more)
end

-- 답 줄 위(before)·글 받는 칸 아래(after)의 줄들
local function rest_lines(width)
  local before_prompt = { { { "" } } }
  local selected_at = nil
  local is_focused = focused()
  local multi = model.multi(st, ask)
  local rows = model.rows(st, ask)
  for i, row in ipairs(rows) do
    local selected = i == st.cursor and st.text == nil
    local mark = (selected and is_focused) and "❯ " or "  "
    local check = ""
    if row.kind == "choice" and multi then check = st.checked[row.i] and "[x] " or "[ ] " end
    local label, desc = row_text(row)
    local head = mark .. i .. ". " .. check
    local text = desc and (label .. "  " .. desc) or label
    local style = selected and "AskSelected" or nil
    if selected then selected_at = #before_prompt + 1 end
    for k, l in ipairs(prefixed(head, text, width, style, style)) do
      -- 설명은 흐리게: 설명만 있는 줄은 통째로
      if k > 1 and desc and not selected then l = { { l[1][1] .. l[2][1], "Dim" } } end
      before_prompt[#before_prompt + 1] = l
    end
  end
  local after = {}
  if st.text then
    local label = ({ reject = TEXT.text_reject_reason, other = TEXT.text_other, answer = TEXT.text_answer })[st.text.purpose]
    before_prompt[#before_prompt + 1] = { { string.format(TEXT.text_hint, label), "Dim" } }
  end
  if st.warning then extend(after, styled(st.warning, width, "Warn")) end
  local hint
  if not is_focused then
    local k = P.keymap.lookup("ask.focus")
    hint = string.format(TEXT.waits, k and (" (" .. k .. " " .. TEXT.key_answer_pane .. ")") or "")
  elseif st.text then
    hint = TEXT.text_mode_hint
  else
    local h = { string.format(TEXT.hint_choose, math.min(#rows, 9)) }
    h[#h + 1] = multi and TEXT.hint_check or TEXT.hint_confirm
    if model.question_count(ask) > 1 then h[#h + 1] = TEXT.hint_questions end
    if ask.kind == "plan" then
      h[#h + 1] = TEXT.hint_plan
    elseif ask.kind == "held" then
      h[#h + 1] = TEXT.hint_held
    elseif ask.kind == "flow_gate" then
      h[#h + 1] = TEXT.hint_flow
    end
    h[#h + 1] = TEXT.hint_leave
    hint = table.concat(h, " · ")
  end
  extend(after, styled(hint, width, "AskHint"))
  return before_prompt, after, selected_at
end

local submit

-- 창을 다시 그린다: 본문은 남는 높이만큼 (넘치면 넘기며 본다), 답 줄·글 받는 칸·안내는 늘
local function render()
  local asks = P.asks() or {}
  if not ask then
    if not shown.hidden then
      P.win.hide(WIN, true)
      shown.hidden = true
    end
    return
  end
  local view = P.win.get_view(WIN)
  local width = math.max(view.width or 0, 8)
  local body, title = body_and_title(width, #asks)
  local rb, ra, selected_at = rest_lines(width)
  local inner = view.height or 0
  local body_h = math.min(math.max(inner - #rb - #ra, 0), #body)
  local max_scroll = #body - body_h
  st.body_scroll = math.min(st.body_scroll, max_scroll)
  local lines = {}
  for k = st.body_scroll + 1, st.body_scroll + body_h do lines[#lines + 1] = body[k] end
  if max_scroll > 0 and body_h > 0 then
    local shown_end = st.body_scroll + body_h
    lines[#lines] = { { string.format(TEXT.body_more, shown_end, shown_end + max_scroll - st.body_scroll), "Dim" } }
  end
  local body_rows = #lines
  extend(lines, rb)
  local prompt_row = #lines
  extend(lines, ra)
  P.buf.set_lines(buf, lines)
  -- 창 커서(0부터) = 고른 답 줄, 쓰는 중이면 맨 위 (글 받는 칸은 늘 보인다)
  P.win.set_cursor(WIN, selected_at and (body_rows + selected_at - 1) or 0)
  local cfg = {}
  if shown.title ~= title then
    cfg.title = { { title } }
    shown.title = title
  end
  -- 배치의 "content": 다 보일 때의 줄 수 (본문을 줄여 보여도)
  local content = #body + #rb + #ra
  if shown.content ~= content then
    cfg.content_height = content
    shown.content = content
  end
  local want_prompt = st.text and prompt_row or nil
  if shown.prompt ~= want_prompt or (st.text and st.text.fresh) then
    if st.text then
      local p = { prefix = { { "› ", "AskHint" } }, row = prompt_row, wrap = true, on_submit = function(t) submit(t) end }
      if st.text.fresh then
        p.text = st.text.init or ""
        st.text.fresh = false
      end
      cfg.prompt = p
    else
      cfg.prompt = false
    end
    shown.prompt = want_prompt
  end
  if next(cfg) then P.win.set_config(WIN, cfg) end
  if shown.hidden then
    P.win.hide(WIN, false)
    shown.hidden = false
  end
end
M.render = render

-- 맨 앞 요청이 바뀌었으면 새로, 맡는다
local function sync()
  local a = (P.asks() or {})[1]
  if a == nil then
    ask, st = nil, nil
  else
    if not st or st.request_id ~= a.request_id then
      st = model.new(a)
      if st.text then st.text.fresh = true end
    end
    ask = a
  end
  render()
  -- 맡기는 다 그린 뒤에 (그리다 오류가 나면 맡지 않아 엔진 최소판이 뜬다)
  if ask then P.ask.claim(ask.request_id) end
end

-- 할 일 (model.confirm·submit_text가 돌려준 것)을 엔진에
local function act(todo)
  if not todo then return end
  local ok, why
  if todo.edit_report then
    ok, why = P.ask.edit_report(st.request_id)
  else
    ok, why = P.ask.respond(st.request_id, todo.respond)
  end
  if not ok then st.warning = why end
end

local function text_started()
  if st.text and st.text.fresh == nil then st.text.fresh = true end
end

submit = function(t)
  if not (ask and st and st.text) then return end
  act(model.submit_text(st, ask, t, TEXT))
  text_started()
  render()
end

-- 확정 키를 받아도 되나 (엔진: 보인 뒤 잠깐·글자 바로 뒤 Enter). 안 되면 까닭을 창에
local function ready()
  local ok, why = P.ask.ready(st.request_id)
  if not ok then st.warning = why end
  return ok
end

-- 키 하나: f가 false를 돌려주면 이 창이 받지 않은 키 (조작 플러그인·글 받는 칸으로 간다)
local function key(lhs, f)
  P.keymap.set("normal", lhs, function()
    -- 엔진 최소판이 이 창 위에 떠 답 창 키를 받는 중이면 이 창 키는 받지 않는다 (j k는 엔진 동작으로 최소판의 답 줄을)
    if (P.state() or {}).ask_minimal then
      if lhs == "j" then P.action("block.next") return end
      if lhs == "k" then P.action("block.prev") return end
      return false
    end
    if not (ask and st) then return false end
    local r = f()
    if r == false then return false end
    text_started()
    render()
  end, { win = WIN, hidden = true })
end

local function choosing() return st.text == nil end

local function move(d)
  return function()
    if not choosing() then return false end
    model.move(st, ask, d)
  end
end
for _, k in ipairs({ "<Up>", "<C-p>" }) do key(k, move(-1)) end
for _, k in ipairs({ "<Down>", "<C-n>" }) do key(k, move(1)) end
key("<Home>", move(-100000))
key("<End>", move(100000))
if P.style() == "nvim" then
  key("k", move(-1))
  key("j", move(1))
end
key("<PageUp>", function()
  if not choosing() then return false end
  st.body_scroll = math.max(st.body_scroll - 5, 0)
end)
key("<PageDown>", function()
  if not choosing() then return false end
  st.body_scroll = st.body_scroll + 5
end)
for _, k in ipairs({ { "<Left>", -1 }, { "<Right>", 1 } }) do
  key(k[1], function()
    if not choosing() or model.question_count(ask) <= 1 then return false end
    model.go_question(st, ask, k[2])
  end)
end
key("<Esc>", function()
  if not choosing() then
    -- 글·수 질문은 쓰기가 기본이라, Esc면 줄 고르기(건너뛰기·답하지 않기)로 간다
    st.text = nil
    st.warning = nil
    return
  end
  st.warning = nil
  -- 답 창에 오기 전 창으로: 엔진 동작 ask.leave (곁 창을 지나 들어왔으면 그 앞 창, 그 창이 없으면 엔진이 고른다. 엔진 최소판의 Esc와 같다)
  P.action("ask.leave")
end)
key("<CR>", function()
  if not choosing() then
    submit(P.win.get_prompt(WIN) or "")
    return
  end
  if not ready() then return end
  local row = model.rows(st, ask)[st.cursor]
  if row then act(model.confirm(st, ask, row)) end
end)
key("<Space>", function()
  -- 여러 개 고르기에서만 체크 (그 밖의 Space는 조작 플러그인의 leader로)
  if not choosing() or not model.multi(st, ask) then return false end
  local row = model.rows(st, ask)[st.cursor]
  if row and row.kind == "choice" then model.toggle(st, row.i) end
end)
key("<C-c>", function()
  if choosing() then return false end
  P.win.set_prompt(WIN, "")
end)
for n = 1, 9 do
  key(tostring(n), function()
    if not choosing() then return false end
    local rows = model.rows(st, ask)
    local row = rows[n]
    if not row then
      st.warning = string.format(TEXT.no_such_answer, n)
      return
    end
    st.cursor = n
    if model.multi(st, ask) and row.kind == "choice" then
      model.toggle(st, row.i)
      return
    end
    if not ready() then return end
    act(model.confirm(st, ask, row))
  end)
end

P.on_ui("asks", sync)
P.on_ui("win", function(ev)
  if ev.name == WIN then render() end
end)
P.on_ui("focus", function(ev)
  if ev.to == WIN or ev.from == WIN then render() end
end)

return M
