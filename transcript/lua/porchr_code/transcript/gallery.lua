-- porchr-code transcript: 질문 그림 갤러리 (플러그인 API 3, cocozzang/porchr#35).
-- 엔진은 질문 밑 그림 줄(`[Image #2] 8×4 png`)을 누르거나 그 줄에서 Enter면 (블록 단위로 옮기는 조작은 그림이 붙은 질문 블록에서 Enter면 첫 그림)
-- 화면 플러그인 동작 image.view{ seq, session, index, images }를 부른다. 이 플러그인은 그 질문의 그림을 떠 있는 창에 하나씩 크게 보인다 (index째부터).
--
-- - 창: 화면 가운데, 화면의 90%, 둥근 테두리. 제목 `[Image #2] 8×4 png · 2/3`, 바닥에 키 안내. 그림은 창 글 칸에 비율 그대로 (fit = "contain").
--   파일이 없거나 읽지 못하면 그 말과 경로를 글로
-- - 키 (조작 모양과 상관없이, 이 창에서만): ←/→ 앞·다음 그림 (끝에서는 그대로), Esc·Ctrl+O·q 닫기 (고르기 창 같은 다른 떠 있는 창과 같다).
--   porchr-nvim 조작(porchr.style() == "nvim")이면 h/l도 (한글 상태의 ㅗ/ㅣ도)
-- - 마우스로 창 밖을 눌러 포커스가 나가거나 보는 세션이 바뀌면 닫는다
-- - 그림을 그리지 않는 곳(porchr.image.support().mode = "none": 그리지 못하는 터미널, 설정 images = "never")이면 창 대신 그 질문의 그림 파일 경로를 알린다
-- - 보는 그림 하나만 읽어 둔다 (넘기거나 닫으면 놓는다)
local P = porchr
local M = {}

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local NVIM = P.style() == "nvim"

local TEXT = {
  hint_many = NVIM and L("←/→ h/l 넘기기 · Esc 닫기", "←/→ h/l browse · Esc close") or L("←/→ 넘기기 · Esc 닫기", "←/→ browse · Esc close"),
  hint_one = L("Esc 닫기", "Esc close"),
  missing = L("파일 없음 · ", "File not found · "),
  unreadable = L("그림을 읽지 못했다: ", "Couldn't read the image: "),
  missing_mark = L(" · 파일 없음", " · file not found"),
  -- 터미널이 그리지 못하거나 설정 `[ui] images = "never"`로 끈 때 (둘을 가르지 않는다)
  paths = L("여기서는 그림을 그리지 않는다. 그림 파일:", "Images aren't drawn here. Image files:"),
  no_args = L("그림 갤러리는 질문 밑 그림 줄이나 그림 상자를 누르거나 그 줄에서 Enter로 연다", "The image gallery opens from an image line under a prompt or its image box (click it, or press Enter on the line)"),
  key_prev = L("갤러리: 앞 그림", "Gallery: previous image"),
  key_next = L("갤러리: 다음 그림", "Gallery: next image"),
  key_close = L("갤러리 닫기", "Close the gallery"),
  desc = L("질문 그림 갤러리", "Prompt image gallery"),
}

M.NAME = "image_gallery"
-- 보통 떠 있는 창(50) 위, which-key(150)·알림(200) 밑 (고르기 창과 같은 층)
local Z = 100
local buf = P.buf.create()
-- { images, index, session, img = 그림 번호, place = 놓기 번호 } (열려 있을 때만)
local cur = nil

-- `image/png` → `png` (엔진의 그림 줄과 같은 말)
local function kind(mime)
  if type(mime) ~= "string" then return "?" end
  return (mime:gsub("^image/", ""))
end

-- 그림 하나의 설명: 엔진의 그림 줄과 같은 `[Image #2] 8×4 png` (파일이 없으면 `· 파일 없음`)
function M.label(im)
  local size = (im.width and im.height) and string.format("%d×%d ", im.width, im.height) or ""
  local s = string.format("[%s] %s%s", im.name or "?", size, kind(im.mime))
  if im.missing then s = s .. TEXT.missing_mark end
  return s
end

-- 창 제목: `[Image #2] 8×4 png · 2/3`
function M.title(images, i)
  return string.format("%s · %d/%d", M.label(images[i]), i, #images)
end

-- 열려 있으면 { index, count, title }, 아니면 nil (시험용)
function M.current()
  if not cur then return nil end
  return { index = cur.index, count = #cur.images, title = M.title(cur.images, cur.index), img = cur.img, place = cur.place }
end

local function drop_image()
  if cur and cur.img then P.image.unload(cur.img) end
  if cur then cur.img, cur.place = nil, nil end
end

-- 지금 그림을 창에 놓는다 (못 읽으면 글로)
local function show()
  drop_image()
  local im = cur.images[cur.index]
  local path = im.path or im.uri or "?"
  local lines = {}
  if im.missing or not im.path then
    lines = { "", "  " .. TEXT.missing .. path }
  else
    local img, why = P.image.load(im.path)
    if img then
      cur.img = img
      cur.place = P.image.place(img, { win = M.NAME, fit = "contain" })
    else
      lines = { "", "  " .. TEXT.unreadable .. tostring(why or path) }
    end
  end
  P.buf.set_lines(buf, lines)
  local hint = #cur.images > 1 and TEXT.hint_many or TEXT.hint_one
  P.win.set_config(M.NAME, {
    title = { { " " .. M.title(cur.images, cur.index) .. " " } },
    footer = { { " " .. hint .. " ", "FloatHint" } },
  })
end

function M.close()
  if not cur then return end
  drop_image()
  cur = nil
  if P.win.get(M.NAME) then P.win.close(M.NAME) end
end

-- 앞·다음 그림 (끝에서는 그대로)
function M.step(d)
  if not cur then return end
  local i = math.max(1, math.min(#cur.images, cur.index + d))
  if i == cur.index then return end
  cur.index = i
  show()
end

-- 그림을 그리지 않는 곳: 그 질문의 그림 파일 경로를 알린다. 알림 창은 몇 줄만 보이니 같은 폴더면 폴더 한 번과 파일 이름을 한 줄에
-- (질문 그림은 보통 세션 폴더 images/에 있다)
function M.paths_text(images)
  local function path(im) return im.path or im.uri or "?" end
  local dir
  for _, im in ipairs(images) do
    local d = path(im):match("^(.*/)[^/]*$") or ""
    if dir == nil then dir = d elseif dir ~= d then dir = false end
  end
  local lines = { TEXT.paths }
  if dir and dir ~= "" then
    lines[#lines + 1] = dir
    local names = {}
    for _, im in ipairs(images) do
      names[#names + 1] = string.format("[%s] %s%s", im.name or "?", path(im):sub(#dir + 1), im.missing and TEXT.missing_mark or "")
    end
    lines[#lines + 1] = table.concat(names, " · ")
  else
    for _, im in ipairs(images) do
      lines[#lines + 1] = string.format("[%s] %s%s", im.name or "?", path(im), im.missing and TEXT.missing_mark or "")
    end
  end
  return table.concat(lines, "\n")
end

local function notify_paths(images)
  P.notify(M.paths_text(images))
end

-- 갤러리를 연다. args = { seq, session, index (1부터), images = { { name, uri, path, mime, width, height, missing } } }
function M.open(args)
  local images = type(args) == "table" and args.images
  if type(images) ~= "table" or #images == 0 then
    P.notify(TEXT.no_args)
    return
  end
  if P.image.support().mode == "none" then
    notify_paths(images)
    return
  end
  local index = math.max(1, math.min(#images, math.floor(tonumber(args.index) or 1)))
  M.close()
  cur = { images = images, index = index, session = args.session }
  P.win.open(buf, {
    name = M.NAME,
    float = { relative = "screen", anchor = "center", width = "90%", height = "90%", zindex = Z },
    border = "rounded",
    title_pos = "center",
    footer_pos = "center",
    cursor = "none",
    enter = true,
    modal = true,
  })
  show()
  -- 포커스를 받지 못한 채 떠 있지 않게: 다음 고리에도 포커스가 이 창에 없으면 닫는다 (고르기 창과 같다)
  local c = cur
  P.timer.start(0, function()
    if cur == c and (P.state() or {}).focus ~= M.NAME then M.close() end
  end)
end

P.action.register("image.view", function(ctx) M.open(ctx.args) end, { desc = TEXT.desc, count = false })

local function key(lhs, f, desc)
  P.keymap.set("normal", lhs, function()
    if not cur then return false end
    f()
  end, { win = M.NAME, hidden = true, desc = desc })
end
key("<Left>", function() M.step(-1) end, TEXT.key_prev)
key("<Right>", function() M.step(1) end, TEXT.key_next)
if NVIM then
  for _, k in ipairs({ "h", "ㅗ" }) do key(k, function() M.step(-1) end, TEXT.key_prev) end
  for _, k in ipairs({ "l", "ㅣ" }) do key(k, function() M.step(1) end, TEXT.key_next) end
end
for _, k in ipairs({ "<Esc>", "<C-o>", "q", "ㅂ" }) do key(k, M.close, TEXT.key_close) end

-- 포커스가 나가면(마우스로 창 밖을 눌렀다) 닫는다. 보는 세션이 바뀌어도 닫는다 (그 질문은 앞 세션 것)
P.on_ui("focus", function()
  if cur and (P.state() or {}).focus ~= M.NAME then M.close() end
end)
P.on_ui("session", function() M.close() end)

return M
