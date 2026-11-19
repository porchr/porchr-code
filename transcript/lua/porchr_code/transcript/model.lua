-- porchr-code transcript의 글 규칙: 턴 끝 줄 (Claude Code 2.1.326 터미널의 턴 끝 줄 `✻ Worked for 30s · done 3:10 AM` 모양).
-- 설정 lang과 상관없이 영어 하나다 (ADR-0028 "추가 (2026-11-18)": 진행 줄과 같다). 받은 값(까닭·오류 수·시간)은 고치지 않고 표현만 정한다
local M = {}

-- 턴 끝 줄 맨 앞 글리프 (아이콘 세트와 상관없이 이것, Claude Code와 같다)
M.GLYPH = "✻"

-- 걸린 시간 (Claude Code formatDuration): 30s, 1m 5s, 1h 2m 3s, 1d 2h 3m. 초는 반올림 (statusline model.lua의 duration과 같은 셈)
function M.duration(ms)
  local d = ms // 86400000
  local h = ms % 86400000 // 3600000
  local m = ms % 3600000 // 60000
  local s = (ms % 60000 + 500) // 1000
  if s == 60 then s = 0; m = m + 1 end
  if m == 60 then m = 0; h = h + 1 end
  if h == 24 then h = 0; d = d + 1 end
  if d > 0 then return string.format("%dd %dh %dm", d, h, m) end
  if h > 0 then return string.format("%dh %dm %ds", h, m, s) end
  if m > 0 then return string.format("%dm %ds", m, s) end
  return string.format("%ds", s)
end

local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

-- 시각 (Claude Code처럼 12시간제 `3:10 AM`, 이 컴퓨터 시간대). 오늘(`day` = "YYYY-MM-DD", 엔진이 준 오늘)이 아니면 앞에 날짜 `Nov 17 3:10 AM`
function M.clock(ms, day)
  local t = os.date("*t", ms // 1000)
  local h12 = t.hour % 12
  if h12 == 0 then h12 = 12 end
  local hm = string.format("%d:%02d %s", h12, t.min, t.hour < 12 and "AM" or "PM")
  if string.format("%04d-%02d-%02d", t.year, t.month, t.day) == day then
    return hm
  end
  return string.format("%s %d %s", MONTHS[t.month], t.day, hm)
end

-- 턴 끝 줄 한 줄. c = 꾸미기 고리 turn_end의 ctx: stop_reason, is_error, errors(수), took_ms(턴 시작부터 끝까지), at_ms(끝난 때), day.
-- 모르는 칸은 뺀다. 오류 글이 있으면 ` · errors 2` (펴면 글 전부: 엔진이 그린다)
function M.turn_end(c)
  local r = c.stop_reason or "?"
  -- 코어가 다시 떠서 닫은 턴은 새 코어가 뜰 때 끝난다: 그 사이 코어가 꺼져 있던 시간은 일한 시간이 아니라 걸린 시간을 뺀다
  local took = (c.took_ms and r ~= "core_restarted") and M.duration(c.took_ms) or nil
  local at = c.at_ms and M.clock(c.at_ms, c.day) or nil
  local head, after
  if r == "end_turn" and not c.is_error then
    head, after = "Worked", false
  elseif r == "cancelled" then
    head, after = "Interrupted", true
  elseif r == "process_exited" then
    head, after = "The agent process exited", true
  elseif r == "core_restarted" then
    head, after = "The porchr core restarted", true
  elseif c.is_error then
    head, after = "Ended with an error (" .. r .. ")", true
  else
    head, after = "Ended (" .. r .. ")", true
  end
  local out = M.GLYPH .. " " .. head
  if took then out = out .. (after and " after " or " for ") .. took end
  if at then out = out .. (after and " · " or " · done ") .. at end
  if (c.errors or 0) > 0 then out = out .. " · errors " .. c.errors end
  return out
end

return M
