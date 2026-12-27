# porchr-code

[English](README.md) · 한국어

[porchr-ui](https://github.com/porchr/porchr-ui)의 기본 화면. porchr-ui는 그리는 엔진이다: 대화 글과 입력 글을 그리고, 화면의 나머지는 플러그인이 정한다. 이 저장소는 porchr의 기본 화면을 이루는 플러그인 묶음이다: 배치, 세션 트리, 상태 줄, buffer 줄, 답 창, 확인 창, 고르기 창, 알림, 테마, 그리고 normal 조작(`keymap/`: Claude Code처럼 모드 없는 입력).

## 설치

porchr 설치 스크립트와 Homebrew formula가 porchr·porchr-ui·porchr-nvim과 같이 이 묶음을 깔고 ([설치](https://github.com/porchr/porchr/blob/main/README.ko.md#설치)), porchr-ui는 설정 없이 읽는다.

- **개발:** `porchr-ui --screen <이 저장소 폴더>`(또는 `PORCHR_SCREEN_DIR=<폴더>`)로 설치한 것 대신 이 폴더를 읽는다.
- **플러그인 하나 끄기:** `~/.config/porchr/config.toml`에 `[ui] disable = ["porchr-code.theme"]`, `[ui] disable = ["porchr-code"]`면 묶음 전체를 끈다.

## 쓰기

- **테마:** 설정 파일에 `[ui] theme = "catppuccin-mocha"` (기본 `terminal`은 터미널 색을 따른다. `catppuccin-latte`도 있다). **아이콘:** `[ui] icons = "nerd"` (터미널에 Nerd Font가 있어야 한다).
- **세션 트리:** porchr-nvim은 `<leader>e`, normal 조작은 Ctrl+T. 트리에서 `?`가 키를 보인다.
- **알림:** 답 대기와 사용자가 연 턴의 끝을 `[ui] notify`(`bell`, `osc9`, `osc777`, `off`)로 알린다.
- **normal 조작:** porchr-ui 처음 실행 창에서 고르거나 `porchr setup --keymap porchr-code.keymap`, 또는 `[ui] plugins = ["porchr-code.keymap"]`. 주요 키:

| 어디서 | 키 |
|---|---|
| 입력창 | Enter 보내기, Esc 턴 멈추기, Shift+Tab 다음 권한 모드, 빈 입력창의 `?` 키맵 목록, ↑ ↓ 앞·뒤 보낸 글, Alt/Shift+Enter·Ctrl+J 줄바꿈, Ctrl+V 클립보드 그림 붙이기 |
| 어디서나 | Ctrl+C 글 지우기 → 턴 멈추기 → 두 번 누르면 나가기, Ctrl+O 대화 창 ↔ 입력창, Ctrl+F 세션 찾기, Ctrl+T 세션 트리, Ctrl+G `$EDITOR`로 편집 |
| Ctrl+X 다음 | `s` 세션 고르기, `n` 새 세션, `g` 에이전트 골라 새 세션, `u` sub 세션, `w` 답 대기 세션으로, `e` canvas 열기, `p` 권한 모드 다시 고르기, `k` 조작 플러그인 다시 고르기, `z` 휴지통, `L` 에이전트 로그인, `?` 키맵 목록, Ctrl+C 나가기 |

## 더 보기

- [자세한 안내서](docs/guide.ko.md): 모든 플러그인, 모든 키·옵션·이름표
- porchr-ui [플러그인 API 설명서](https://github.com/porchr/porchr-ui/blob/main/docs/plugin-api.ko.md) (플러그인 API 3. 안정판이라고 밝힐 때까지 바뀔 수 있다)
- [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md)

## 라이선스

Apache-2.0 (`LICENSE`). catppuccin 테마는 [Catppuccin](https://github.com/catppuccin/catppuccin) 팔레트(MIT)를 쓴다.
