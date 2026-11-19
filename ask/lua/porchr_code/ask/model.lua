-- porchr-code ask의 답 고르기 규칙: 받은 요청(porchr.asks()의 한 줄)에서 답 줄을 만들고, 키 하나에 무엇을 할지 고른다. 화면·엔진을 부르지 않는다
-- (init.lua가 그린다). 답은 엔진이 지키는 것(보인 뒤 잠깐·글자 뒤 Enter)을 지나야 코어에 간다: 여기서는 "답하려 한다"만 돌려준다.
--
-- 상태 st: { request_id, question(1부터), cursor(1부터), checked = { [답 번호] = true }, answers = { [칸] = 값 }, text = nil | { purpose, i, init },
--            body_scroll, warning }
local M = {}

-- 질문 칸 값의 보이는 글 (여러 개면 ", "로 잇는다). 수는 정수면 정수로
function M.display(v)
  if type(v) == "table" then return table.concat(v, ", ") end
  if type(v) == "number" then
    if v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
    return tostring(v)
  end
  return tostring(v or "")
end

function M.field(st, a)
  if a.kind ~= "question" then return nil end
  return (a.fields or {})[st.question]
end

-- 지금 보여 줄 답 줄들: { kind = "option"|"reject_msg"|"choice"|"other"|"write"|"skip"|"decline", i }
function M.rows(st, a)
  local v = {}
  if a.kind ~= "question" then
    for i, o in ipairs(a.options or {}) do
      v[#v + 1] = { kind = "option", i = i }
      -- 잡아 둔 우편함 글을 버릴 때 쓴 글은 어느 에이전트에게도 가지 않는다: 답은 코어가 준 둘뿐
      if o.kind == "reject_once" and a.kind ~= "held" then v[#v + 1] = { kind = "reject_msg", i = i } end
    end
    return v
  end
  local f = M.field(st, a)
  if f then
    if (f.kind == "choice" or f.kind == "multi") and #(f.options or {}) > 0 then
      for i = 1, #f.options do v[#v + 1] = { kind = "choice", i = i } end
      if f.allow_other then v[#v + 1] = { kind = "other" } end
    elseif f.kind == "string" or f.kind == "number" then
      v[#v + 1] = { kind = "write" }
    end
  end
  if not (f and f.required) then v[#v + 1] = { kind = "skip" } end
  v[#v + 1] = { kind = "decline" }
  return v
end

function M.multi(st, a)
  local f = M.field(st, a)
  return f ~= nil and f.kind == "multi"
end

-- 질문에 들어간다: 고른 줄을 전의 답에 맞추고, 글·수 질문이면 바로 쓰기
function M.enter_question(st, a)
  st.cursor = 1
  st.checked = {}
  st.text = nil
  local f = M.field(st, a)
  if not f then return end
  local prev = st.answers[f.key]
  if f.kind == "choice" and type(prev) == "string" then
    for i, o in ipairs(f.options) do
      if o.value == prev then st.cursor = i end
    end
  elseif f.kind == "multi" and type(prev) == "table" then
    for i, o in ipairs(f.options) do
      for _, x in ipairs(prev) do
        if x == o.value then st.checked[i] = true end
      end
    end
  end
  if #(f.options or {}) == 0 and (f.kind == "string" or f.kind == "number") then
    local init = ""
    if prev ~= nil then
      init = M.display(prev)
    elseif f.kind == "number" and f.default ~= nil then
      init = M.display(f.default)
    end
    st.text = { purpose = "answer", init = init }
  end
end

function M.new(a)
  local st = { request_id = a.request_id, question = 1, cursor = 1, checked = {}, answers = {}, text = nil, body_scroll = 0, warning = nil }
  M.enter_question(st, a)
  return st
end

function M.question_count(a)
  if a.kind ~= "question" then return 0 end
  return #(a.fields or {})
end

function M.move(st, a, delta)
  local n = #M.rows(st, a)
  if n > 0 then st.cursor = math.max(1, math.min(n, st.cursor + delta)) end
  st.warning = nil
end

function M.go_question(st, a, delta)
  local n = M.question_count(a)
  local nxt = math.max(1, math.min(n, st.question + delta))
  if nxt ~= st.question then
    st.question = nxt
    M.enter_question(st, a)
  end
  st.warning = nil
end

function M.toggle(st, i)
  if st.checked[i] then st.checked[i] = nil else st.checked[i] = true end
  st.warning = nil
end

-- 체크한 답의 값 (답 차례)
local function checked_values(st, f)
  local out = {}
  for i, o in ipairs(f.options) do
    if st.checked[i] then out[#out + 1] = o.value end
  end
  return out
end

-- 다음 질문으로, 마지막이었으면 보낼 답 { action = "accept", content }
local function next_or_send(st, a)
  if st.question < M.question_count(a) then
    st.question = st.question + 1
    M.enter_question(st, a)
    return nil
  end
  return { action = "accept", content = st.answers }
end

-- 줄을 확정한다 → 할 일: nil(창 안에서 바뀜) | { respond = 답 } | { edit_report = true }
function M.confirm(st, a, row)
  st.warning = nil
  if row.kind == "option" then
    local o = a.options[row.i]
    if a.kind == "flow_gate" and o.option_id == a.edit_option_id then return { edit_report = true } end
    return { respond = { option_id = o.option_id } }
  elseif row.kind == "reject_msg" then
    st.text = { purpose = "reject", i = row.i, init = "" }
  elseif row.kind == "choice" then
    local f = M.field(st, a)
    if M.multi(st, a) then
      local picked = checked_values(st, f)
      if #picked == 0 then picked = { f.options[row.i].value } end
      st.answers[f.key] = picked
    else
      st.answers[f.key] = f.options[row.i].value
    end
    local r = next_or_send(st, a)
    return r and { respond = r }
  elseif row.kind == "other" then
    st.text = { purpose = "other", init = "" }
  elseif row.kind == "write" then
    M.enter_question(st, a)
  elseif row.kind == "skip" then
    local f = M.field(st, a)
    if f then st.answers[f.key] = nil end
    local r = next_or_send(st, a)
    return r and { respond = r }
  elseif row.kind == "decline" then
    return { respond = { action = "decline", content = {} } }
  end
  return nil
end

-- 범위 안내 ("1~5 사이의 수다" 등)
local function range_text(f, text)
  local lo, hi = f.minimum, f.maximum
  if lo ~= nil and hi ~= nil then return string.format(text.range_between, M.display(lo), M.display(hi)) end
  if lo ~= nil then return string.format(text.range_min, M.display(lo)) end
  if hi ~= nil then return string.format(text.range_max, M.display(hi)) end
  return text.out_of_range
end

-- 쓴 글을 보낸다 → 할 일 (confirm과 같다). 잘못이면 st.warning
function M.submit_text(st, a, raw, text)
  local entry = st.text
  if not entry then return nil end
  local t = (raw or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if entry.purpose == "reject" then
    st.text = nil
    local msg = nil
    if t ~= "" then msg = t end
    return { respond = { option_id = a.options[entry.i].option_id, message = msg } }
  end
  local f = M.field(st, a)
  if not f then return nil end
  if t == "" then
    st.warning = text.empty_answer
    return nil
  end
  local value
  if f.kind == "number" then
    local n = tonumber(t)
    if n == nil then
      st.warning = text.need_number
      return nil
    end
    if (f.minimum ~= nil and n < f.minimum) or (f.maximum ~= nil and n > f.maximum) then
      st.warning = range_text(f, text)
      return nil
    end
    value = n
  elseif f.kind == "multi" then
    value = checked_values(st, f)
    value[#value + 1] = t
  else
    value = t
  end
  st.answers[f.key] = value
  st.text = nil
  local r = next_or_send(st, a)
  return r and { respond = r }
end

return M
