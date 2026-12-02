-- porchr-code pickers: 세션의 모델·effort·권한 모드 창 "session_spec" (동작 session.spec, 플러그인 API 3)
--
-- porchr가 띄우는 에이전트 CLI에 넘기는 모델·effort(세션 spec)를 고른다. 엔진이 입력창 `/model [값]`·`/effort [값]`을 에이전트에 보내지 않고
-- 이 동작을 부른다 (`{ model }`·`{ effort }`: 그 값을 골라 둔 채로 연다). 키로는 조작 플러그인이 묶는다 (porchr-nvim <leader>bm).
--
-- - 목록은 에이전트 CLI가 알린 모델 그대로 (porchr.models(): 이름·설명, 모델마다 받는 effort). porchr가 모델 목록을 따로 들고 있지 않다.
--   거르는 글로 거르고, 목록에 없는 이름을 쓰면 그 글이 맨 위 줄 (입력한 값: 그대로 넘긴다)
-- - 위 두 줄: 에이전트가 알린 지금 값 (porchr.status()의 model·effort·permission_mode)과 spec (porchr.status().spec: 다르면 둘 다,
--   턴 끝에 바뀜). 받아들였지만 다른 칸은 주의 색
-- - ↑↓ 모델, ←→ 커서 모델의 effort (그 모델이 받는 것만), Tab·Shift+Tab 권한 모드, Enter 정하기 (porchr.action("session.spec.set")),
--   Esc 닫기. 바꾼 칸만 보낸다: 모델은 커서를 옮겼거나 값을 받아 연 때, effort는 ←→를 눌렀거나 값을 받아 연 때, 권한은 바꿨을 때
-- - 코어의 답: 맞으면 닫는다 (턴 중이면 코어가 턴 끝에 보낸다: 머리줄·대화 창에 "턴 끝에 바뀜"). 거절이면 엔진이 알리고 창은 남아 그 글을 보인다
local P = porchr
local C = require("porchr_code.pickers.common")
local pick_win = require("porchr_code.pickers.pick_win")
local L, W, sat, trunc = C.L, C.W, C.sat, C.trunc

local TEXT = {
  title = L(" 모델·effort ", " Model · effort "),
  filter = L("거르기 › ", "Filter › "),
  now = L("지금", "Now"),
  spec = L("spec", "spec"),
  pending = L("턴 끝에 바뀜", "changes when the turn ends"),
  differs = L("알린 값과 다름", "reported otherwise"),
  origin = { session = L("세션", "session"), config = L("설정 파일", "config file") },
  unknown = L("모름", "unknown"),
  typed = L("(입력한 값)", "(as typed)"),
  no_models = L("모델 목록이 아직 없다: 에이전트를 한 번 띄우면 온다. 이름을 쓰면 그대로 넘긴다",
    "No model list yet: it comes once the agent starts. Type a name to pass it as is"),
  none = L("맞는 모델이 없다", "No matching models"),
  effort = L("effort", "effort"),
  effort_none = L("이 모델은 effort를 받지 않는다", "This model takes no effort"),
  effort_unset = L("(고르지 않음)", "(not chosen)"),
  permission = L("권한", "Perm."),
  sending = L("보내는 중…", "Sending…"),
  hint = L("↑↓ 모델 · ←→ effort · Tab 권한 · Enter 정하기 · Esc 닫기", "↑↓ model · ←→ effort · Tab permission · Enter set · Esc close"),
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("모델 창 닫기", "Close the model window"),
  key_choose = L("모델 창: 고른 모델·effort·권한으로 정하기", "Model window: set the chosen model·effort·permission"),
  key_prev = L("모델 창: 위 모델", "Model window: model above"),
  key_next = L("모델 창: 아래 모델", "Model window: model below"),
  key_half_down = L("모델 창: 반 화면 아래", "Model window: half a page down"),
  key_half_up = L("모델 창: 반 화면 위", "Model window: half a page up"),
  key_first = L("모델 창: 맨 위", "Model window: first model"),
  key_last = L("모델 창: 맨 아래", "Model window: last model"),
  key_none = L("모델 창: 거르는 글은 끝에만 쓴다", "Model window: the filter is typed at its end only"),
  key_erase = L("모델 창: 거르는 글 한 글자 지우기", "Model window: erase a filter character"),
  key_erase_word = L("모델 창: 거르는 글 낱말 지우기", "Model window: erase a filter word"),
  key_erase_all = L("모델 창: 거르는 글 모두 지우기", "Model window: clear the filter"),
  key_extra = L("모델 창: effort·권한 고르기", "Model window: choose effort·permission"),
}

-- 권한 모드: Claude Code 터미널의 Shift+Tab 차례 (그 CLI가 받지 않는 모드면 코어가 거절 글을 돌려준다)
local PERMISSION_MODES = { "default", "acceptEdits", "plan", "bypassPermissions", "auto" }

local M = { text = TEXT, permission_modes = PERMISSION_MODES }

P.hl.set("SpecDiffers", { link = "Warn", default = true })
P.hl.set("SpecLabel", { link = "Dim", default = true })

-- 창이 열린 동안의 고른 것: 받은 인자, 처음 커서 모델, 커서를 옮겼나, effort(고른 값·눌렀나), 권한(처음·지금), 보내는 중, 거절 글
local st = {}

local function models() return P.models() or {} end
local function status() return P.status() or {} end

local function model_name(m) return m.display_name or m.value end

-- 거르는 글로 거른 목록. 글이 목록의 어느 값과도 같지 않으면 맨 아래에 입력한 값 줄 ({ value = 글, typed = true }): 거르다 Enter를 누르면
-- 맞은 첫 모델로 간다 (친 글 조각이 모델 이름으로 가지 않게). 맞는 모델이 없으면 그 줄 하나
local function rows_of(w)
  local f = C.trim(w:text())
  local lf = C.lower(f)
  local out, exact = {}, false
  for _, m in ipairs(models()) do
    if m.value == f then exact = true end
    local hay = C.lower(m.value .. " " .. (m.display_name or "") .. " " .. (m.description or ""))
    if lf == "" or hay:find(lf, 1, true) then out[#out + 1] = m end
  end
  if f ~= "" and not exact then out[#out + 1] = { value = f, typed = true } end
  return out
end

-- 모델 m이 받는 effort (모르거나 받지 않으면 빈 목록)
local function levels(m)
  if not m or m.supports_effort == false then return {} end
  return m.effort_levels or {}
end
local function has(list, v)
  for i, x in ipairs(list) do if x == v then return i end end
  return nil
end

local function cursor_model(w)
  local rows = rows_of(w)
  return rows[math.min(w.cursor, math.max(#rows - 1, 0)) + 1], rows
end

-- 조각 한 줄이 폭을 넘으면 글만 남겨 자른다
local function fit(parts, width)
  local t = {}
  for _, p in ipairs(parts) do t[#t + 1] = p[1] end
  local text = table.concat(t, "")
  if W(text) <= width then return parts end
  return { { trunc(text, width) } }
end

-- 지금 값 줄과 spec 줄의 조각
local function now_line(s, width)
  local parts = { { TEXT.now .. "  ", "SpecLabel" } }
  local sp = s.spec or {}
  local model = s.model_name or s.model or TEXT.unknown
  parts[#parts + 1] = { model, sp.model_differs and "SpecDiffers" or nil }
  parts[#parts + 1] = { " · " .. TEXT.effort .. " ", "SpecLabel" }
  parts[#parts + 1] = { s.effort or "-", sp.effort_differs and "SpecDiffers" or nil }
  local mode = s.permission_mode or s.requested_mode
  if mode then
    parts[#parts + 1] = { " · " .. TEXT.permission .. " ", "SpecLabel" }
    parts[#parts + 1] = { mode }
  end
  return fit(parts, width)
end

local function spec_line(s, width)
  local sp = s.spec
  if not sp then return nil end
  local function origin(o) return o and TEXT.origin[o] or o end
  local bits = {}
  if sp.model then bits[#bits + 1] = (sp.model_name or sp.model) .. " (" .. (origin(sp.model_origin) or "-") .. ")" end
  if sp.effort then bits[#bits + 1] = TEXT.effort .. " " .. sp.effort .. " (" .. (origin(sp.effort_origin) or "-") .. ")" end
  if #bits == 0 then return nil end
  local parts = { { TEXT.spec .. "  ", "SpecLabel" }, { table.concat(bits, " · ") } }
  if sp.pending then parts[#parts + 1] = { " · " .. TEXT.pending, "Info" } end
  if sp.model_differs or sp.effort_differs then parts[#parts + 1] = { " · " .. TEXT.differs, "SpecDiffers" } end
  return fit(parts, width)
end

-- effort 줄: 커서 모델이 받는 것을 차례로, 고른 것은 [ ]
local function effort_line(m, width)
  local lv = levels(m)
  local head = { TEXT.effort .. "  ", "SpecLabel" }
  if m and not m.typed and #lv == 0 then return { head, { TEXT.effort_none, "Dim" } } end
  if #lv == 0 then
    -- 입력한 값 줄: 받는 effort를 모른다 (고른 값이 있으면 그대로 보인다)
    return { head, { st.effort or TEXT.effort_unset, st.effort and nil or "Dim" } }
  end
  local parts = { head }
  for i, l in ipairs(lv) do
    if i > 1 then parts[#parts + 1] = { " · ", "Dim" } end
    if l == st.effort then parts[#parts + 1] = { "[" .. l .. "]", "PickerCurrent" } else parts[#parts + 1] = { l, "Dim" } end
  end
  if not has(lv, st.effort) then parts[#parts + 1] = { "  " .. TEXT.effort_unset, "Dim" } end
  return fit(parts, width)
end

local function permission_line()
  return { { TEXT.permission .. "  ", "SpecLabel" }, { st.perm or "-", st.perm ~= st.perm0 and "PickerCurrent" or nil } }
end

local function row_name(m) return m.typed and (m.value .. " " .. TEXT.typed) or model_name(m) end

-- 모델 줄: 이름 칸(name_w, 줄마다 같게)과 설명 (없으면 표시 이름과 다른 값)
local function model_line(m, selected, current, width, name_w)
  local c = { { selected and "❯ " or "  ", "PickerCursor" } }
  local name = trunc(row_name(m), name_w)
  c[#c + 1] = { name, current and "PickerCurrent" or (selected and { bold = true } or nil) }
  local desc = m.description or (m.display_name and m.display_name ~= m.value and m.value) or ""
  if desc ~= "" then
    local pad = string.rep(" ", sat(name_w - W(name)) + 2)
    c[#c + 1] = { trunc(pad .. desc, sat(width - 2 - W(name))), "Dim" }
  end
  return c
end

local picker
picker = pick_win.new({
  name = "session_spec",
  prefix = TEXT.filter,
  text = TEXT,
  count = function(w) return #rows_of(w) end,
  render = function(w)
    local sw, sh = C.screen()
    local width = math.min(math.max(sat(sw - 4), 24), 100)
    local inner = sat(width - 4)
    local s = status()
    local m, rows = cursor_model(w)
    w.cursor = math.min(w.cursor, math.max(#rows - 1, 0))
    -- 모델 줄이 지금 spec(없으면 에이전트가 알린 모델)이면 표시
    local cur_value = (s.spec and s.spec.model) or nil
    local head = { now_line(s, inner) }
    local sl = spec_line(s, inner)
    if sl then head[#head + 1] = sl end
    head[#head + 1] = { { "" } }
    local tail = { { { "" } }, effort_line(m, inner), permission_line(), { { "" } } }
    if st.error then tail[#tail + 1] = { { trunc(st.error, inner), "SpecDiffers" } } end
    tail[#tail + 1] = { { trunc(st.sending and TEXT.sending or TEXT.hint, inner), "FloatHint" } }
    -- 목록 높이: 화면에 들어가는 만큼 (머리·꼬리·테두리·거르는 줄)
    local room = sat(sh - 2 - 1 - #head - #tail)
    local list_h = math.max(math.min(math.max(#rows, 1), room), 1)
    -- 커서 줄이 보이게 (맨 위 줄은 되도록 그대로)
    local top = w.top or 0
    if w.cursor < top then top = w.cursor end
    if w.cursor >= top + list_h then top = w.cursor - list_h + 1 end
    w.top = math.min(top, sat(#rows - list_h))
    local out = {}
    for _, l in ipairs(head) do out[#out + 1] = l end
    if #rows == 0 then
      out[#out + 1] = { { "  " .. (#models() == 0 and TEXT.no_models or TEXT.none), "Dim" } }
    end
    -- 이름 칸: 가장 긴 이름, 폭의 절반까지
    local name_w = 1
    for _, r in ipairs(rows) do name_w = math.max(name_w, W(row_name(r))) end
    name_w = math.min(name_w, math.max(math.floor(sat(inner - 2) / 2), 12))
    local shown = 0
    for k = w.top + 1, math.min(w.top + list_h, #rows) do
      local r = rows[k]
      local line = model_line(r, k - 1 == w.cursor, cur_value ~= nil and r.value == cur_value, inner, name_w)
      line.data = { pick = k - 1 }
      out[#out + 1] = line
      shown = shown + 1
    end
    w.shown = math.max(shown, 1)
    for _, l in ipairs(tail) do out[#out + 1] = l end
    P.buf.set_lines(w.buf, out)
    local h = math.min(#out + 3, sh)
    P.win.set_config(w.name, {
      float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
      title = { { TEXT.title } },
    })
  end,
  choose = function(w)
    if st.sending then return end
    local m = cursor_model(w)
    local s = status()
    local sp = s.spec or {}
    local args = {}
    -- 모델: 커서 모델이 spec과 다를 때. spec이 없으면 처음 커서 모델(에이전트가 알린 모델)에서 옮겼거나 값을 받아 연 때만
    if m and m.value ~= sp.model and (sp.model ~= nil or st.args_model or m.value ~= st.model0) then args.model = m.value end
    -- effort: 고른 것이 그 모델이 받는 것일 때만 (모르는 모델이면 고른 그대로)
    if st.effort and st.effort_touched and st.effort ~= sp.effort then
      local lv = levels(m)
      if #lv == 0 and (not m or m.typed) or has(lv, st.effort) then args.effort = st.effort end
    end
    -- 모델을 바꾸면 코어가 spec의 effort를 다시 보낸다 (effort를 고르지 않았으면 모델만)
    if st.perm and st.perm ~= st.perm0 then args.permission_mode = st.perm end
    if next(args) == nil then return w:close() end
    st.sending, st.error = true, nil
    w:render()
    local opened = st.id
    P.action("session.spec.set", args, function(ok, r)
      if st.id ~= opened then return end
      st.sending = false
      if ok then
        w:close()
      else
        st.error = type(r) == "string" and r or nil
        w:render()
      end
    end)
  end,
  keys = {
    ["<Left>"] = function(w) M.step_effort(w, -1) end,
    ["<Right>"] = function(w) M.step_effort(w, 1) end,
    ["<Tab>"] = function(w) M.step_permission(w, 1) end,
    ["<S-Tab>"] = function(w) M.step_permission(w, -1) end,
  },
})
M.picker = picker

-- effort를 커서 모델이 받는 것 가운데 한 칸 옮긴다 (고른 것이 없거나 받지 않는 값이면 지금 값에서, 없으면 첫 칸부터)
function M.step_effort(w, d)
  local m = cursor_model(w)
  local lv = levels(m)
  if #lv == 0 then return end
  local i = has(lv, st.effort)
  if not i then
    i = has(lv, status().effort) or (d > 0 and 0 or #lv + 1)
  end
  i = math.min(math.max(i + d, 1), #lv)
  st.effort, st.effort_touched = lv[i], true
  w:render()
end

function M.step_permission(w, d)
  local i = has(PERMISSION_MODES, st.perm) or 0
  i = ((i - 1 + d) % #PERMISSION_MODES) + 1
  st.perm = PERMISSION_MODES[i]
  w:render()
end

local seq = 0
function M.open(args)
  args = args or {}
  local s = status()
  local sp = s.spec or {}
  seq = seq + 1
  st = {
    id = seq,
    args_model = args.model,
    effort = args.effort or sp.effort or s.effort,
    effort_touched = args.effort ~= nil,
    perm0 = s.permission_mode or s.requested_mode,
  }
  st.perm = st.perm0
  -- 처음 커서: 받은 값 → spec → 에이전트가 알린 모델 (목록의 값·실제 id와 맞대어). 받은 값이 목록에 없으면 거르는 글로 (입력한 값 줄)
  local want = args.model or sp.model
  local list = models()
  local at
  for k, m in ipairs(list) do
    if want and m.value == want then at = k; break end
  end
  if not at and not want and s.model then
    for k, m in ipairs(list) do
      if m.value == s.model or m.resolved_model == s.model then at = k; break end
    end
  end
  local text = (want and not at) and want or ""
  picker:open(text)
  -- 받은 값이 목록에 없으면 그 값(입력한 값 줄, 맨 아래)에 커서: 사용자가 그 이름을 적었다
  picker.cursor = text ~= "" and math.max(#rows_of(picker) - 1, 0) or ((at or 1) - 1)
  picker.top = 0
  picker:render()
  local m = cursor_model(picker)
  st.model0 = m and m.value
end

P.action.register("session.spec", function(ctx)
  if picker:is_open() then return picker:close() end
  M.open(ctx and ctx.args)
end, { desc = L("모델·effort·권한 모드 (세션 spec)", "Model·effort·permission mode (session spec)"), count = false })

-- spec·알린 값이 바뀌면 다시 그린다 (턴 끝에 바뀜, 받아들였지만 다름)
P.on_ui("status", function() picker:render() end)

return M
