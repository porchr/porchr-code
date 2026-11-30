-- porchr-code pickers: 폴더 골라 새 세션 창 (`session.new_folder`, 플러그인 API 3)
--
-- session.new(Ctrl+N 등)는 지금 세션의 폴더에, 트리 a는 커서 폴더에 바로 만든다. 이 창은 다른 폴더를 고른다.
-- - 처음: 세션을 연 적이 있는 폴더가 최근 순 (연 때 있는 폴더만). 치면 거른다 (고르기 창과 같은 키: ↑↓·Ctrl+N/P, Ctrl+W, Ctrl+C)
-- - `/` `~` `.`로 시작하면 경로다: 끝이 `/`이거나 끝 조각이 `~` `.` `..`이면 그 폴더(맨 위)와 그 아래 폴더, 아니면 끝 조각으로 시작하는 폴더.
--   이름은 NFC로 맞춘다 (Finder가 만든 한글 폴더는 NFD일 때가 많고 입력기는 NFC로 친다). 친 경로를 OS가 폴더로 열면 이름이 맞지 않아도
--   맨 위에 (대소문자를 가리지 않는 볼륨). 숨은 폴더는 이름을 `.`으로 쳤을 때만. 상대 경로(`.` `..`)는 지금 세션의 폴더에서 본다
-- - Tab: 경로를 채운다 (셸처럼 겹치는 앞부분까지, 하나뿐이면 그 폴더 + `/`). 더 채울 것이 없으면 커서 줄의 폴더 + `/` (그 아래를 본다)
-- - Enter: 커서 줄의 폴더에 새 세션 (porchr.action("session.new", { cwd })). 없는 폴더는 만들지 않고 알린다 (porchr는 사용자 파일을 만들지
--   않는다). 창은 남는다
-- - 폴더는 엔진 읽기 porchr.fs로 읽는다 (글이 바뀔 때뿐: 그릴 때는 읽지 않는다)
-- 그리는 모양은 옮기기 전 엔진 창 그대로다 (화면 가운데, 폭 화면-4를 20~100, 높이는 줄 수 + 5를 화면까지, 줄은 ❯ ~/경로  세션 n개 · 지금 세션 폴더)
local P = porchr
local C = require("porchr_code.pickers.common")
local pick_win = require("porchr_code.pickers.pick_win")
local L, W, sat, trunc = C.L, C.W, C.sat, C.trunc

local TEXT = {
  title = L(" 새 세션 · 폴더 고르기 ", " New session · Pick a folder "),
  prompt = L("폴더 › ", "Folder › "),
  none_path = L("맞는 폴더가 없다 (porchr는 폴더를 만들지 않는다)", "No matching folder (porchr doesn't create folders)"),
  none_recent = L("세션을 연 폴더가 없다. 경로를 친다 (/ ~ . 로 시작)", "No folders with sessions yet. Type a path (starting with / ~ .)"),
  none = L("맞는 폴더가 없다 (경로는 / ~ . 로 시작해 친다)", "No matching folder (type a path starting with / ~ .)"),
  sessions = L("세션 %d개", "Sessions: %d"),
  current = L("지금 세션 폴더", "Current session folder"),
  hint = L("Enter 이 폴더에 새 세션 · Tab 채우기 · / ~ . 경로 · Esc 닫기 · %s", "Enter new session here · Tab complete · / ~ . path · Esc close · %s"),
  no_folder = L("폴더가 없다: %s (porchr는 폴더를 만들지 않는다)", "No such folder: %s (porchr doesn't create folders)"),
  no_match = L("맞는 폴더가 없다 (경로는 / ~ . 로 시작해 친다)", "No matching folder (type a path starting with / ~ .)"),
  -- 창 안 키의 설명 (키맵 목록에 보인다)
  key_close = L("폴더 고르기 닫기", "Close the folder picker"),
  key_choose = L("폴더 고르기: 커서 줄 폴더에 새 세션", "Folder picker: new session in the cursor folder"),
  key_prev = L("폴더 고르기: 위 줄", "Folder picker: line above"),
  key_next = L("폴더 고르기: 아래 줄", "Folder picker: line below"),
  key_half_down = L("폴더 고르기: 반 화면 아래", "Folder picker: half a page down"),
  key_half_up = L("폴더 고르기: 반 화면 위", "Folder picker: half a page up"),
  key_first = L("폴더 고르기: 맨 위", "Folder picker: first line"),
  key_last = L("폴더 고르기: 맨 아래", "Folder picker: last line"),
  key_none = L("폴더 고르기: 경로는 끝에만 쓴다", "Folder picker: the path is typed at its end only"),
  key_erase = L("폴더 고르기: 한 글자 지우기", "Folder picker: erase a character"),
  key_erase_word = L("폴더 고르기: 낱말 지우기", "Folder picker: erase a word"),
  key_erase_all = L("폴더 고르기: 모두 지우기", "Folder picker: clear"),
  key_extra = L("폴더 고르기: 경로 채우기", "Folder picker: complete the path"),
}

-- 경로 줄을 몇 개까지 (아래 폴더가 많을 때)
local MAX_ROWS = 200

local M = { text = TEXT, MAX_ROWS = MAX_ROWS }

-- 창 하나의 상태 (열 때 새로)
local F = { base = "", home = nil, recent = {}, counts = {}, rows = {}, built_for = nil }

local function starts(s, p) return s:sub(1, #p) == p end
local function ends(s, p) return p == "" or s:sub(-#p) == p end
local function chars(s) return utf8.len(s) or #s end

-- 폴더 안 이름 (dir의 실제 경로 + 이름)
local function join(dir, name)
  if dir == "" then return name end
  if ends(dir, "/") then return dir .. name end
  return dir .. "/" .. name
end

-- `~`로 줄인 경로 (보이는 모양, Tab이 채우는 모양). 경로 조각 단위로 본다
local function tilde(path)
  local h = F.home
  if h and h ~= "" then
    if path == h then return "~" end
    if starts(path, h) and path:sub(#h + 1, #h + 1) == "/" then return "~" .. path:sub(#h + 1) end
  end
  return path
end
M.tilde = function(path) return tilde(path) end

local function is_path(t) return t:match("^[/~.]") ~= nil end

-- `~` `~/…`는 집 폴더, `/…`는 그대로, 나머지(`.` `..` `./…`, 빈 글)는 지금 세션의 폴더에서. `~사용자`는 풀지 않는다.
-- 집 폴더를 모르면(빈 HOME) `~`도 풀지 않는다
local function expand(t)
  if t == "~" or starts(t, "~/") then
    if not F.home or F.home == "" then return nil end
    return F.home .. t:sub(2)
  end
  if starts(t, "~") then return nil end
  if starts(t, "/") then return t end
  if t == "" then return F.base end
  return join(F.base, t)
end

-- 겹치는 앞부분 (글자 단위). 하나도 없으면 nil
local function common_prefix(names)
  if #names == 0 then return nil end
  local first = names[1]
  local cs = {}
  for _, c in utf8.codes(first) do cs[#cs + 1] = utf8.char(c) end
  local n = #cs
  for k = 2, #names do
    local i = 0
    for _, c in utf8.codes(names[k]) do
      if i >= n or cs[i + 1] ~= utf8.char(c) then break end
      i = i + 1
    end
    n = math.min(n, i)
  end
  return table.concat(cs, "", 1, n)
end

-- 친 경로를 푼다: 볼 폴더(실제 경로), 친 이름(마지막 조각), 그 이름으로 시작하는 아래 폴더 (이름순, 같은 이름이 맨 위), 겹치는 앞부분,
-- 하나뿐이면 그 이름, 친 글에서 폴더 부분(Tab이 이름을 붙일 자리, 친 모양 그대로: ../ ~/dev/)
local function look(text)
  local last = text:match("([^/]*)$") or text
  local whole = ends(text, "/") or text == "~" or last == "." or last == ".."
  local dir_text, prefix
  if whole then
    dir_text, prefix = text, ""
  else
    local i = text:match(".*()/")
    if i then
      dir_text, prefix = text:sub(1, i), text:sub(i + 1)
    else
      dir_text, prefix = "", text
    end
  end
  local e = expand(dir_text)
  local dir = e and P.fs.realpath(e)
  if not (dir and P.fs.is_dir(dir)) then return nil end
  local want = P.str.nfc(prefix)
  local names = {}
  for _, en in ipairs(P.fs.dir(dir) or {}) do
    local norm = P.str.nfc(en.name)
    if en.dir and starts(norm, want) and not (starts(norm, ".") and not starts(want, ".")) then names[#names + 1] = { norm, en.name } end
  end
  table.sort(names, function(a, b)
    if a[1] ~= b[1] then return a[1] < b[1] end
    return a[2] < b[2]
  end)
  local exact = nil
  for k, n in ipairs(names) do
    if want ~= "" and n[1] == want then
      exact = k
      break
    end
  end
  if exact then table.insert(names, 1, table.remove(names, exact)) end
  -- 겹치는 앞부분·하나뿐인가는 자르기 전에 본다
  local norms = {}
  for k, n in ipairs(names) do norms[k] = n[1] end
  local common = common_prefix(norms)
  if common and chars(common) <= chars(want) then common = nil end
  local single = #names == 1 and names[1][2] or nil
  local raw = {}
  for k = 1, math.min(#names, MAX_ROWS) do raw[k] = names[k][2] end
  local dir_part = (whole and not ends(text, "/")) and (text .. "/") or dir_text
  return { dir = dir, prefix = prefix, names = raw, exact_name = exact ~= nil, common = common, single = single, dir_part = dir_part }
end

local function row(path) return { path = path, sessions = F.counts[path] or 0 } end

-- 친 글로 줄을 다시 만든다
local function refresh(text)
  F.built_for = text
  if not is_path(text) then
    local f = C.lower(C.trim(text))
    local rows = {}
    for _, p in ipairs(F.recent) do
      if f == "" or C.lower(tilde(p) .. " " .. p):find(f, 1, true) then rows[#rows + 1] = row(p) end
    end
    F.rows = rows
    return
  end
  local l = look(text)
  if not l then
    F.rows = {}
    return
  end
  local rows = {}
  if l.prefix == "" then
    rows[1] = row(l.dir)
  elseif not l.exact_name then
    -- 친 경로를 OS가 폴더로 여는데 이름으로는 맞지 않을 때 (대소문자를 가리지 않는 볼륨 등): 맨 위에
    local e = expand(text)
    local p = e and P.fs.realpath(e)
    if p and P.fs.is_dir(p) then rows[1] = row(p) end
  end
  for _, n in ipairs(l.names) do rows[#rows + 1] = row(join(l.dir, n)) end
  F.rows = rows
end

local function ensure(w)
  local t = w:text()
  if t ~= F.built_for then
    refresh(t)
    w.top = 0
  end
end

local function cursor_row(w)
  if #F.rows == 0 then return nil end
  return F.rows[math.min(w.cursor, #F.rows - 1) + 1]
end

-- 창을 열 때: 세션을 연 폴더 (최근 순, 연 때 있던 폴더만), 폴더마다 세션 수, 상대 경로의 기준(지금 세션의 폴더)
local function load()
  local counts, last = {}, {}
  for _, i in ipairs(P.sessions() or {}) do
    local cwd = i.cwd or ""
    counts[cwd] = (counts[cwd] or 0) + 1
    last[cwd] = math.max(last[cwd] or 0, i.updated_ts or i.created_ts or 0)
  end
  local recent = {}
  for cwd, t in pairs(last) do
    if cwd ~= "" and P.fs.is_dir(cwd) then recent[#recent + 1] = { cwd, t } end
  end
  table.sort(recent, function(a, b)
    if a[2] ~= b[2] then return a[2] > b[2] end
    return a[1] < b[1]
  end)
  F.recent = {}
  for k, r in ipairs(recent) do F.recent[k] = r[1] end
  F.counts = counts
  F.base = (P.state() or {}).cwd or ((C.current() or {}).cwd) or ""
  -- 집 폴더 (시험은 M.home으로 정한다: 환경 변수를 바꾸지 않게)
  F.home = M.home or os.getenv("HOME")
  F.built_for = nil
end

-- Enter를 눌렀는데 줄이 없을 때의 알림
local function nothing_here(text)
  if is_path(text) then return string.format(TEXT.no_folder, text) end
  return TEXT.no_match
end

local win
win = pick_win.new({
  name = "session_folder",
  prefix = TEXT.prompt,
  ellipsis = true,
  text = TEXT,
  count = function(w)
    ensure(w)
    return #F.rows
  end,
  on_change = function(w) ensure(w) end,
  -- 붙여 넣은 글은 한 줄로: 끝 줄바꿈은 뺀다 (터미널에서 복사한 경로), 가운데 줄바꿈은 엔진이 빈칸으로
  on_paste = function(t) return (t:gsub("[\r\n]+$", "")) end,
  render = function(w)
    ensure(w)
    local sw, sh = C.screen()
    local width = math.min(math.min(math.max(sat(sw - 4), 20), 100), sw)
    local n = #F.rows
    -- 낮은 화면에서도 안내 줄이 테두리 안에 (거르는 줄·빈 줄·안내 줄·테두리 = 5줄)
    local list_h = math.min(math.max(n, 1), math.max(sat(sh - 5), 1))
    w.shown = list_h
    local h = math.min(list_h + 5, sh)
    local inner_w = sat(width - 4)
    local cursor = math.min(w.cursor, math.max(n - 1, 0))
    w.cursor = cursor
    local out = {}
    local text = w:text()
    if n == 0 then
      local msg
      if is_path(text) then
        msg = TEXT.none_path
      elseif #F.recent == 0 and C.trim(text) == "" then
        msg = TEXT.none_recent
      else
        msg = TEXT.none
      end
      out[1] = { { trunc("  " .. msg, inner_w), "Dim" } }
    end
    local top = math.max(math.min(w.top, cursor), sat(cursor - sat(list_h - 1)))
    w.top = top
    for k = top, math.min(top + list_h, n) - 1 do
      local r = F.rows[k + 1]
      local selected = k == cursor
      local note = r.sessions > 0 and string.format(TEXT.sessions, r.sessions) or ""
      if r.path == F.base then note = note == "" and TEXT.current or (note .. " · " .. TEXT.current) end
      local room = math.max(sat(inner_w - (2 + (note == "" and 0 or (W(note) + 2)))), 4)
      local path = C.truncate_left(tilde(r.path), room)
      local pad = sat(room - W(path))
      local line = { selected and { "❯ ", "PickerCursor" } or { "  " }, selected and { path, { bold = true } } or { path } }
      if note ~= "" then line[#line + 1] = { string.rep(" ", pad) .. "  " .. note, "Dim" } end
      -- 마우스로 누른 줄의 항목 (pick_win의 on_click)
      line.data = { pick = k }
      out[#out + 1] = line
    end
    while #out < list_h do out[#out + 1] = { { "" } } end
    out[#out + 1] = { { "" } }
    local count = n == 0 and "0/0" or string.format("%d/%d", cursor + 1, n)
    out[#out + 1] = { { trunc(string.format(TEXT.hint, count), inner_w), "FloatHint" } }
    P.buf.set_lines(w.buf, out)
    P.win.set_config(w.name, {
      float = { relative = "screen", row = math.floor(sat(sh - h) / 2), col = math.floor(sat(sw - width) / 2), width = width, height = h, zindex = pick_win.Z },
      title = { { TEXT.title } },
    })
  end,
  choose = function(w)
    ensure(w)
    local r = cursor_row(w)
    if not r then return P.notify(nothing_here(w:text())) end
    local p = P.fs.realpath(r.path)
    if not (p and P.fs.is_dir(p)) then return P.notify(string.format(TEXT.no_folder, tilde(r.path))) end
    w:close()
    P.action("session.new", { cwd = p })
  end,
  keys = {
    -- Tab: 셸처럼 겹치는 앞부분까지 채우고(하나뿐이면 그 폴더 + /), 더 채울 것이 없으면 커서 줄의 폴더 + / (그 아래를 본다).
    -- 친 경로 모양(../, ~/)을 지킨다. 처음 목록에서는 ~로 줄인 경로
    ["<Tab>"] = function(w)
      ensure(w)
      local text = w:text()
      local l = is_path(text) and look(text) or nil
      local next = nil
      if l then
        if l.single then
          next = l.dir_part .. l.single .. "/"
        elseif l.common then
          next = l.dir_part .. l.common
        end
      end
      if not next then
        local r = cursor_row(w)
        if r then
          local rest = nil
          if l then
            if r.path == l.dir then
              rest = ""
            elseif l.dir == "/" and starts(r.path, "/") then
              rest = r.path:sub(2)
            elseif starts(r.path, l.dir .. "/") then
              rest = r.path:sub(#l.dir + 2)
            end
          end
          if rest == "" then
            next = l.dir_part
          elseif rest then
            next = l.dir_part .. rest .. "/"
          else
            next = (tilde(r.path) .. "/"):gsub("//", "/")
          end
        end
      end
      if next and next ~= text then
        w:set_text(next)
        refresh(next)
        w.top = 0
        w:render()
      end
    end,
  },
})
M.win = win

-- 지금 창의 줄 (시험·다른 플러그인이 본다): { { path, sessions }, … }, 친 글, 커서 (0부터)
function M.current()
  if not win:is_open() then return nil end
  ensure(win)
  return { rows = F.rows, text = win:text(), cursor = win.cursor, base = F.base }
end

P.action.register("session.new_folder", function()
  if win:is_open() then return win:close() end
  load()
  win:open()
end, { desc = L("새 세션 (폴더 고르기)", "New session (pick folder)"), count = false })

return M
