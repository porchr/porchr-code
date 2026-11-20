-- porchr-code confirm: 확인 창 (플러그인 API 3). 엔진 동작이 여는 확인 창(세션 지우기·보드 항목 지우기·칸 지우기·흐름 넘기기·
-- 이어받기와 보내기 충돌)을 화면 가운데에 그린다. 창 이름은 "confirm".
--
-- 엔진(porchr-ui)과 나누는 것:
-- - 확인 창은 porchr.confirm.get()으로 읽고(제목·설명 줄·안내 줄은 엔진 글) porchr.confirm.claim으로 맡는다. 이 창이 지금 확인 창을 맡아 글이 다
--   보이지 않으면(이 플러그인이 없다·고장 났다·화면이 낮다) 엔진이 최소판 확인 창을 띄운다
-- - 답은 porchr.confirm.answer로: 예·둘째 갈래를 고르면 할 일(지우기 등)은 엔진이 갖고 있다. 엔진은 지난 그림에 다 보인 확인 창에만 예를 받는다
-- - 확인 창이 떠 있는 동안 키는 모두 이 창으로 온다 (포커스와 상관없이, 묶지 않은 키는 엔진이 삼킨다)
-- 키: y·Enter 예, 둘째 갈래가 있으면 m(main만)·f(fork), n·Esc·q 아니오. 한글 상태의 ㅛ·ㅡ·ㄹ·ㅜ·ㅂ도 같다
local P = porchr

local M = {}

local WIN = "confirm"
local buf = P.buf.create()
-- 마지막으로 그린 확인 창 번호·화면 폭 (바뀔 때만 다시 그린다)
local shown = { id = nil, width = nil }

-- 창 폭: 화면 폭 - 4를 20~64로 (엔진의 확인 창과 같다)
local function width_for(screen_w)
  return math.max(20, math.min(64, math.max(screen_w - 4, 0)))
end

P.win.open(buf, {
  name = WIN,
  float = { relative = "screen", anchor = "center", width = width_for(80), height = "content", zindex = 60 },
  border = "single",
  padding = { 0, 1 },
  -- 테두리·제목은 ConfirmBorder (테마가 정한다)
  winhl = { FloatBorder = "ConfirmBorder" },
  focusable = false,
})
P.win.hide(WIN, true)

local function render()
  local c = P.confirm.get()
  if not c then
    if shown.id then
      P.win.hide(WIN, true)
      shown.id = nil
    end
    return
  end
  local screen_w = ((P.state() or {}).screen or {}).width or 80
  if shown.id == c.id and shown.width == screen_w then return end
  local w = width_for(screen_w)
  local inner = math.max(w - 4, 1)
  local lines = {}
  -- 설명 줄은 접는다 (자르면 휴지통 자리가 통째로 안 보인다)
  for _, l in ipairs(c.lines or {}) do
    for _, row in ipairs(P.str.wrap(l, inner)) do lines[#lines + 1] = { { row } } end
  end
  lines[#lines + 1] = { { "" } }
  local hint = (c.hint or ""):gsub("\n", " ")
  lines[#lines + 1] = { { P.str.truncate(hint, inner), "FloatHint" } }
  P.buf.set_lines(buf, lines)
  P.win.set_config(WIN, {
    title = { { c.title or "" } },
    float = { relative = "screen", anchor = "center", width = w, height = "content", zindex = 60 },
  })
  P.win.hide(WIN, false)
  shown.id, shown.width = c.id, screen_w
  -- 맡기는 다 그린 뒤에 (그리다 오류가 나면 맡지 않아 엔진 최소판이 뜬다)
  P.confirm.claim(c.id)
end
M.render = render

local function answer(choice)
  local c = P.confirm.get()
  if not c then return end
  -- 엔진이 받지 않으면(막 뜬 창, 다 보이지 않는다) 그 까닭을 알린다 (말없이 버리지 않게)
  local ok, why = P.confirm.answer(c.id, choice)
  if not ok and why then P.notify(why, "warn") end
end

local function key(lhs, f)
  P.keymap.set("normal", lhs, f, { win = WIN, hidden = true })
end

for _, k in ipairs({ "y", "Y", "ㅛ", "<CR>" }) do
  key(k, function() answer("yes") end)
end
for _, k in ipairs({ "n", "N", "ㅜ", "q", "ㅂ", "<Esc>" }) do
  key(k, function() answer("no") end)
end
-- 둘째 갈래: 그 확인 창의 키일 때만 (지우기의 main만 m, 이어받기 충돌의 fork f)
for _, k in ipairs({ "m", "M", "ㅡ", "f", "F", "ㄹ" }) do
  key(k, function()
    local c = P.confirm.get()
    if not (c and c.alt) then return end
    for _, a in ipairs(c.alt.keys or {}) do
      if a == k then return answer("alt") end
    end
  end)
end

P.on_ui("confirm", render)
P.on_ui("resize", render)

return M
