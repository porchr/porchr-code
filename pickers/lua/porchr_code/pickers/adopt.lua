-- porchr-code pickers: 에이전트 세션 이어받기 창 (`session.adopt`, 플러그인 API 3)
--
-- porchr 밖(터미널)에서 만든 에이전트 세션이나 지운 porchr 세션의 대화를 새 porchr 세션으로 잇는다.
-- - 목록은 엔진 읽기 porchr.fetch("agent_sessions")(코어가 그 CLI 기록을 읽기만 한다)로 연 때 한 번 읽는다. 고친 때가 늦은 것부터,
--   지금 세션의 폴더와 그 아래에서 시작한 것이 먼저 (그 뒤에 다른 폴더). 치면 거른다: 이름·첫 글·폴더·브랜치·id·가진 porchr 세션 이름
-- - 줄 끝 표시: 그 대화를 가진 porchr 세션(`porchr <이름>`, 목록에 없으면 지우는 중), porchr 밖에서 열려 있으면 `열림 pid …`
-- - Enter: 가진 porchr 세션이 있으면 그 세션으로 (이어받지 않는다), 아니면 이어받는다 (porchr.action("session.adopt_id")). 맞는 줄이 없으면 친 글을
--   id·이름으로 이어받는다 (목록은 빠질 수 있다: 늘 되는 길은 id·이름). 열려 있으면 엔진의 충돌 창 (session.adopt_conflict: y 닫은 뒤 다시·
--   f fork·n 그만)
-- - 이어받는 동안(앞 대화를 받는 동안, 30초까지) 창 아래에 그렇게 보이고 Enter를 받지 않는다. 창이 그 이어받기를 기다리는 동안만 답이 화면을
--   옮긴다 (번호표): Esc로 닫았거나 다른 이어받기를 걸었거나 보는 세션이 바뀌었으면 이어받기는 그대로 끝나고 알리기만 한다
-- - 기록을 읽지 못했으면(unreadable) 목록은 비고, 친 id는 지금 세션의 폴더를 그 세션의 시작 폴더로 준다 (기록에서 찾으면 코어가 쓰지 않는다)
-- 그리는 모양은 옮기기 전 엔진 창 그대로다 (화면 가운데, 폭 화면-4를 20~110, 줄마다 이름  폴더 · 고친 때  표시, 아래에 커서 줄 자세히 네 줄과 안내 줄)
local P = porchr
local C = require("porchr_code.pickers.common")
local pick_win = require("porchr_code.pickers.pick_win")
local L, W, sat, trunc = C.L, C.W, C.sat, C.trunc

local TEXT = {
  title = L(" 에이전트 세션 이어받기 · %s ", " Adopt an agent session · %s "),
  filter = L("거르기 › ", "Filter › "),
  loading = L("%s 기록을 읽는 중…", "Reading %s's records…"),
  unreadable = L("%s 기록을 읽지 못했다 (%s) · 세션 id를 치고 Enter면 지금 폴더로 이어받는다",
    "Could not read %s's records (%s) · type a session id and press Enter to adopt it into this folder"),
  none = L("%s 기록에 세션이 없다 · 세션 id나 이름을 쳐도 된다", "No sessions in %s's records · you can type a session id or name"),
  no_match = L("맞는 세션이 없다 · Enter면 친 글을 id·이름으로 이어받는다", "No matching session · Enter adopts what you typed as an id or name"),
  owner_leaving_mark = L("%s (지우는 중)", "%s (being removed)"),
  open_mark = L("열림 pid %s", "open · pid %s"),
  branch = L(" · 브랜치 %s", " · branch %s"),
  created = L("만든 때 %s · ", "started %s · "),
  folder = L("폴더 %s · %s고친 때 %s", "Folder %s · %smodified %s"),
  first = L("첫 글: %s", "First prompt: %s"),
  enter_owner = L("porchr 세션 %s이 이 대화를 가지고 있다 · Enter면 그 세션으로", "porchr session %s has this conversation · Enter goes there"),
  enter_leaving = L("지우는 중인 porchr 세션 %s이 아직 이 대화를 쓴다 · 지우기가 끝난 뒤에",
    "porchr session %s is being removed and still writes this conversation · try after it is removed"),
  enter_open = L("porchr 밖에서 열려 있다 (%s) · Enter면 닫고 다시·fork·그만을 고른다", "Open outside porchr (%s) · Enter: close it and retry, fork, or cancel"),
  enter_adopt = L("Enter면 새 porchr 세션으로 이어받는다 (앞 대화를 같이 받는다)", "Enter adopts it into a new porchr session (its conversation before comes along)"),
  enter_typed = L("Enter면 \"%s\"를 에이전트 세션 id·이름으로 이어받는다", "Enter adopts \"%s\" as an agent session id or name"),
  busy = L("이어받는 중: %s · 앞 대화를 받는 중 (30초까지)…", "Adopting %s · getting its earlier conversation (up to 30 s)…"),
  skipped = L(" · 건너뛴 기록 %d", " · %d records skipped"),
  hint = L("Enter 이어받기 · 치면 거른다 (id·이름·폴더) · Esc 닫기  %s%s", "Enter adopt · type to filter (id·name·folder) · Esc close  %s%s"),
  hint_unsupported = L("Esc 닫기", "Esc close"),
  -- 알림 (옮기기 전 엔진 글 그대로)
  type_id = L("에이전트 세션 id나 이름을 치고 Enter (Claude Code `/status`에 둘 다 보인다)", "Type the agent session id or name (Claude Code `/status` shows both), then Enter"),
  owner_leaving = L("지우는 중인 porchr 세션 %s의 claude가 아직 이 대화를 쓴다: 지우기가 끝난 뒤 다시 한다",
    "porchr session %s is being removed and its claude is still writing this conversation: try again after it is removed"),
  owner_is_here = L("지금 세션이 이미 그 대화를 가지고 있다", "This session already has that conversation"),
  open_unknown = L("porchr 밖의 프로세스", "A process outside porchr"),
  adopted = L("이어받았다: %s → 세션 %s", "Adopted %s → session %s"),
  adopted_fork = L("fork해서 이어받았다: %s → 세션 %s (원래 세션은 그대로)", "Adopted %s as a fork → session %s (the original session is left as it is)"),
  taken = L("porchr 세션 %s이 이미 %s을 가지고 있다: 그리로 갔다", "porchr session %s already has %s: went there"),
  taken_later = L("porchr 세션 %s이 이미 %s을 가지고 있다", "porchr session %s already has %s"),
  open_later = L("%s을 이어받지 않았다: porchr 밖에서 열려 있다 (%s). 이어받기 창을 다시 열어 고른다",
    "Did not adopt %s: it is open outside porchr (%s). Open the adopt window again to choose"),
  go = L("가기", "go"),
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("이어받기 창 닫기", "Close the adopt window"),
  key_choose = L("이어받기: 커서 줄 이어받기", "Adopt: adopt the cursor line"),
  key_prev = L("이어받기: 위 줄", "Adopt: line above"),
  key_next = L("이어받기: 아래 줄", "Adopt: line below"),
  key_half_down = L("이어받기: 반 화면 아래", "Adopt: half a page down"),
  key_half_up = L("이어받기: 반 화면 위", "Adopt: half a page up"),
  key_first = L("이어받기: 맨 위", "Adopt: first line"),
  key_last = L("이어받기: 맨 아래", "Adopt: last line"),
  key_none = L("이어받기: 거르는 글은 끝에만 쓴다", "Adopt: the filter is typed at its end only"),
  key_erase = L("이어받기: 거르는 글 한 글자 지우기", "Adopt: erase a filter character"),
  key_erase_word = L("이어받기: 거르는 글 낱말 지우기", "Adopt: erase a filter word"),
  key_erase_all = L("이어받기: 거르는 글 모두 지우기", "Adopt: clear the filter"),
}

-- 커서 줄 자세히 줄 수
local DETAIL = 4

local M = { text = TEXT }

-- 창 하나의 상태 (열 때 새로): 에이전트, 지금 세션의 폴더(실제 경로), 목록을 읽었나("loading" | "ready" | "failed"), 목록, 못 읽은 까닭,
-- 보이는 줄(목록 항목의 위치), 줄을 만든 거르는 글, 이어받는 중 { ticket, label, conflict }
local A = { agent = "claude", base = "", home = nil, load = "loading", list = nil, err = nil, rows = {}, built_for = nil, busy = nil }
-- 마지막으로 건 이어받기의 번호표 (창을 다시 열어도 이어 센다)
local ticket = 0

local function starts(s, p) return s:sub(1, #p) == p end

local cli_label = C.agent_label

-- `~/경로` (집 폴더 아래면)
local function tilde(path)
  local h = A.home
  if h and h ~= "" then
    if path == h then return "~" end
    if starts(path, h) and path:sub(#h + 1, #h + 1) == "/" then return "~" .. path:sub(#h + 1) end
  end
  return path
end

local function base_trimmed() return (A.base:gsub("/+$", "")) end

-- 지금 세션의 폴더와 그 아래에서 시작했나
local function under_base(cwd)
  return cwd == A.base or starts(cwd, base_trimmed() .. "/")
end

-- 줄의 폴더: 지금 폴더면 `.`, 그 아래면 `./아래`, 아니면 `~/경로`
local function folder(cwd)
  if cwd == A.base then return "." end
  local b = base_trimmed() .. "/"
  if starts(cwd, b) then return "./" .. cwd:sub(#b + 1) end
  return tilde(cwd)
end

local function entries()
  if A.load == "ready" and A.list then return A.list.sessions or {} end
  return {}
end

local function unreadable()
  if A.load == "ready" and A.list then return A.list.unreadable end
end

-- 도는 코어가 이어받기를 모르거나(옛 코어) 그 에이전트의 대화를 이어받지 못한다: 그 까닭 글
local function unsupported()
  if A.load == "ready" and A.list then return A.list.unsupported end
end

-- 세션 목록에서 그 porchr 세션 (없으면 nil)
local function session(id)
  for _, i in ipairs(P.sessions() or {}) do
    if i.session_id == id then return i end
  end
end

-- 항목의 보이는 이름: 그 CLI가 보이는 이름 → 첫 글(첫 줄) → id 8자
function M.entry_label(e)
  if e.title then return e.title end
  local first = e.first_prompt and (e.first_prompt:match("^([^\n]*)") or "") or ""
  if first ~= "" then return first end
  return C.short(e.agent_session_id)
end

-- 거르는 글이 바뀌었으면 줄을 다시 만든다: 고친 때가 늦은 것부터 온 차례 그대로 지금 폴더와 그 아래 → 다른 폴더.
-- keep: 거르는 글은 그대로이고 세션 목록만 바뀌었다 (가진 porchr 세션 이름으로 거르는 줄이 바뀔 수 있다): 맨 위 줄은 그대로, 커서는 같은 항목에
local function refresh(w, force, keep)
  local f = C.lower(C.trim(w:text()))
  if not force and A.built_for == f then return end
  local was = keep and #A.rows > 0 and (entries()[A.rows[math.min(w.cursor, #A.rows - 1) + 1]] or {}).agent_session_id or nil
  local here, other = {}, {}
  for k, e in ipairs(entries()) do
    local hit = f == ""
    if not hit then
      local owner = ""
      if e.porchr_session_id then
        local s = session(e.porchr_session_id)
        owner = s and C.label(s) or ""
      end
      local hay = table.concat({ e.title or "", e.first_prompt or "", e.cwd or "", tilde(e.cwd or ""), e.git_branch or "", e.agent_session_id or "", owner }, "\n")
      hit = C.lower(hay):find(f, 1, true) ~= nil
    end
    if hit then
      if under_base(e.cwd or "") then here[#here + 1] = k else other[#other + 1] = k end
    end
  end
  for _, k in ipairs(other) do here[#here + 1] = k end
  A.rows = here
  A.built_for = f
  if keep then
    for k, i in ipairs(A.rows) do
      if entries()[i].agent_session_id == was then
        w.cursor = k - 1
        break
      end
    end
    w.cursor = math.min(w.cursor, math.max(#A.rows - 1, 0))
    return
  end
  w.cursor = math.min(w.cursor, math.max(#A.rows - 1, 0))
  w.top = 0
end

local function cursor_entry(w)
  if #A.rows == 0 then return nil end
  return entries()[A.rows[math.min(w.cursor, #A.rows - 1) + 1]]
end

-- 그 대화를 가진 porchr 세션이 지우는 중인가 (목록에 없거나 지우는 중 표시: 코어가 이어받기를 막는다)
local function owner_leaving(s)
  return s == nil or s.deleting == true
end

-- 지우는 중인 가진 세션의 보이는 이름 (목록에 있으면 이름, 없으면 id 앞 8글자)
local function leaving_name(s, id)
  return s and C.label(s) or C.short(id)
end

-- 줄 끝 표시 (글, 이름표): 그 대화를 가진 porchr 세션 (지우는 중이면 그 표시), porchr 밖에서 열림
local function mark_of(e)
  if e.porchr_session_id then
    local s = session(e.porchr_session_id)
    local owner = owner_leaving(s) and string.format(TEXT.owner_leaving_mark, leaving_name(s, e.porchr_session_id)) or C.label(s)
    return "porchr " .. owner, "TreeCurrent"
  end
  if e.open then return string.format(TEXT.open_mark, tostring(e.open.pid)), "Warn" end
  return "", nil
end

-- 충돌 창이 떠 있나 (그동안 아래 안내 줄은 이어받는 중이 아니다: 사용자가 고르는 중)
local function conflict_up()
  local c = P.confirm.get()
  return c ~= nil and c.kind == "adopt_open"
end

local win, adopt

-- 이어받기의 답 (번호표): 창이 그 이어받기를 기다리고 있을 때만 화면을 옮기고 충돌 창을 띄운다. 늦은 답은 알리기만 (보던 세션을 몰래 바꾸지
-- 않고, 그 사이 연 다른 확인 창을 덮지 않는다). 코어가 거절했으면 엔진이 이미 알렸다 (창은 남는다)
local function answered(t, asked, ok, r)
  local waiting = win:is_open() and A.busy ~= nil and A.busy.ticket == t
  if waiting then A.busy = nil end
  if not ok or type(r) ~= "table" then
    if win:is_open() then win:render() end
    return
  end
  local label = asked.label
  local name_of = function(id)
    local s = session(id)
    return s and C.label(s) or C.short(id)
  end
  if r.status == "adopted" or r.status == "forked" then
    local msg = string.format(r.status == "forked" and TEXT.adopted_fork or TEXT.adopted, label, C.short(r.session_id))
    if waiting then
      win:close()
      P.notify(msg)
      P.action("session.switch", { id = r.session_id })
    else
      local k = P.keymap.lookup("session.pick")
      P.notify(msg .. (k and (" (" .. k .. " " .. TEXT.go .. ")") or ""))
    end
  elseif r.status == "taken" and r.session_id == (P.state() or {}).session_id then
    if waiting then win:close() end
    P.notify(TEXT.owner_is_here)
  elseif r.status == "taken" then
    if waiting then
      win:close()
      P.notify(string.format(TEXT.taken, name_of(r.session_id), label))
      P.action("session.switch", { id = r.session_id })
    else
      P.notify(string.format(TEXT.taken_later, name_of(r.session_id), label))
    end
  elseif r.status == "open_elsewhere" and waiting then
    -- 엔진의 충돌 창: y·f는 다시 한 이어받기의 답이 같은 길로 온다, n은 ok = false. 그동안 창은 그 이어받기를 기다린다
    A.busy = { ticket = t, label = label, conflict = true }
    P.action("session.adopt_conflict", {
      key = asked.key, label = label, agent = asked.agent, cwd = asked.cwd, agent_session_id = r.agent_session_id, open = r.open,
    }, function(ok2, r2)
      if ok2 then return answered(t, asked, ok2, r2) end
      if A.busy and A.busy.ticket == t then A.busy = nil end
      if win:is_open() then win:render() end
    end)
  elseif r.status == "open_elsewhere" then
    P.notify(string.format(TEXT.open_later, label, r.open and r.open.text or TEXT.open_unknown), "warn")
  end
  if win:is_open() then win:render() end
end

-- 이어받는다: 에이전트 세션 id나 이름, 보이는 이름. 기록을 읽지 못했으면 친 id는 지금 폴더의 세션으로 (기록에서 찾으면 코어는 이 폴더를 쓰지 않는다)
adopt = function(key, label)
  ticket = ticket + 1
  local t = ticket
  local asked = { key = key, label = label, agent = A.agent, cwd = unreadable() and A.base or nil }
  A.busy = { ticket = t, label = label }
  P.action("session.adopt_id", { key = asked.key, label = asked.label, agent = asked.agent, cwd = asked.cwd }, function(ok, r) answered(t, asked, ok, r) end)
end

win = pick_win.new({
  name = "session_adopt",
  prefix = TEXT.filter,
  ellipsis = true,
  text = TEXT,
  count = function(w)
    refresh(w)
    return #A.rows
  end,
  on_change = function(w) refresh(w) end,
  -- 붙여 넣은 글은 한 줄로 (세션 id를 붙여 넣는 일이 많다): 줄마다 앞뒤 빈칸을 떼고 빈 줄은 빼고 빈칸으로 잇는다
  on_paste = function(t)
    local parts = {}
    for line in (t .. "\n"):gmatch("([^\r\n]*)[\r\n]") do
      local s = C.trim(line)
      if s ~= "" then parts[#parts + 1] = s end
    end
    return table.concat(parts, " ")
  end,
  render = function(w)
    refresh(w)
    local sw, sh = C.screen()
    local width = math.min(math.min(math.max(sat(sw - 4), 20), 110), sw)
    -- 거르는 줄·빈 줄·자세히·빈 줄·안내 줄·테두리
    local fixed = 1 + 1 + DETAIL + 1 + 1 + 2
    local n = #A.rows
    local inner_w = sat(width - 4)
    local cli = cli_label(A.agent)
    local text = w:text()
    -- 줄이 없으면 그 까닭 (접힌 줄까지 다 보이게 목록 자리를 넓힌다)
    local note = {}
    if n == 0 then
      local msg
      if A.load == "loading" then
        msg = string.format(TEXT.loading, cli)
      elseif A.load == "failed" then
        msg = A.err or ""
      elseif unsupported() then
        msg = unsupported()
      elseif unreadable() then
        msg = string.format(TEXT.unreadable, cli, unreadable())
      elseif C.trim(text) == "" then
        msg = string.format(TEXT.none, cli)
      else
        msg = TEXT.no_match
      end
      note = P.str.wrap("  " .. msg, math.max(inner_w, 1))
    end
    local list_h = math.min(math.max(n, #note, 1), math.max(sat(sh - fixed), 1))
    w.shown = list_h
    local h = math.min(list_h + fixed, sh)
    local cursor = math.min(w.cursor, math.max(n - 1, 0))
    w.cursor = cursor
    local out = {}
    for k = 1, math.min(#note, list_h) do out[k] = { { note[k], "Dim" } } end
    -- 줄이 줄었으면(세션 목록이 바뀌어 거른 줄이 빠졌다) 맨 위 줄도 끝에 맞춘다
    local top = math.max(math.min(w.top, cursor, sat(n - list_h)), sat(cursor - sat(list_h - 1)))
    w.top = top
    local list = entries()
    -- 표시 칸은 보이는 줄 가운데 가장 넓은 것 (줄마다 이름·폴더 칸이 같은 자리에)
    local widest = 0
    for k = top, math.min(top + list_h, n) - 1 do widest = math.max(widest, W((mark_of(list[A.rows[k + 1]])))) end
    local mark_w = widest == 0 and 0 or math.min(widest + 2, math.floor(inner_w / 3))
    for k = top, math.min(top + list_h, n) - 1 do
      local e = list[A.rows[k + 1]]
      local selected = k == cursor
      local mark_text, mark_hl = mark_of(e)
      local name_w = math.max(math.floor(sat(inner_w - (2 + mark_w)) * 11 / 20), 8)
      local name = trunc(M.entry_label(e), name_w)
      local pad = sat(name_w - W(name))
      local tail_w = sat(inner_w - (2 + name_w + mark_w + 2))
      local tail = trunc(folder(e.cwd or "") .. " · " .. C.local_time(e.modified_ts), tail_w)
      local tail_pad = sat(tail_w - W(tail))
      local line = {
        selected and { "❯ ", "PickerCursor" } or { "  " },
        selected and { name, { bold = true } } or { name },
        { string.rep(" ", pad + 2) },
        { tail, "Dim" },
      }
      if mark_text ~= "" then
        line[#line + 1] = { string.rep(" ", tail_pad + 2) }
        line[#line + 1] = { trunc(mark_text, sat(mark_w - 2)), mark_hl }
      end
      -- 마우스로 누른 줄의 항목 (pick_win의 on_click)
      line.data = { pick = k }
      out[#out + 1] = line
    end
    while #out < list_h do out[#out + 1] = { { "" } } end
    -- 커서 줄 자세히 (네 줄): id·브랜치, 폴더·때, 첫 글, Enter가 할 일
    out[#out + 1] = { { "" } }
    local detail = {}
    local e = cursor_entry(w)
    if e then
      local branch = e.git_branch and string.format(TEXT.branch, e.git_branch) or ""
      detail[#detail + 1] = { { trunc("id " .. e.agent_session_id .. branch, inner_w), "Dim" } }
      local created = e.created_ts and string.format(TEXT.created, C.local_time(e.created_ts)) or ""
      detail[#detail + 1] = { { trunc(string.format(TEXT.folder, tilde(e.cwd or ""), created, C.local_time(e.modified_ts)), inner_w), "Dim" } }
      local first = ""
      for l in ((e.first_prompt or "") .. "\n"):gmatch("([^\n]*)\n") do
        if C.trim(l) ~= "" then
          first = l
          break
        end
      end
      detail[#detail + 1] = { { trunc(string.format(TEXT.first, first), inner_w), "Dim" } }
      local todo, hl
      local owner = e.porchr_session_id and session(e.porchr_session_id)
      if e.porchr_session_id and owner_leaving(owner) then
        -- 가진 세션이 지우는 중 (목록에 남은 지우는 중 표시도): 그리로 가지 않고 코어도 이어받기를 막는다
        todo, hl = string.format(TEXT.enter_leaving, leaving_name(owner, e.porchr_session_id)), "Warn"
      elseif owner then
        todo, hl = string.format(TEXT.enter_owner, C.label(owner)), "TreeCurrent"
      elseif e.open then
        todo, hl = string.format(TEXT.enter_open, e.open.text or ""), "Warn"
      else
        todo, hl = TEXT.enter_adopt, nil
      end
      detail[#detail + 1] = { hl and { trunc(todo, inner_w), hl } or { trunc(todo, inner_w) } }
    elseif C.trim(text) ~= "" and not unsupported() then
      detail[#detail + 1] = { { trunc(string.format(TEXT.enter_typed, C.trim(text)), inner_w) } }
    end
    while #detail < DETAIL do detail[#detail + 1] = { { "" } } end
    for _, l in ipairs(detail) do out[#out + 1] = l end
    out[#out + 1] = { { "" } }
    if A.busy and not (A.busy.conflict and conflict_up()) then
      out[#out + 1] = { { trunc(string.format(TEXT.busy, A.busy.label), inner_w), "Info" } }
    elseif unsupported() then
      out[#out + 1] = { { trunc(TEXT.hint_unsupported, inner_w), "FloatHint" } }
    else
      local count = n == 0 and "0/0" or string.format("%d/%d", cursor + 1, n)
      local skipped = (A.load == "ready" and A.list and (A.list.skipped or 0) > 0) and string.format(TEXT.skipped, A.list.skipped) or ""
      out[#out + 1] = { { trunc(string.format(TEXT.hint, count, skipped), inner_w), "FloatHint" } }
    end
    P.buf.set_lines(w.buf, out)
    P.win.set_config(w.name, {
      float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
      title = { { string.format(TEXT.title, cli) } },
    })
  end,
  choose = function(w)
    refresh(w)
    -- 이어받는 중에는 Enter를 받지 않는다
    if A.busy then return end
    -- 친 id·이름으로도 이어받을 수 없다 (그 까닭만)
    if unsupported() then return P.notify(unsupported()) end
    if #A.rows == 0 then
      local typed = C.trim(w:text())
      if typed == "" then
        if A.load ~= "loading" then P.notify(TEXT.type_id) end
        return
      end
      adopt(typed, typed)
      return w:render()
    end
    local e = cursor_entry(w)
    if not e then return end
    if e.porchr_session_id then
      local owner = session(e.porchr_session_id)
      if owner_leaving(owner) then
        -- 지우는 중인 세션 (목록에 없거나 지우는 중 표시): 그 claude가 아직 이 대화를 쓴다
        return P.notify(string.format(TEXT.owner_leaving, leaving_name(owner, e.porchr_session_id)))
      end
      w:close()
      if owner.session_id == (P.state() or {}).session_id then return P.notify(TEXT.owner_is_here) end
      return P.action("session.switch", { id = owner.session_id })
    end
    adopt(e.agent_session_id, M.entry_label(e))
    w:render()
  end,
  -- 닫으면 기다리던 이어받기는 늦은 답이 된다 (알리기만)
  cancel = function() A.busy = nil end,
})
M.win = win

-- 지금 창 (시험·다른 플러그인이 본다): { rows = { 항목, … }, text, cursor, busy, base, load }
function M.current()
  if not win:is_open() then return nil end
  refresh(win)
  local rows = {}
  for k, i in ipairs(A.rows) do rows[k] = entries()[i] end
  return { rows = rows, text = win:text(), cursor = win.cursor, busy = A.busy, base = A.base, load = A.load }
end

-- 충돌 창이 열리고 닫히면 아래 안내 줄을 다시 (이어받는 중 ↔ 안내)
P.on_ui("confirm", function() if win:is_open() then win:render() end end)
-- 세션 목록이 바뀌면 다시 그린다 (가진 porchr 세션 이름)
P.on_ui("sessions", function()
  if win:is_open() then
    -- 거르는 글이 없으면 줄은 그대로다 (이름은 그릴 때 읽는다)
    if C.trim(win:text()) ~= "" then refresh(win, true, true) end
    win:render()
  end
end)

P.action.register("session.adopt", function(ctx)
  -- 처음 거르는 글 (입력창 `/resume <글>`: id·이름·폴더)
  local text = ctx and ctx.args and ctx.args.text
  if win:is_open() then
    if not text then return win:close() end
    win:set_text(text)
    refresh(win, true)
    return win:render()
  end
  local st = P.state() or {}
  local cur = C.current()
  A.agent = (cur and cur.agent) or "claude"
  -- 지금 폴더는 실제 경로로 (그 CLI 기록의 시작 폴더는 실제 경로: /tmp·링크로 연 세션에서도 "지금 폴더와 그 아래"가 맞게)
  local cwd = st.cwd or (cur and cur.cwd) or ""
  A.base = P.fs.realpath(cwd) or cwd
  -- 집 폴더 (시험은 M.home으로 정한다: 환경 변수를 바꾸지 않게)
  A.home = M.home or os.getenv("HOME")
  A.load, A.list, A.err, A.rows, A.built_for, A.busy = "loading", nil, nil, {}, nil, nil
  win:open(text)
  -- 목록은 연 때 한 번 (창을 닫았으면 버린다: 다시 열면 새로 묻는다)
  local opened = win
  local my = {}
  A.asking = my
  P.fetch("agent_sessions", { agent = A.agent }, function(ok, v)
    if not opened:is_open() or A.asking ~= my then return end
    if ok then
      A.load, A.list = "ready", v
    else
      A.load, A.err = "failed", tostring(v)
    end
    refresh(win, true)
    win:render()
  end)
end, { desc = L("에이전트 세션 이어받기", "Adopt an agent session"), count = false })

return M
