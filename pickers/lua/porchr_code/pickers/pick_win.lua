-- porchr-code pickers: 거르는 줄이 위에 있는 떠 있는 고르기 창 하나 (세션 고르기·세션 찾기가 쓴다, 플러그인 API 3)
-- 키는 옮기기 전 엔진 고르기 창 그대로다: Esc·Ctrl+O 닫기, Enter 고르기, ↑↓·Ctrl+P/N 한 줄, Ctrl+D/U 반 화면(그린 목록 높이의 절반),
-- Home·End 맨 위·아래, BS·Alt+BS 한 글자·Ctrl+W 낱말·Ctrl+C 모두 지우기(지울 것이 없어도 커서는 맨 위로), 거르는 글은 늘 끝에 쓴다.
--
-- pick_win.new(spec) → 창: spec = { name, prefix(거르는 줄 머리 글), ellipsis(넘쳐 앞을 자르면 …), text(키 설명 글 표), count() → 줄 수,
--   render(w)(줄·자리를 그린다),
--   choose(w)(Enter), cancel(w)(Esc·Ctrl+O·포커스가 나갔다·보는 세션이 바뀌었다: 창은 닫혔다), on_change(w)(거르는 글이 바뀌었다),
--   home(w) → 커서 번호(거르는 글이 바뀌었거나 지울 것이 없을 때 커서가 가는 줄, 없으면 맨 위),
--   on_paste(글) → 글(붙여 넣은 글을 넣기 전에 다듬는다: 엔진 글 받는 줄의 on_paste), keys = { [키] = fn(w) }(창 안 키를 더한다. false를
--   돌려주면 그 키는 거르는 글로), browse(거르기 줄이 없을 때 j k gg G로 움직이고 q로 닫는다: select.lua의 filter = false와 같은 키) }
-- 창: w.cursor(0부터)·w.top·w.shown(그린 목록 높이)·w.hold(마우스로 줄을 누른 뒤 키를 누르기 전까지 true)·w:open(text?, keep?)(keep이면 커서·맨 위 줄 그대로)·w:close()·w:is_open()·w:text()·
--   w.last_text(닫을 때의 거르는 글)·w:set_text(t)·w:render()·w.filter(거르기 줄이 있나, 기본 true: 열기 전에 정한다)·w:set_filter(on)
--   (열린 채로 거르기 줄을 켜고 끈다. 끄면 거르는 글은 지운다)
local P = porchr
local C = require("porchr_code.pickers.common")

local M = {}

-- 보통 떠 있는 창(50) 위, which-key(150)·맨 위 층(200) 밑 (select.lua와 같다)
M.Z = 100

function M.new(spec)
  local w = { cursor = 0, top = 0, shown = 0, name = spec.name, buf = P.buf.create(), opened = false, filter = true }
  local T = spec.text
  local click

  function w:is_open() return self.opened end
  function w:text()
    if not self.filter then return "" end
    return P.win.get_prompt(self.name) or ""
  end
  function w:render() if self.opened then spec.render(self) end end

  function w:close()
    if not self.opened then return end
    self.last_text = self:text()
    self.opened = false
    if P.win.get(self.name) then P.win.close(self.name) end
  end

  local function cancel()
    if not w.opened then return end
    w:close()
    if spec.cancel then spec.cancel(w) end
  end

  function w:set_text(t)
    P.win.set_prompt(self.name, t)
    self.cursor, self.top = 0, 0
  end

  -- 거르는 글이 바뀌었거나 지울 것이 없을 때: 커서는 spec.home의 줄 (없으면 맨 위)
  local function home()
    w.cursor, w.top = (spec.home and spec.home(w)) or 0, 0
  end

  -- 거르기 줄 (글 받는 줄)
  local function prompt(text)
    return {
      text = text or "",
      prefix = { { spec.prefix, "PickerPrompt" } },
      ellipsis = spec.ellipsis,
      on_paste = spec.on_paste,
      on_change = function()
        w.hold = false
        home()
        if spec.on_change then spec.on_change(w) end
        w:render()
      end,
    }
  end

  function w:set_filter(on)
    on = on and true or false
    if self.filter == on then return end
    self.filter = on
    if self.opened then P.win.set_config(self.name, { prompt = on and prompt("") or false }) end
  end

  function w:open(text, keep)
    if self.opened then return self:render() end
    self.opened = true
    self.hold = false
    self.pending_g = nil
    if not keep then self.cursor, self.top = 0, 0 end
    P.win.open(self.buf, {
      name = self.name,
      float = { relative = "screen", row = 0, col = 0, width = 20, height = 6, zindex = M.Z },
      border = "single",
      padding = { 0, 1, 0, 1 },
      winhl = { FloatBorder = "ListBorder" },
      cursor = "none",
      enter = true,
      modal = true,
      on_click = function(ev) click(ev) end,
      prompt = self.filter and prompt(text) or nil,
    })
    self:render()
    -- 포커스를 받지 못한 채 떠 있지 않게: 다음 고리에도 포커스가 이 창에 없으면 그만둔다 (사용자 키가 아닌 길로 열려 답을 기다리는 답 창이
    -- 포커스를 지켰다: 그대로 두면 이 창에 친다고 본 키가 답 창으로 간다)
    local opened_as = self
    P.timer.start(0, function()
      if opened_as.opened and (P.state() or {}).focus ~= opened_as.name then cancel() end
    end)
  end

  local function step(d)
    local n = spec.count(w)
    if n > 0 then w.cursor = math.min(math.max(w.cursor + d, 0), n - 1) end
    w:render()
  end
  local function half()
    if w.shown == 0 then return 5 end
    return math.max(math.floor(w.shown / 2), 1)
  end

  -- 마우스: 왼쪽 단추로 누른 줄의 항목으로 커서, 두 번 누르면 고르기 (Enter와 같다), 바퀴는 커서를 옮긴다. 항목 줄은 그리는 쪽(render)이
  -- 줄 data에 { pick = 커서 번호 }를 단다. 끌기·떼기·다른 단추는 아무것도 하지 않는다
  function click(ev)
    if not w.opened then return end
    -- 바퀴: 보이는 줄만 그리는 창이라 커서를 그만큼 옮긴다 (엔진은 보이는 곳을 넘기지 못한다)
    if ev.kind == "wheel" then
      w.hold = false
      return step(ev.button == "down" and (ev.lines or 1) or -(ev.lines or 1))
    end
    if ev.button ~= "left" or ev.kind ~= "press" then return end
    local k = type(ev.data) == "table" and ev.data.pick
    if type(k) ~= "number" or k < 0 or k >= spec.count(w) then return end
    -- 누른 뒤에는 그리는 쪽이 맨 위 줄을 지킨다 (w.hold, 키를 누르면 풀린다)
    w.hold = true
    w.cursor = k
    w:render()
    if ev.clicks == 2 then spec.choose(w) end
  end

  -- 지우기: 지울 것이 없어도 커서는 맨 위로 (spec.home이 있으면 그 줄). 낱말은 글 받는 줄이 지운다 (on_change)
  local function erase(how)
    return function()
      if not w.filter then return true end
      local t = w:text()
      if t == "" then
        home()
        w:render()
        return true
      end
      if how == "word" then return false end
      w:set_text(how == "char" and C.drop_last(t) or "")
      home()
      if spec.on_change then spec.on_change(w) end
      w:render()
      return true
    end
  end

  -- 창 안 키: f(g)의 g는 바로 앞 키가 gg의 첫 g였나 (다른 키를 누르면 풀린다)
  local function key(lhs, f, desc)
    P.keymap.set("normal", lhs, function()
      if not w.opened then return false end
      w.hold = false
      local g = w.pending_g
      w.pending_g = nil
      return f(g)
    end, { win = w.name, hidden = true, desc = desc })
  end
  key("<Esc>", cancel, T.key_close)
  key("<C-o>", cancel, T.key_close)
  key("<CR>", function() spec.choose(w) end, T.key_choose)
  key("<Up>", function() step(-1) end, T.key_prev)
  key("<Down>", function() step(1) end, T.key_next)
  key("<C-p>", function() step(-1) end, T.key_prev)
  key("<C-n>", function() step(1) end, T.key_next)
  key("<C-d>", function() step(half()) end, T.key_half_down)
  key("<C-u>", function() step(-half()) end, T.key_half_up)
  key("<Home>", function() step(-math.huge) end, T.key_first)
  key("<End>", function() step(math.huge) end, T.key_last)
  -- 거르는 글은 늘 끝에 쓴다: 글 안 커서 옮기기는 하지 않는다 (꾸밈 키가 붙어도: 옮기기 전 엔진 고르기 창은 ←→를 모두 무시했다)
  for _, k in ipairs({ "<Left>", "<Right>", "<S-Left>", "<S-Right>", "<C-a>", "<C-e>" }) do key(k, function() end, T.key_none) end
  -- Home·End는 꾸밈 키가 붙어도 목록 맨 위·아래 (옮기기 전 엔진 고르기 창과 같다)
  for _, m in ipairs({ "S-", "C-", "M-", "C-S-", "M-S-", "C-M-", "C-M-S-" }) do
    key("<" .. m .. "Home>", function() step(-math.huge) end, T.key_first)
    key("<" .. m .. "End>", function() step(math.huge) end, T.key_last)
  end
  key("<BS>", erase("char"), T.key_erase)
  key("<M-BS>", erase("char"), T.key_erase)
  key("<C-w>", erase("word"), T.key_erase_word)
  key("<C-c>", erase("all"), T.key_erase_all)
  for k, f in pairs(spec.keys or {}) do key(k, function() return f(w) end, T.key_extra) end
  -- 거르기 줄이 없는 창: j k gg G로 움직이고 q로 닫는다 (두벌식 자모는 같은 자리 영문 키). 거르기 줄이 있으면 그 글자는 거르는 글
  if spec.browse then
    local function browse(f)
      return function(g)
        if w.filter then return false end
        f(g)
        return true
      end
    end
    for _, k in ipairs({ "j", "ㅓ" }) do key(k, browse(function() step(1) end), T.key_next) end
    for _, k in ipairs({ "k", "ㅏ" }) do key(k, browse(function() step(-1) end), T.key_prev) end
    key("G", browse(function() step(math.huge) end), T.key_last)
    for _, k in ipairs({ "g", "ㅎ" }) do
      key(k, browse(function(g)
        if g then return step(-math.huge) end
        w.pending_g = true
      end), T.key_gg)
    end
    for _, k in ipairs({ "q", "ㅂ" }) do key(k, browse(cancel), T.key_close) end
  end

  -- 포커스가 창을 나가면(마우스로 밖을 눌렀다) 그만둔다
  P.on_ui("focus", function()
    if w.opened and (P.state() or {}).focus ~= w.name then cancel() end
  end)
  -- 보는 세션이 바뀌면 그만둔다 (앞 세션에서 연 창의 일이 새 세션에 가지 않게. 옮기기 전 엔진 창도 세션을 바꾸면 닫혔다)
  P.on_ui("session", function() if w.opened then cancel() end end)
  P.on_ui("resize", function() w:render() end)
  return w
end

return M
