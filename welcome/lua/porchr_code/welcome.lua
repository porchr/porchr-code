-- porchr-code welcome: 세션이 없는 탭(porchr-ui를 세션 없이 켰을 때, 목록의 마지막 세션을 뺐을 때, 마지막 window를 닫았을 때)의
-- welcome window에 짧은 사용 안내를 그린다 (대화 창 꾸미기 고리 "welcome", 플러그인 API 3). 엔진이 줄 묶음을 가운데에 놓는다.
-- 첫 글 안내(보내면 porchr-ui를 띄운 폴더에 새 세션)와 지금 조작 플러그인에 묶인 주요 키 (porchr.keymap.lookup: 묶인 것만 보인다)
local P = porchr
local W = P.str.width

local ko = type(P.lang) == "function" and P.lang() == "ko"
local function L(ko_text, en_text)
  if ko then return ko_text end
  return en_text
end

local M = {}

M.TEXT = {
  title = "porchr",
  send = L("글을 보내면 %s에 새 세션을 연다", "Send a message to start a new session in %s"),
}

-- 보일 키 (동작, 설명): 이 차례로, 묶인 것만
M.KEYS = {
  { "session.new", L("새 세션", "New session") },
  { "session.pick", L("세션 고르기", "Pick a session") },
  { "tree.toggle", L("세션 트리", "Session tree") },
  { "canvas.pick", L("canvas 열기", "Open a canvas") },
  { "window.vsplit", L("오른쪽으로 나누기", "Split right") },
  { "tab.new", L("새 탭", "New tab") },
  { "keymap.list", L("모든 키", "All keys") },
  { "quit", L("나가기", "Quit") },
}

local function home_short(path)
  local home = os.getenv("HOME")
  if home and home ~= "" and path:sub(1, #home) == home and (#path == #home or path:sub(#home + 1, #home + 1) == "/") then
    return "~" .. path:sub(#home + 1)
  end
  return path
end

-- leader 키의 보이는 이름 (porchr.opt.leader, 기본 빈칸 = Space): welcome은 처음 쓰는 사람이 보니 `<leader>`를 풀어 보인다
function M.leader_name(leader)
  if leader == nil or leader == " " then return "Space" end
  local n = P.keymap.normalize(leader)
  return (n:gsub("^<(.+)>$", "%1"))
end

-- welcome 줄들 (조각 목록의 목록). lookup(동작) → 키 이름이나 nil (`<leader>`는 leader 이름으로)
function M.lines(launch_cwd, lookup, leader)
  local out = {
    { { M.TEXT.title, "Info" } },
    "",
    { { string.format(M.TEXT.send, home_short(launch_cwd or "")), "Dim" } },
    "",
  }
  local rows = {}
  local width = 0
  for _, k in ipairs(M.KEYS) do
    local key = lookup(k[1])
    if key then
      key = key:gsub("<leader>", (leader or "Space") .. " ")
      rows[#rows + 1] = { k[2], key }
      width = math.max(width, W(k[2]))
    end
  end
  for _, r in ipairs(rows) do
    out[#out + 1] = { { r[1] .. string.rep(" ", width - W(r[1]) + 3), "Dim" }, { r[2], "Info" } }
  end
  return out
end

P.transcript.decorate("welcome", function(ctx)
  return M.lines(ctx.launch_cwd, P.keymap.lookup, M.leader_name(P.opt.leader))
end)

return M
