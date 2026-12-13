-- porchr-code의 기본 배치. 왼쪽 세션 트리(좁으면 떠 있는 창) | 가운데 칸. 가운데 칸은 위에서 아래로 [buffer 줄 / 대화 칸(위 여백, 대화 창, 진행 줄) / 사이 줄 / 답 창 / 입력창 + 작업 줄 + 머리줄(화면의
-- 50%까지) / 바닥 줄]. 아래 것이 먼저 자리를 잡고 대화 창이 남은 칸을 갖는다. 대화 칸 위 여백(porchr.opt.transcript_padding_top)은 buffer 줄이
-- 없을 때만 (buffer 줄이 보이면 그 구분선 바로 아래부터). 대화 창 자리(transcript)는 엔진이 window 나눔으로 푼다
-- (session buffer·canvas buffer를 보이는 window들, porchr#46). buffer 줄은 이 탭의 buffer가 둘 이상이거나 탭이 둘 이상일 때만 (bufferline
-- 플러그인, 그 아래 구분선까지 두 줄).
-- 창 이름: 엔진 창 transcript·input, 답 창 permission (이 묶음의 ask 플러그인, 없으면 엔진의 최소판 답 고르기), 진행 줄 progress·작업 줄 tasks·머리줄 header·바닥 안내 줄 footer
-- (이 묶음의 statusline 플러그인), 세션 트리 tree (이 묶음의 tree 플러그인), buffer 줄 bufferline (bufferline 플러그인). 배치 함수는 화면 크기가 바뀔 때, 창이 열리고 닫힐 때, porchr.layout.refresh() 때만 다시 불린다
local M = {}

-- 세션 트리를 옆에 붙일 수 있는 가장 좁은 화면 폭. 더 좁으면 트리는 왼쪽에 떠 있는 창 (트리에 있을 때만 보인다)
M.side_min_width = 100
local function clamp(v, lo, hi, def)
  v = tonumber(v) or def
  return math.max(lo, math.min(hi, math.floor(v)))
end

-- 트리 폭: 트리 플러그인이 정한다 (넓게 보기 tree.toggle_width). 트리 플러그인이 없으면 porchr.opt.tree_width
local function tree_width(screen)
  local ok, tree = pcall(require, "porchr_code.tree")
  if ok and type(tree) == "table" and tree.width then
    return tree.width(screen.width)
  end
  return clamp(porchr.opt.tree_width, 16, 80, 32)
end

-- 트리가 떠 있는 창인가 (화면이 좁을 때). 트리 플러그인이 나갈 때 닫을지 정하는 데 쓴다
function M.tree_floating(width)
  return width < M.side_min_width
end

function M.layout(screen)
  local o = porchr.opt
  local W = screen.width
  local tree_float = M.tree_floating(W)
  local tw = tree_width(screen)
  -- 붙은 트리는 가운데 칸 40칸을 남긴다 (트리 폭 옵션이 아주 클 때. 떠 있으면 제 폭)
  local tree_w = tree_float and tw or math.min(tw, math.max(W - 40, 0))
  local pad = clamp(o.transcript_padding_top, 0, 3, 1)
  -- buffer 줄이 보이면 위 여백 없이 그 아래 구분선 바로 아래부터 window (여백은 buffer 줄이 없을 때만)
  if porchr.win.get("bufferline") then pad = 0 end
  return { dir = "row",
    { win = "tree", size = tree_w, min = 16, float_if = tree_float },
    { dir = "col", min = 40,
      -- buffer 줄과 그 아래 구분선 (buffer나 탭이 둘 이상일 때만 열린다)
      { win = "bufferline", size = 2 },
      -- 대화 칸: 위 여백은 대화 창 3줄과 진행 줄 자리 1줄을 늘 남기고 준다 (진행 줄이 숨어도 센다)
      { dir = "col", min = 3, pad_top = pad,
        { win = "transcript", min = 3 },
        -- 진행 줄 위 빈 줄 (대화 칸이 아주 낮으면 없다)
        { gap = 1, when_min = 3, when_shown = "progress" },
        { win = "progress", size = 1 },
      },
      -- 대화 창과 아래 창(답 창·입력창) 사이 한 줄 (대화 창이 아주 낮아지면 없다)
      { gap = 1, when_min = 6, when_shown = { "permission", "input" } },
      -- 답 창: 내용만큼, 화면의 60%까지 (낮은 화면에서도 8줄까지는)
      { win = "permission", size = "content", max = { "60%", 8 } },
      -- 입력창 + 작업 줄 + 머리줄은 화면의 50%까지 (입력창이 스크롤한다)
      { dir = "col", size = "content", max = "50%",
        { win = "input", size = "content", min = 3 },
        { win = "tasks", size = "content" },
        { win = "header", size = 1 },
      },
      { win = "footer", size = 1 },
    },
  }
end

return M
