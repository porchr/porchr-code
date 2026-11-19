-- porchr-code layout 플러그인: 기본 화면의 배치 (플러그인 API 3, porchr.layout.set).
-- 배치를 바꾸려면 사용자 init.lua에서 porchr.layout.set을 다시 부른다 (마지막으로 부른 것이 이긴다). 이 배치를 조금만 바꾸려면
-- require("porchr_code.layout").layout(screen)이 돌려준 나무를 고쳐서 돌려준다
porchr.layout.set(require("porchr_code.layout").layout)
