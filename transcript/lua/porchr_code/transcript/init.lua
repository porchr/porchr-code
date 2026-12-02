-- porchr-code transcript: 대화 창 꾸미기 고리(porchr.transcript.decorate)의 기본 모양 (플러그인 API 3). 대화 글은 엔진이 그리고,
-- 그 둘레의 꾸밈 넷(블록 머리표·접힌 줄 글·도구 요약 줄·턴 끝 줄)을 플러그인이 정한다.
--
-- 이 플러그인은 턴 끝 줄을 놓는다: Claude Code 터미널 모양 `✻ Worked for 30s · done 3:10 AM`(영어 하나, 글 규칙은 model.lua),
-- 이름표는 엔진이 가른 것(TurnEnd·TurnCancelled·TurnError). 이 플러그인을 끄면([ui] disable = ["porchr-code.transcript"])
-- 엔진의 최소 턴 끝 줄 `턴 끝 (end_turn) · 30초`(설정 lang을 따른다)로 그린다.
-- 블록 머리표·접힌 줄 글·도구 요약 줄은 엔진 기본 그대로 둔다: 엔진의 아이콘(theme 플러그인의 아이콘 세트)과 이름표(테마)로 그린다.
-- 바꾸려면 사용자 init.lua에서 같은 종류를 놓는다 (뒤가 이긴다)
-- 질문에 붙인 그림은 첫 그림을 사용자 블록 오른쪽 그림 상자로 놓고 (images.lua, 옵션 porchr.opt.prompt_images), 질문 밑 그림 줄을 누르거나
-- 그 줄에서 Enter면 그 질문의 그림을 갤러리 창에 크게 보인다 (gallery.lua, 엔진이 부르는 동작 image.view)
local P = porchr
local model = require("porchr_code.transcript.model")
local images = require("porchr_code.transcript.images")
local gallery = require("porchr_code.transcript.gallery")

local M = { model = model, images = images, gallery = gallery }

P.transcript.decorate("turn_end", function(ctx)
  return { { model.turn_end(ctx), ctx.hl } }
end)

return M
