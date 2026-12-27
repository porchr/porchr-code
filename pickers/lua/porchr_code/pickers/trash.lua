-- porchr-code pickers: 휴지통 창 (`trash.view`, 플러그인 API 3, porchr.ui.select 위에)
--
-- 지운 세션의 목록 (지운 때가 늦은 것부터): 지운 때 · 크기 · 폴더 · 이름 (sub였으면 표시). 목록은 porchr.fetch("trash")로 열 때와 바꾼 뒤에
-- 읽는다 (코어가 폴더 크기를 재는 동안 창에 그렇게 보인다).
-- - Enter: 되살리고 그 세션으로 간다. Ctrl+R: 되살리기만 (창은 그대로: 여럿을 되살릴 때)
-- - Ctrl+E: 커서 줄의 세션을 영구히 지운다. 맨 아래 "휴지통 비우기" 줄의 Enter: 모두 지운다. 둘 다 엔진의 확인 창이 묻는다
--   (porchr.action("trash.empty")), 그동안 이 창은 뒤에 그대로 있다
-- 결과·오류 글은 엔진이 알린다. 답을 기다리는 동안에는 또 하지 않는다 (같은 세션을 두 번 되살리지 않게)
local P = porchr
local C = require("porchr_code.pickers.common")
local lists = require("porchr_code.pickers.lists")
local L = C.L

local TEXT = {
  title = L(" 휴지통 ", " Trash "),
  title_count = L(" 휴지통 (%d개, %s) ", " Trash (%d, %s) "),
  loading = L("휴지통을 읽는 중…", "Reading the trash…"),
  empty = L("휴지통이 비어 있다", "The trash is empty"),
  no_match = L("맞는 세션이 없다", "No matching sessions"),
  hint = L("Enter 되살려 열기 · Ctrl+R 되살리기만 · Ctrl+E 영구히 지우기 · 글자로 거르기 · Esc 닫기",
    "Enter restore and open · Ctrl+R restore only · Ctrl+E delete forever · type to filter · Esc close"),
  sub = L(" (sub)", " (sub)"),
  no_time = L("모름", "unknown"),
  all_row = L("휴지통 비우기 (모두 영구히 지우기)", "Empty the trash (delete everything forever)"),
}

local M = { text = TEXT }

-- 폴더 칸의 폭: 고르기 창(select.lua)이 마지막 칸 앞에 주는 폭(창 안의 절반)에서 때(11칸)와 크기(9칸)를 뺀 만큼, 24칸까지. 창이 뒤를 또 자르지
-- 않게 여기서 앞을 자른다 (폴더는 뒤쪽이 중요하다)
function M.folder_width()
  local inner = math.min(math.max(C.screen() - 4, 20), 110) - 4
  return math.min(math.max(math.floor(inner / 2) - 13 - 11 - 2, 8), 24)
end

-- 줄들: 휴지통 항목, 있으면 맨 아래에 비우기 줄
function M.items(list)
  local out = {}
  for _, e in ipairs(list.entries or {}) do out[#out + 1] = e end
  if #out > 0 then out[#out + 1] = { all = true, size = list.total_size } end
  return out
end

function M.cells(e)
  if e.all then return { "", e.size or "", "", TEXT.all_row } end
  local time = e.deleted_ts and C.local_time(e.deleted_ts) or TEXT.no_time
  local name = e.title or C.short(e.session_id)
  if e.parent_session_id then name = name .. TEXT.sub end
  return { time, e.size or "", C.truncate_left(C.home_short(e.cwd or "?"), M.folder_width()), name }
end

-- 지금 창의 손잡이와 기다리는 일 (한 번에 하나), 그 창이 목록을 한 번은 읽었나
local open_as, busy, loaded

-- 목록을 (다시) 읽어 창에 넣는다. 그사이 닫혔거나 다시 연 창이면 버린다
local function load(h)
  P.fetch("trash", nil, function(ok, r)
    if open_as ~= h or not h.is_open() then return end
    -- 다시 읽지 못했으면(코어와 끊겼다) 있던 줄을 그대로 둔다: 다시 붙은 뒤 이어서 쓴다
    if not ok then
      if not loaded then h.update({}, { empty = tostring(r) }) end
      return
    end
    loaded = true
    local n = #(r.entries or {})
    h.update(M.items(r), {
      prompt = string.format(TEXT.title_count, n, r.total_size or ""),
      empty = n == 0 and TEXT.empty or TEXT.no_match,
    })
  end)
end

-- 동작을 하나 걸고 답이 오면 목록을 다시 읽는다. after(답)이 있으면 됐을 때 부른다
local function run(h, name, args, after)
  if busy then return end
  local mine = {}
  busy = mine
  P.action(name, args, function(ok, r)
    if busy == mine then busy = nil end
    if ok and after then after(r) end
    if open_as == h and h.is_open() then load(h) end
  end)
end

local function delete(h, e)
  if not e then return end
  run(h, "trash.empty", e.all and { all = true } or { entry = e.entry })
end

local function restore(h, e, go)
  if not e or e.all then return end
  run(h, "trash.restore", { entry = e.entry }, go and function(r)
    -- 답을 기다리는 동안 창을 닫았으면 화면을 옮기지 않는다 (되살리기는 끝났다)
    if open_as ~= h or not h.is_open() then return end
    h.close()
    P.action("session.switch", { id = r.session_id })
  end)
end

P.action.register("trash.view", function()
  local h
  busy, loaded = nil, false
  h = lists.select({}, {
    prompt = TEXT.title,
    hint = TEXT.hint,
    empty = TEXT.loading,
    format_item = M.cells,
    key = function(e) return e.all and "" or e.entry end,
    -- 맨 끝 세션을 지운 뒤 같은 키를 또 눌러 모두 비우지 않게
    tail = function(e) return e.all end,
    keys = {
      -- Enter도 여기서: 고르면 닫히는 창이지만, 되살리는 답이 올 때까지 (비우기는 확인 창 뒤에도) 남아 있게
      ["<CR>"] = function(e)
        if e and e.all then return delete(h, e) end
        restore(h, e, true)
      end,
      ["<C-r>"] = function(e) restore(h, e, false) end,
      ["<C-e>"] = function(e)
        if e and not e.all then delete(h, e) end
      end,
    },
  }, function(e)
    -- 두 번 누르기 (창은 이미 닫혔다): Enter와 같다
    if not e then return end
    if e.all then return P.action("trash.empty", { all = true }) end
    P.action("trash.restore", { entry = e.entry }, function(ok, r)
      if ok then P.action("session.switch", { id = r.session_id }) end
    end)
  end)
  open_as = h
  if h then load(h) end
end, { desc = L("휴지통 (지운 세션 되살리기·비우기)", "Trash (restore or empty deleted sessions)"), count = false })

return M
