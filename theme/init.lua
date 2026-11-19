-- porchr-code theme 플러그인: 기본 테마 (플러그인 API 3).
-- 테마 파일은 이 폴더의 themes/*.toml이다 (porchr-ui가 읽는다: 이 Lua는 테마를 고르지 않고 기본값만 놓는다).
-- 고르는 차례는 설정 파일 [ui] theme > porchr.opt.theme(이 플러그인이 놓은 기본값, 사용자 init.lua가 바꿀 수 있다) > 색 없는 기본.

if porchr.opt.theme == nil or porchr.opt.theme == "" then
  porchr.opt.theme = "terminal"
end
