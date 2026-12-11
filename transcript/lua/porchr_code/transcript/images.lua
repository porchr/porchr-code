-- porchr-code transcript: 질문에 붙인 그림을 대화 창 그림 상자로 놓는다 (플러그인 API 3 porchr.image, cocozzang/porchr#30).
-- 코어는 질문의 그림을 세션 폴더에 두고 기록에는 그 질문의 글 조각 뒤에 그림마다 사용자 글 조각(resource_link, file:// 주소)을 남긴다.
-- 엔진은 사용자 블록 밑에 그림마다 한 줄(`[Image #1] 16×16 png`)을 그리고, 이 플러그인은 그 질문의 첫 그림 하나를 사용자 블록 오른쪽에 상자로
-- 놓는다 (float = "right", anchor = 그 조각의 seq: 대화 글에 붙어 같이 스크롤하고 글은 상자를 비켜 감긴다). 그림이 여럿이면 나머지는 그림 줄을
-- 누르거나 그 줄에서 Enter로 여는 갤러리(gallery.lua)에서 본다 (cocozzang/porchr#35). 코어는 질문의 글 조각 바로 뒤에 그림 조각을 seq가 이어지게
-- 남긴다: 바로 앞 seq가 그림 조각이 아닌 그림 조각이 그 질문의 첫 그림이다.
-- 질문 블록이 상자 아래 끝까지 차지한다 (clear: 다음 블록(답)은 상자 밑 한 줄 뒤에서. 짧은 질문의 상자가 답 옆까지 내려가 어느 질문의
-- 그림인지 헷갈리지 않게).
--
-- 옵션 porchr.opt.prompt_images (사용자 init.lua): false면 놓지 않는다 (엔진의 한 줄만), 표면 { height = 칸 수 (기본 4),
-- clear = false (다음 블록 글도 상자를 비켜 감긴다, 기본 true) }.
-- 상자 높이는 그 칸 수, 폭은 그림 비율대로 (칸의 픽셀 크기를 모르면 칸 높이를 폭의 두 배로 친다), 대화 창 폭의 1/3까지.
-- 그림을 그리지 않는 터미널(porchr.image.support().mode = "none")이면 놓지 않는다 (빈 상자가 글을 밀지 않게).
-- 지금 탭의 window가 보이는 세션의 그림만 쥔다: window마다 다른 세션을 보일 수 있어(cocozzang/porchr#52) 다른 window가 보이는 세션의 이벤트도
-- 받고(porchr.on의 shown), 어느 window에도 보이지 않게 된 세션 것은 치운다 (다시 보이면 엔진이 그 세션의 지난 이벤트를 다시 보낸다).
-- 한 번에 64개까지 (넘으면 오래된 것부터 치운다)
local P = porchr
local M = {}

-- 한 번에 쥐는 그림 수 (넘으면 오래된 것부터 치운다)
M.max = 64
-- { img, id, seq, session, w, h } (놓은 차례)
local placed = {}
-- "세션:seq" → true (같은 이벤트를 다시 받으면 두 번 놓지 않는다)
local seen = {}
-- 세션 → 마지막으로 받은 그림 조각의 seq (그 질문의 첫 그림 가리기)
local last_link = {}
-- 대화 창 폭 (on_ui win, 처음 받기 전에는 80)
local area = 80

local function opts()
  local o = P.opt.prompt_images
  if o == false then return nil end
  if type(o) ~= "table" then o = {} end
  local h = tonumber(o.height) or 4
  if h < 1 then h = 1 end
  return { height = math.floor(h), clear = o.clear ~= false }
end

-- file:// 주소 → 경로 (퍼센트 인코딩을 푼다)
function M.path_of(uri)
  local rest = type(uri) == "string" and uri:match("^file://(.*)$")
  if not rest then return nil end
  rest = rest:gsub("^localhost/", "/")
  return (rest:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

-- 상자 칸 수: 높이 rows, 폭은 그림 비율대로 (칸 크기 cell = { width, height } 픽셀, 모르면 1:2), area의 1/3까지
function M.size(pw, ph, cell, rows, width)
  local cw, ch = 1, 2
  if type(cell) == "table" and (cell.width or 0) > 0 and (cell.height or 0) > 0 then cw, ch = cell.width, cell.height end
  local cols = math.max(1, math.ceil(rows * ch * pw / (math.max(ph, 1) * cw)))
  local max = math.max(1, width // 3)
  if cols > max then cols = max end
  return cols, rows
end

-- 그림을 그리는 곳인가 (none이면 놓지 않는다)
function M.drawable()
  return P.image.support().mode ~= "none"
end

-- 놓은 상자 수 (시험용)
function M.count()
  return #placed
end

local function drop(i)
  local p = table.remove(placed, i)
  seen[p.session .. ":" .. p.seq] = nil
  P.image.unload(p.img)
end

-- 다른 window가 보이는 세션의 것도 (그 window에 상자를 놓는다)
P.on("user_message_chunk", function(ev)
  local c = type(ev.payload) == "table" and ev.payload.content
  if type(c) ~= "table" or c.type ~= "resource_link" then return end
  if type(c.mimeType) ~= "string" or not c.mimeType:match("^image/") then return end
  local sid = tostring(ev.sessionId)
  local first = last_link[sid] ~= ev.seq - 1
  last_link[sid] = ev.seq
  local o = opts()
  if not o or not first or not M.drawable() then return end
  local key = sid .. ":" .. tostring(ev.seq)
  if seen[key] then return end
  local path = M.path_of(c.uri)
  if not path then return end
  -- 파일이 없거나 읽지 못하면 놓지 않는다 (엔진의 한 줄이 "파일 없음"을 보인다)
  local img = P.image.load(path)
  if not img then return end
  local info = P.image.info(img)
  local cols, rows = M.size(info.width, info.height, P.image.support().cell, o.height, area)
  local id = P.image.place(img, { win = "transcript", float = "right", anchor = ev.seq, session = ev.sessionId, width = cols, height = rows, clear = o.clear })
  seen[key] = true
  placed[#placed + 1] = { img = img, id = id, seq = ev.seq, session = ev.sessionId, w = info.width, h = info.height }
  while #placed > M.max do drop(1) end
end, { shown = true })

-- 멈춘 턴을 되감았다: 그 턴의 사용자 글은 대화 창에서 빠진다. 그 글에 붙은 상자도 치운다 (그 seq는 앞 블록을 가리키게 된다)
P.on("turn_rewound", function(ev)
  local from = type(ev.payload) == "table" and tonumber(ev.payload.promptSeq)
  if not from then return end
  for i = #placed, 1, -1 do
    if placed[i].session == ev.sessionId and placed[i].seq >= from then drop(i) end
  end
end, { shown = true })

-- 지금 탭의 window가 보이는 세션 (window마다 세션, cocozzang/porchr#52)과 보는 세션 `to`. 옛 porchr-ui(window에 session이 없다)면 보는 세션만
local function shown(to)
  local keep = {}
  if to then keep[to] = true end
  for _, t in ipairs(P.tabs and P.tabs() or {}) do
    if t.current then
      for _, w in ipairs(t.windows or {}) do
        if w.session then keep[w.session] = true end
      end
    end
  end
  return keep
end

-- 어느 window에도 보이지 않게 된 세션의 상자를 치운다
local function drop_unshown(to)
  local keep = shown(to)
  for i = #placed, 1, -1 do
    if not keep[placed[i].session] then drop(i) end
  end
end

P.on_ui("session", function(ev) drop_unshown(ev.to) end)
P.on_ui("tabs", function()
  local st = P.state()
  drop_unshown(st and st.session_id)
end)

P.on_ui("win", function(ev)
  if ev.name ~= "transcript" or (ev.width or 0) <= 0 or ev.width == area then return end
  area = ev.width
  local o = opts()
  if not o then return end
  for _, p in ipairs(placed) do
    local cols = M.size(p.w, p.h, P.image.support().cell, o.height, area)
    P.image.set(p.id, { width = cols })
  end
end)

return M
