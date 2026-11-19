# porchr-code

[English](README.md) · 한국어

[porchr-ui](https://github.com/porchr/porchr-ui)의 기본 화면. porchr-ui는 그리는 엔진이다: 대화 글과 입력 글을 그리고, 화면의 나머지(배치, 창, 테마, 아이콘)는 플러그인이 정한다. 이 저장소는 porchr의 기본 화면을 이루는 플러그인 묶음이다.

> 만드는 중. 화면은 porchr-ui에서 이 묶음으로 부품 하나씩 옮겨 온다 (테마 → 배치·세션 트리 → 맥락 보드 → …). 그때까지 옮기지 않은 부품(맥락 보드, 답 창, 머리줄, 고르기 창 등)은 porchr-ui가 그린다.

## 든 것

| 폴더 | 플러그인 | 하는 일 |
|---|---|---|
| `theme/` | `porchr-code.theme` | 테마 `terminal`(터미널의 ANSI 색을 따른다, 기본), `catppuccin-mocha`, `catppuccin-latte`와 `nerd` 아이콘 세트 |
| `layout/` | `porchr-code.layout` | 배치: 왼쪽 세션 트리 \| 가운데 칸(대화 창, 답 창, 입력창, 머리줄) \| 오른쪽 맥락 보드. 화면이 100칸보다 좁으면 트리가, 트리 + 보드 + 대화 60칸이 안 들어가면 보드가 떠 있는 창 |
| `tree/` | `porchr-code.tree` | 세션 트리 (아래 "세션 트리") |

`porchr-bundle.toml`에 porchr-ui가 이 묶음에서 읽는 플러그인이 차례대로 있다. 폴더마다 자기 `porchr-plugin.toml`을 가진 플러그인이다 (플러그인 API 3).

## 쓰기

- **설치한 것:** porchr-ui가 `~/.local/share/porchr/plugins/porchr-code/`(또는 porchr-ui 실행 파일 옆 `share/porchr/plugins/porchr-code`)에서 찾는다.
- **개발:** `porchr-ui --screen <이 저장소 폴더>`(또는 `PORCHR_SCREEN_DIR=<폴더>`)로 설치한 것 대신 이 폴더를 읽는다.
- **플러그인 하나 끄기:** 설정 파일(`~/.config/porchr/config.toml`)에 `[ui] disable = ["porchr-code.theme"]`. `porchr-ui --no-plugins`는 플러그인을 하나도 읽지 않는다 (엔진의 최소판, 색 없음).
- **테마 고르기:** 설정 파일에 `[ui] theme = "catppuccin-mocha"`. **아이콘:** `[ui] icons = "nerd"` (터미널에 Nerd Font가 있어야 한다).

## 세션 트리

왼쪽 위아래 끝까지 (좁으면 떠 있는 창, 나가면 닫힌다). 줄은 경로 > main > sub: main을 폴더(cwd)마다 묶고, sub는 그 main 바로 아래에 한 칸 더 들여서 (폴더가 main과 다르면 그 상대 경로를 흐리게). 차례는 코어가 가져서 모든 UI에 같다. 지금 세션은 다른 색으로, 도는 세션은 도는 아이콘, 답을 기다리는 세션은 `?2`, 우편함에 기다리는 글은 `✉2`, 흐름 단계는 이름 뒤 `② 분석`, 이어받은·fork한 세션은 이름 앞 `⤷`·`⑂`. 트리에 있는 동안 커서 줄을 줄 끝까지 칠한다 (`TreeCursorLine`, 바탕색이 있는 테마).

- **열기:** 내장 키맵 Ctrl+T, porchr-nvim을 쓰면 `<leader>e` (동작 `tree.toggle`: 열면 트리로, 트리에 있으면 닫고 들어오기 전 창으로)
- **보기 범위:** 기본은 porchr-ui를 띄운 폴더(`--cwd`)와 그 아래 폴더의 세션 (지금 세션은 늘 보인다). 제목이 `~/경로 아래 3/12`·`모든 세션 12개`·`지금 main만 3/12`
- **옵션** (`~/.config/porchr/init.lua`): `porchr.opt.tree_width`(기본 32, 16~80), `porchr.opt.tree_open`(기본 `false`: 띄울 때 열어 두기, 트리로 가지는 않는다), `porchr.opt.tree_scope`(기본 `"under"`, `"all"`이면 처음부터 모든 세션)
- **동작** (다른 키에 묶을 때): `tree.toggle`, `tree.down/up/first/last`(숫자 접두), `tree.prev_folder/next_folder`, `tree.half_down/half_up`, `tree.open`, `tree.collapse`·`tree.expand`·`tree.fold`, `tree.scope`·`tree.scope_main`, `tree.new`·`tree.new_sub`, `tree.yank`, `tree.rename`, `tree.toggle_width`, `tree.fork`, `tree.move_down/move_up`, `tree.delete`·`tree.select`·`tree.cancel`. 트리 안 동작은 트리에 있을 때만 먹는다
- **배치에서 트리 폭:** 다른 배치 함수는 `require("porchr_code.tree").width(화면 폭)`으로 묻는다

**키** (조작 플러그인이 porchr-nvim일 때 이 플러그인이 묶는다. 트리 창에서만 먹는 키 `win = "tree"`: 트리에 있으면 같은 키로 시작하는 보통 키보다 먼저. 기본 vim 이동은 `?` 도움말에서 뺀다):

| 키 | 하는 일 |
|---|---|
| `j` `k` `↑` `↓` `gg` `G` `{` `}` / `Enter` | 줄 이동, 폴더 단위 이동 (숫자 접두: `3j`, `2}`, `5G`) / 그 세션으로 (포커스는 대화 쪽), 폴더 접기·펴기 |
| `h` `←` / `l` `→` / `za` | 접기 (펼친 폴더·main 줄이면 접고, 그 안의 줄이면 그 폴더·main 줄로 올라가 접기) / 펴기 (펼친 폴더·main이면 첫 줄로) / 커서 줄의 폴더나 main 접기·펴기 (neo-tree와 같다). 트리는 경로 > main > sub이고 sub가 있는 main 줄도 접는 블록이다 |
| `Ctrl+d` `Ctrl+u` | 반 화면 아래·위 (보이는 곳과 커서를 같이) |
| `H` | 모든 세션 ↔ 띄운 폴더 아래. 기본은 `porchr ui`를 띄운 폴더와 그 아래 폴더의 세션만 보인다 (지금 세션은 늘 보인다). 고른 것은 그 porchr-ui를 닫을 때까지 (처음부터 모든 세션으로 보려면 `porchr.opt.tree_scope = "all"`). 제목이 `~/경로 아래 3/12` 또는 `모든 세션 12개`. 답 대기 수와 `<leader>aj`는 범위와 상관없이 모든 세션 |
| `M` | 지금 main만 ↔ 되돌리기: 지금 세션의 main과 그 sub만 보인다 (제목 `지금 main만 3/12`, `H`는 이것을 끈다) |
| `A` | 폴더 골라 새 세션 (`<leader>fN`과 같은 창) |
| `s` | 커서 줄의 main 아래에 sub 세션 (sub 줄이면 그 main, 폴더는 main의 폴더). 폴더 줄이면 알리기만 한다 |
| `a` / `d` / `q` / `?` | 커서 폴더에 새 세션 / 지우기 (확인 창: `y`·Enter, `n`·Esc. sub가 딸린 main이면 `y`는 sub도 같이, `m`은 main만 지우고 sub를 main으로) / 트리 닫기 / 이 창의 키 도움말 (트리 키만) |
| `y` | 커서 세션의 id 전체 복사 (폴더 줄이면 폴더 경로). 시스템 클립보드에도 들어간다 |
| `r` / `e` | 커서 세션 이름 바꾸기 (`<leader>br`과 같은 창) / 가장 긴 줄만큼 넓게 (화면 폭의 60%까지) ↔ `porchr.opt.tree_width`(기본 32)로 되돌리기 (neo-tree의 키) |
| `c` | 커서 줄 세션을 fork (`<leader>bf`와 같다, neo-tree에서 copy인 `c` 자리). 폴더 줄이면 알리기만 한다 (`tree.fork`) |
| `Alt+j` `Alt+k` | 커서 줄을 같은 묶음 안에서 아래·위로 옮기기: 폴더 안의 main끼리, main 안의 sub끼리, 폴더끼리. 차례는 코어가 가져서 모든 UI에 같고, 새 세션은 그대로 맨 위 |
| `V` → `j k gg G` → `Enter` / `d` / `Esc` | 여러 개 고르기: 범위 → 고르기·풀기(범위를 닫는다) / 고른 것 지우기 / 그만 |

내장 키맵(조작 플러그인 없이)으로는 트리 안 `↑` `↓` `Home` `End` `←` `→` `PgUp` `PgDn` `H` `M` `Enter` `Del` `Esc`.

## 라이선스

Apache-2.0 (`LICENSE`). catppuccin 테마는 [Catppuccin](https://github.com/catppuccin/catppuccin) 팔레트(MIT)를 쓴다.
