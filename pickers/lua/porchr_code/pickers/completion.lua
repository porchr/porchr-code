-- porchr-code pickers: 자동완성 메뉴 "completion"과 설명 창 "completion_docs" (플러그인 API 3).
-- 엔진(porchr-ui)이 정한 메뉴(porchr.completion(): 후보·고른 줄·설명 창을 보일 때·자리)를 입력창 커서 줄 위에 그린다 (blink.cmp 모양):
-- 줄마다 ` /이름 (별칭)  인자 힌트  설명 첫 줄` (슬래시 명령, porchr가 맡는 명령은 설명 끝에 `(porchr)`), ` 낱말  출처` (낱말), ` @경로` (파일), 친 글과 맞은 글자는 PmenuMatch,
-- 고른 줄은 PmenuSel, 아래 테두리에 `고른 줄/모두`, 글 가운데 메뉴면 ` 스킬 `, 파일 후보의 기준 폴더가 세션 폴더와 다르면 위 테두리에 ` @ · 폴더 `.
-- 슬래시 명령을 골라 잠깐 머물면 오른쪽(자리가 없으면 왼쪽, 그다음 위)에 설명 창 (설명 전체·인자·다른 이름).
-- 키(고르기·넣기·닫기·설명 넘기기)는 엔진의 completion.* 동작이다. 그린 뒤 porchr.completion.claim으로 맡는다 (맡지 않으면 엔진 최소판)
local P = porchr
local W = P.str.width
local truncate = P.str.truncate

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local TEXT = {
  skills = L(" 스킬 ", " Skills "),
  dir = " @ · %s ",
  no_desc = L("(설명 없음)", "(no description)"),
  args = L("인자: %s", "Arguments: %s"),
  aliases = L("다른 이름: %s", "Aliases: %s"),
  -- porchr가 맡는 명령 (porchr.slash.register): 줄의 설명 끝 표시, 설명 창의 안내
  porchr_tag = "(porchr)",
  porchr_note = L("porchr가 맡는다: 에이전트에 보내지 않는다", "Handled by porchr: not sent to the agent"),
  -- 낱말 출처 (출처 칸 폭은 가장 긴 이름의 폭)
  sources = { L("입력", "Input"), L("기록", "History"), L("본문", "Chat") },
}

local M = { text = TEXT }

local MENU, DOCS = "completion", "completion_docs"
-- 보통 떠 있는 창(50) 밑: 엔진이 그리던 메뉴처럼 다른 떠 있는 창보다 아래 층
local ZM, ZD = 40, 41
local WINHL = { NormalFloat = "Pmenu", FloatBorder = "PmenuBorder", CursorLine = "PmenuSel" }
local mbuf, dbuf = P.buf.create(), P.buf.create()
P.win.open(mbuf, { name = MENU, float = { relative = "screen", row = 0, col = 0, width = 10, height = 3, zindex = ZM }, border = "single",
  winhl = WINHL, focusable = false, cursor = "plugin", cursorline = false })
P.win.open(dbuf, { name = DOCS, float = { relative = "screen", row = 0, col = 0, width = 10, height = 3, zindex = ZD }, border = "single",
  padding = { 0, 1 }, winhl = WINHL, focusable = false, cursor = "none" })
P.win.hide(MENU, true)
P.win.hide(DOCS, true)
local hidden = { [MENU] = true, [DOCS] = true }

local function show(name, on)
  if hidden[name] == on then
    P.win.hide(name, not on)
    hidden[name] = not on
  end
end

-- 글자 목록 (UTF-8)
local function chars(s)
  local t = {}
  for _, c in utf8.codes(s) do t[#t + 1] = utf8.char(c) end
  return t
end

-- 앞을 줄여 폭에 맞춘다 (`…` + 끝): 파일 경로·폴더 제목
local function truncate_left(s, width)
  if W(s) <= width then return s end
  local cs = chars(s)
  local out, w = {}, 1
  for i = #cs, 1, -1 do
    local cw = W(cs[i])
    if w + cw > width then break end
    table.insert(out, 1, cs[i])
    w = w + cw
  end
  return "…" .. table.concat(out)
end
M.truncate_left = truncate_left

-- 첫 줄
local function first_line(s)
  return (s or ""):match("^[^\n]*") or ""
end

-- 슬래시 명령 줄의 설명 칸: 설명 첫 줄, porchr가 맡는 명령이면 끝에 `(porchr)`
local function slash_desc(e)
  local d = first_line(e.desc)
  if not e.porchr then return d end
  if d == "" then return TEXT.porchr_tag end
  return d .. " " .. TEXT.porchr_tag
end

-- 테두리 한 줄 위의 글 (ratatui 블록 제목처럼: 오른쪽 글을 먼저, 왼쪽 글이 그 위에). 폭만큼의 테두리 줄로 만든다
local function border_titles(width, left, right)
  local cells = {}
  for i = 1, width do cells[i] = "─" end
  local function put(text, from)
    local x = from
    for _, c in ipairs(chars(text)) do
      local cw = W(c)
      if x + cw - 1 > width then break end
      cells[x] = c
      for k = 1, cw - 1 do cells[x + k] = "" end
      x = x + cw
    end
  end
  if right and right ~= "" then put(right, math.max(width - W(right), 0) + 1) end
  if left and left ~= "" then put(left, 1) end
  return table.concat(cells)
end
M.border_titles = border_titles

-- 메뉴 자리·크기·줄 (엔진이 그리던 것과 같은 셈). 그릴 수 없으면 nil
function M.menu_layout(c, screen)
  local a = { x = 0, y = 0, width = screen.width, height = screen.height }
  local anchor = c.anchor
  if not anchor or a.width < 20 or a.height < 6 then return nil end
  local items = c.items or {}
  local max_inner = math.min(math.max(a.width - 4, 0), 90)
  local function alias(e) return e.via_alias and (" (" .. e.via_alias .. ")") or "" end
  local mark = c.kind == "slash" and "/" or (c.kind == "file" and "@" or "")
  local label_max = c.kind == "file" and math.max(math.max(max_inner - 3, 0), 8) or 32
  local label_w = 1
  if #items > 0 then
    label_w = 0
    for _, e in ipairs(items) do label_w = math.max(label_w, W(e.label) + W(alias(e)) + #mark) end
  end
  label_w = math.min(label_w, label_max)
  local hint_w, extra_w = 0, 0
  if c.kind == "slash" then
    local desc_w = 0
    for _, e in ipairs(items) do
      if e.hint then hint_w = math.max(hint_w, W(e.hint)) end
      desc_w = math.max(desc_w, W(slash_desc(e)))
    end
    hint_w = math.min(hint_w, 22)
    local used = 1 + label_w + (hint_w > 0 and (2 + hint_w) or 0) + 2 + 1
    extra_w = math.min(desc_w, math.max(max_inner - used, 0), 48)
  elseif c.kind == "word" then
    for _, s in ipairs(TEXT.sources) do extra_w = math.max(extra_w, W(s)) end
  end
  local dir_title = nil
  if c.dir and c.kind == "file" then
    local rest = W(string.format(TEXT.dir, ""))
    dir_title = string.format(TEXT.dir, truncate_left(c.dir, math.max(math.max(max_inner - rest, 0), 4)))
  end
  local title_w = dir_title and math.min(W(dir_title), max_inner) or 0
  local inner = 1 + label_w + (hint_w > 0 and (2 + hint_w) or 0) + (extra_w > 0 and (2 + extra_w) or 0) + 1
  inner = math.max(math.min(inner, max_inner), 8, title_w)
  local rows = math.min(#items, c.max_rows, math.max(a.height - 2, 0))
  -- 보이는 첫 줄 (0부터): 고른 줄이 보이게
  local top = c.top - 1
  if c.selected and c.selected - 1 >= top + rows then top = c.selected - rows end
  local w, h = inner + 2, rows + 2
  local anchor_x = math.max(anchor.col - c.keyword_width, 0)
  local x = math.min(math.max(math.max(anchor_x - 2, 0), a.x), math.max(a.x + a.width - w, 0))
  -- 커서가 입력창 첫 글 줄이면 입력창 틀(제목) 위에, 아니면 커서 줄 바로 위 줄들을 덮는다
  local bottom = anchor.first_row and anchor.input.row or anchor.row
  local y
  if bottom >= a.y + h then y = bottom - h else y = math.min(anchor.row + 1, math.max(a.y + a.height - h, 0)) end
  local lines = {}
  for i = top, top + rows - 1 do
    local e = items[i + 1]
    if not e then break end
    local line = { { " " } }
    local used = 1
    if mark ~= "" then
      line[#line + 1] = { mark }
      used = used + #mark
    end
    local matched = {}
    for _, m in ipairs(e.matched or {}) do matched[m] = true end
    local room = label_w - #mark
    local cs = chars(e.label)
    local from = nil
    if c.kind == "file" and W(e.label) > room and room > 1 then
      -- 앞을 줄인다 (파일 이름이 보이게)
      local wd = 1
      from = #cs
      while from > 0 and wd + W(cs[from]) <= room do
        wd = wd + W(cs[from])
        from = from - 1
      end
      line[#line + 1] = { "…" }
      used = used + 1
      for j = from + 1, #cs do
        line[#line + 1] = { cs[j], matched[j] and "PmenuMatch" or nil }
        used = used + W(cs[j])
      end
    else
      for j, ch in ipairs(cs) do
        line[#line + 1] = { ch, matched[j] and "PmenuMatch" or nil }
        used = used + W(ch)
      end
    end
    local al = alias(e)
    if al ~= "" then
      line[#line + 1] = { al, "PmenuExtra" }
      used = used + W(al)
    end
    local function pad(to)
      if used < to then
        line[#line + 1] = { string.rep(" ", to - used) }
        used = to
      end
    end
    local extra = ""
    if c.kind == "slash" then extra = slash_desc(e) elseif c.kind == "word" then extra = e.source_label or "" end
    if hint_w > 0 then
      pad(1 + label_w + 2)
      local hint = truncate(e.hint or "", hint_w)
      used = used + W(hint)
      line[#line + 1] = { hint, "PmenuExtra" }
    end
    if extra_w > 0 and inner > used + 2 then
      local col = 1 + label_w + (hint_w > 0 and (2 + hint_w) or 0) + 2
      pad(math.min(col, inner))
      local t = truncate(extra, math.max(inner - (used + 1), 0))
      used = used + W(t)
      line[#line + 1] = { t, "PmenuExtra" }
    end
    pad(inner)
    lines[#lines + 1] = line
  end
  local count
  if c.selected then count = string.format(" %d/%d ", c.selected, #items) else count = string.format(" %d ", #items) end
  local skills = nil
  if c.mid and #items > 0 then
    local all = true
    for _, e in ipairs(items) do
      if not e.skill then all = false end
    end
    if all then skills = TEXT.skills end
  end
  return {
    row = y, col = x, width = w, height = h, lines = lines, top = top,
    title = dir_title, footer = border_titles(inner, skills, count),
  }
end

-- 설명 창 자리·크기·줄 (메뉴 옆). 그릴 수 없으면 nil
function M.docs_layout(e, scroll, menu, screen)
  local a = { x = 0, y = 0, width = screen.width, height = screen.height }
  local room_right = math.max(a.x + a.width - (menu.col + menu.width + 1), 0)
  local room_left = math.max(menu.col - (a.x + 1), 0)
  local w = math.min(50, math.max(a.width - 2, 0))
  local x
  if room_right >= 26 then
    x, w = menu.col + menu.width + 1, math.min(w, room_right)
  elseif room_left >= 26 then
    w = math.min(w, room_left)
    x = menu.col - 1 - w
  else
    x, w = menu.col, math.min(w, a.x + a.width - menu.col)
  end
  local inner = math.max(w - 4, 8)
  local text = {}
  local desc = (e.desc == nil or e.desc == "") and TEXT.no_desc or e.desc
  -- 줄마다 (마지막 줄바꿈 뒤 빈 줄은 줄로 치지 않고 줄 끝 \r은 뺀다: 엔진의 lines()와 같다)
  if desc:sub(-1) ~= "\n" then desc = desc .. "\n" end
  for l in desc:gmatch("([^\n]*)\n") do
    l = l:gsub("\r$", "")
    for _, t in ipairs(P.str.wrap(l, inner)) do text[#text + 1] = { { t } } end
  end
  local function extra(s)
    for _, t in ipairs(P.str.wrap(s, inner)) do text[#text + 1] = { { t, "PmenuExtra" } } end
  end
  if e.hint then
    text[#text + 1] = { { "" } }
    extra(string.format(TEXT.args, e.hint))
  end
  if e.aliases and #e.aliases > 0 then extra(string.format(TEXT.aliases, table.concat(e.aliases, ", "))) end
  if e.porchr then
    text[#text + 1] = { { "" } }
    extra(TEXT.porchr_note)
  end
  local max_h = math.min(14, math.max(a.height - 2, 0))
  local body_h = math.max(math.min(#text, math.max(max_h - 2, 0)), 1)
  scroll = math.min(scroll, math.max(#text - body_h, 0))
  local h = body_h + 2
  local y
  if room_right >= 26 or room_left >= 26 then
    y = math.max(math.max(menu.row + menu.height - h, 0), a.y)
  elseif menu.row >= a.y + h then
    y = menu.row - h
  else
    return nil
  end
  local shown = {}
  for i = scroll + 1, math.min(scroll + body_h, #text) do shown[#shown + 1] = text[i] end
  local more = #text > body_h and string.format(" %d/%d ", scroll + body_h, #text) or ""
  return { row = y, col = x, width = w, height = h, lines = shown, title = " /" .. e.label .. " ", footer = more }
end

local function hide_all()
  show(MENU, false)
  show(DOCS, false)
end

local function draw()
  local c = P.completion()
  if not c then return hide_all() end
  local screen = (P.state() or {}).screen or { width = 0, height = 0 }
  local m = M.menu_layout(c, screen)
  if not m then return hide_all() end
  P.buf.set_lines(mbuf, m.lines)
  -- 고른 줄은 창 커서 줄 (PmenuSel, 줄 끝까지)
  local sel = c.selected and (c.selected - 1 - m.top) or nil
  P.win.set_config(MENU, {
    float = { relative = "screen", row = m.row, col = m.col, width = m.width, height = m.height, zindex = ZM },
    title = m.title and { { m.title } } or {},
    footer = { { m.footer } },
    footer_pos = "left",
    cursorline = sel ~= nil,
  })
  if sel then P.win.set_cursor(MENU, sel) end
  show(MENU, true)
  local e = c.docs and c.selected and c.items[c.selected] or nil
  local d = e and M.docs_layout(e, c.docs.scroll, m, screen) or nil
  if d then
    P.buf.set_lines(dbuf, d.lines)
    P.win.set_config(DOCS, {
      float = { relative = "screen", row = d.row, col = d.col, width = d.width, height = d.height, zindex = ZD },
      title = { { d.title } },
      footer = d.footer ~= "" and { { d.footer } } or {},
      footer_pos = "right",
    })
    show(DOCS, true)
  else
    show(DOCS, false)
  end
  -- 맡기는 다 그린 뒤에 (그리다 오류가 나면 맡지 않아 엔진 최소판이 뜬다)
  P.completion.claim(c.rev, MENU)
end

-- 그리다 오류가 나면 메뉴·설명 창을 둘 다 숨기고 오류를 그대로 낸다 (엔진은 맡지 않은 메뉴를 최소판으로 그린다: 옛 설명 창이 남지 않게)
local function render()
  local ok, err = pcall(draw)
  if not ok then
    pcall(hide_all)
    error(err, 0)
  end
end
M.render = render

P.on_ui("completion", render)
P.on_ui("resize", render)

return M
