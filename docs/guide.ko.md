# porchr-code 안내서

[English](guide.md) · 한국어

자세한 안내서다. 짧은 판은 [README](../README.ko.md).

[porchr-ui](https://github.com/porchr/porchr-ui)의 기본 화면. porchr-ui는 그리는 엔진이다: 대화 글과 입력 글을 그리고, 화면의 나머지(배치, 창, 테마, 아이콘)는 플러그인이 정한다. 이 저장소는 porchr의 기본 화면을 이루는 플러그인 묶음이다.

> 이 묶음의 플러그인이 꺼졌거나 고장 났을 때를 위해 porchr-ui는 색 없는 최소판을 가진다: 상태 줄, 입력창 제목, 찾기 줄, 턴 끝 줄, 답 창, 확인 창, 처음 실행 창, 자동완성 메뉴, 알림 (아래 각 절). 플러그인 API(버전 3)는 안정판이라고 밝힐 때까지 바뀔 수 있다.

## 든 것

| 폴더 | 플러그인 | 하는 일 |
|---|---|---|
| `theme/` | `porchr-code.theme` | 테마 `terminal`(터미널의 ANSI 색을 따른다, 기본), `catppuccin-mocha`, `catppuccin-latte`, `nerd` 아이콘 세트 |
| `layout/` | `porchr-code.layout` | 배치: 왼쪽 세션 트리 \| 가운데 칸(buffer 줄, 대화 창 자리, 답 창, 입력창, 머리줄). 대화 창 자리는 porchr-ui가 window 나눔(대화·canvas)으로 푼다. 화면이 100칸보다 좁으면 트리가 떠 있는 창 |
| `tree/` | `porchr-code.tree` | 세션 트리 (아래 "세션 트리") |
| `statusline/` | `porchr-code.statusline` | 머리줄(트리 버튼), 진행 줄, 작업 줄, 바닥 안내 줄, 입력창 제목의 모드(window를 나눴거나 지금 세션이 안 보이면 보내는 세션 이름도), 찾기 줄 (아래 "상태 줄") |
| `bufferline/` | `porchr-code.bufferline` | 맨 위 buffer 줄 (아래 "buffer 줄") |
| `transcript/` | `porchr-code.transcript` | 대화 창 꾸밈: 턴 끝 줄, 질문에 붙인 첫 그림의 그림 상자와 그림 갤러리 (아래 "대화 창 꾸밈") |
| `welcome/` | `porchr-code.welcome` | 세션이 없는 탭의 welcome 글: 첫 글 안내와 조작 플러그인의 주요 키 (아래 "welcome") |
| `start/` | `porchr-code.start` | 세션 없이 켠 porchr-ui의 시작 화면: 제목과 한 글자 키 메뉴 (아래 "시작 화면") |
| `ask/` | `porchr-code.ask` | 권한 요청·질문·계획 승인·흐름 넘기기·잡아 둔 글의 답 창 (아래 "답 창") |
| `confirm/` | `porchr-code.confirm` | 확인 창: 세션 지우기·흐름 넘기기·이어받기 충돌 (아래 "확인 창") |
| `keymap/` | `porchr-code.keymap` | normal 조작 플러그인: Claude Code처럼 모드 없는 입력과 Claude Code 키 (아래 "normal 조작"). 조작 플러그인이라 골랐을 때만 읽는다 (처음 실행 창, `[ui] plugins = ["porchr-code.keymap"]`) |
| `pickers/` | `porchr-code.pickers` | which-key 창, 자동완성 메뉴와 설명 창, 고르기 창 `porchr.ui.select`·글 받는 창 `porchr.ui.input`, 목록 창, 세션 고르기·세션 찾기·보낸 글 찾기·이름 바꾸기·폴더 고르기·이어받기 창, 모델·effort·권한 모드 창, canvas 고르기·buffer 고르기 창, 처음 실행 창 (아래 "고르기 창") |
| `notify/` | `porchr-code.notify` | 알림 창과, 데스크톱 알림을 언제·어떤 글로: 답 대기·턴 끝, 그때의 소리(옵션 `sounds`) (아래 "알림") |

`porchr-bundle.toml`에 porchr-ui가 이 묶음에서 읽는 플러그인이 차례대로, 묶음에 든 조작 플러그인(`keymaps`, 골랐을 때만 읽는다)도 있다. 폴더마다 자기 `porchr-plugin.toml`을 가진 플러그인이다 (플러그인 API 3, porchr-ui [플러그인 API 설명서](https://github.com/porchr/porchr-ui/blob/main/docs/plugin-api.ko.md)).

## 깔기와 쓰기

- **porchr와 같이 깔린다:** porchr 설치 스크립트와 Homebrew formula가 porchr·porchr-ui·porchr-nvim과 같이 이 묶음을 깔고 ([설치](https://github.com/porchr/porchr/blob/main/docs/guide.ko.md#설치)), porchr-ui는 설정 없이 읽는다. 깔리는 곳은 `~/.local/share/porchr/plugins/porchr-code/`이다 (Homebrew는 `<prefix>/share/porchr/plugins/porchr-code`: porchr-ui가 실행 파일 옆 `../share/porchr/plugins/porchr-code`로 찾는다).
- **조작:** 이 묶음은 화면을 그리고, 키는 조작 플러그인 하나가 정한다: porchr-nvim(nvim식, 기본)이나 여기의 `keymap/`(normal, 아래 "normal 조작"). 처음 실행이고 조작 플러그인이 둘 이상 깔려 있고 `--plugin`도 `[ui] plugins`도 없으면 porchr-ui의 처음 실행 창이 어느 것을 쓸지 묻는다. 다시 고르기는 porchr-nvim `<leader>ak`, normal `Ctrl+X k`, `porchr setup --keymap porchr-code.keymap`, 또는 설정 파일에 `[ui] plugins = ["porchr-code.keymap"]`. 트리와 여기의 다른 플러그인은 고른 조작 모양에 맞춰 창 키를 묶는다 (`porchr.style()`).
- **개발:** `porchr-ui --screen <이 저장소 폴더>`(`porchr ui --screen …`도, 또는 `PORCHR_SCREEN_DIR=<폴더>`)로 설치한 것 대신 이 폴더를 읽는다. porchr-nvim도 받아 둔 것으로 읽으려면 `--plugin <porchr-nvim 폴더>`를 더한다. Lua를 고친 것은 porchr-ui를 다시 띄우면 먹는다.
- **플러그인 하나 끄기:** 설정 파일(`~/.config/porchr/config.toml`)에 `[ui] disable = ["porchr-code.theme"]`, `[ui] disable = ["porchr-code"]`면 묶음 전체를 끈다. `porchr-ui --no-plugins`는 플러그인을 하나도 읽지 않는다 (엔진의 최소판, 색 없음).
- **테마 고르기:** 설정 파일에 `[ui] theme = "catppuccin-mocha"`. **아이콘:** `[ui] icons = "nerd"` (터미널에 Nerd Font가 있어야 한다).
- **배경 그림:** 설정 파일에서 정한다 (`[ui.background]`, porchr [설정 안내](https://github.com/porchr/porchr/blob/main/docs/config.ko.md#uibackground)). 이 묶음은 배경을 놓지 않는다. `screen = "~/Pictures/bg.png"`이면 화면 전체에 그림 한 장: 트리를 포함한 모든 창, 테두리, 창 사이 빈 줄 밑. `tree = "~/Pictures/tree.png"`는 트리에 따로 그림, `input = "screen"`은 입력창에도 화면 배경이 비치게 (기본은 비치지 않는다: 치는 글이 읽히게), `tree = "none"`은 그 창만 배경 없이. 좁은 화면에서 트리가 떠 있는 창이 되면 이름을 적지 않는 한(`tree = "screen"`이나 그림) 배경이 없다 (떠 있는 창의 기본값). porchr-ui가 글 밑에 놓고 깊이는 테마를 보고 고른다 (porchr-ui [플러그인 API 설명](https://github.com/porchr/porchr-ui/blob/main/docs/plugin-api.ko.md#배경)): `[ui] transparent = true`면 고르기·찾기 칠하기·사용자 글 바탕이 그림 위에 보인다.
- **플러그인 API:** 이 플러그인들이 쓰는 것(창, 배치, 이름표, 동작, `porchr.on_ui` …)은 porchr-ui [플러그인 API 설명서](https://github.com/porchr/porchr-ui/blob/main/docs/plugin-api.ko.md)에 있다.

## 세션 트리

왼쪽 위아래 끝까지 (좁으면 떠 있는 창, 나가면 닫힌다). 줄은 경로 > main > sub: main을 폴더(cwd)마다 묶고, sub는 그 main 바로 아래에 한 칸 더 들여서 (폴더가 main과 다르면 그 상대 경로를 흐리게). 차례는 코어가 가져서 모든 UI에 같다. 지금 세션은 다른 색으로, 도는 세션은 도는 아이콘, 답을 기다리는 세션은 `?2`, 우편함에 기다리는 글은 `✉2`, 흐름 단계는 이름 뒤 `② 분석`, 이어받은·fork한 세션은 이름 앞 `⤷`·`⑂`. 쉬지만 백그라운드 작업(백그라운드 명령·하위 에이전트)이 남은 세션은 쉼과 같은 색의 `↻`(nerd 아이콘이면 톱니바퀴 글리프, 아이콘 이름 `SessionBackground`: 세션 고르기 창·buffer 줄도 같다): 글은 칠 수 있지만 안에서 일이 남았다. 지우는 중인 세션은 코어가 뒤에서 다 지울 때까지 빨간 `✗`(nerd 아이콘이면 휴지통 글리프)와 흐린 이름이고, 그리로 바꾸면 알리기만 한다. 지금 연 세션 줄은 트리 포커스와 상관없이 줄 끝까지 바탕을 칠한다 (`TreeCurrentLine`). 트리에 있는 동안 커서 줄을 줄 끝까지 칠하고 (`TreeCursorLine`, 바탕색이 있는 테마), 커서가 지금 세션 줄 위면 커서 줄 바탕이 이긴다.

- **열기:** 내장 키맵 Ctrl+T, porchr-nvim을 쓰면 `<leader>e`, normal 조작이면 Ctrl+T (동작 `tree.toggle`: 열면 트리로, 트리에 있으면 닫고 들어오기 전 창으로)
- **마우스:** 누르면 그 줄로, 두 번 누르면 연다 (Enter와 같다: 세션이면 그 세션, 폴더면 접기·펴기)
- **탭마다:** 열림·폭(넓게 보기)·커서·접힘·보기 범위·여러 개 고르기는 탭마다 따로다 (트리 창은 연 탭에 속한다: `tab_local`). 새 탭의 트리는 닫혀 있고 처음 상태로 시작한다 (`tree_open`이면 열린다). 닫은 탭의 트리는 버린다
- **보기 범위:** 기본은 porchr-ui를 띄운 폴더(`--cwd`)와 그 아래 폴더의 세션 (지금 세션은 늘 보인다). 제목이 `~/경로 아래 3/12`·`모든 세션 12개`·`지금 main만 3/12`
- **옵션** (`~/.config/porchr/init.lua`): `porchr.opt.tree_width`(기본 32, 16~80), `porchr.opt.tree_open`(기본 `false`: 띄울 때·새 탭에 열어 두기, 트리로 가지는 않는다), `porchr.opt.tree_scope`(기본 `"under"`, `"all"`이면 처음부터 모든 세션)
- **동작** (다른 키에 묶을 때): `tree.toggle`, `tree.show` (포커스를 옮기지 않고 열기만: 트리가 열려 있던 탭을 되살렸으면 porchr-ui가 그 탭에 처음 들어갈 때 부른다. 좁은 화면이면 아무것도), `tree.down/up/first/last`와 `tree.prev_folder/next_folder`(숫자 접두), `tree.half_down/half_up`, `tree.open`, `tree.open_tab`, `tree.collapse`·`tree.expand`·`tree.fold`, `tree.scope`·`tree.scope_main`, `tree.new`·`tree.new_sub`, `tree.yank`, `tree.rename`, `tree.toggle_width`, `tree.fork`, `tree.close_agent`, `tree.move_down/move_up`, `tree.delete`·`tree.select`·`tree.cancel`. 트리 안 동작은 트리에 있을 때만 먹는다
- **배치에서 트리 폭:** 다른 배치 함수는 `require("porchr_code.tree").width(화면 폭)`으로 묻는다
- **이름표:** porchr-ui의 `TreeFolder`, `TreeCurrent`, `TreeCursorLine`, `StateRunning`·`StateIdle`·`StateExited`·`StateWaiting`, `Dim`과 이 플러그인의 `TreeCursor`(커서 `❯`, 트리에 있을 때만), `TreePicked`·`TreePickedBold`(여러 개 고르기), `TreeFolderBold`·`TreeCurrentBold`(트리에 있을 때 커서 줄), `TreeWaiting`(답 대기 수), `TreeDeleting`(지우기 아이콘, 세션 고르기 창도), `TreeCurrentLine`(지금 세션 줄 바탕: 기본값은 바탕 없이, 내장 테마 셋이 정한다)

**키** (조작 플러그인이 porchr-nvim일 때 이 플러그인이 묶는다. 트리 창에서만 먹는 키 `win = "tree"`: 트리에 있으면 같은 키로 시작하는 보통 키보다 먼저. 기본 vim 이동은 `?` 도움말에서 뺀다):

| 키 | 하는 일 |
|---|---|
| `j` `k` `↑` `↓` `gg` `G` `{` `}` / `Enter` | 줄 이동, 폴더 단위 이동 (숫자 접두: `3j`, `2}`, `5G`) / 그 세션으로 (포커스는 대화 쪽), 폴더 접기·펴기 |
| `t` | 커서 줄 세션을 새 탭에 (neo-tree `t` 자리: 지금 탭은 그대로, 새 탭의 트리는 닫혀 있다). 폴더 줄이면 알리기만 |
| `h` `←` / `l` `→` / `za` | 접기 (펼친 폴더·main 줄이면 접고, 그 안의 줄이면 그 폴더·main 줄로 올라가 접기) / 펴기 (펼친 폴더·main이면 첫 줄로) / 커서 줄의 폴더나 main 접기·펴기 (neo-tree와 같다). 트리는 경로 > main > sub이고 sub가 있는 main 줄도 접는 블록이다 |
| `Ctrl+d` `Ctrl+u` | 반 화면 아래·위 (보이는 곳과 커서를 같이) |
| `H` | 모든 세션 ↔ 띄운 폴더 아래. 기본은 `porchr ui`를 띄운 폴더와 그 아래 폴더의 세션만 보인다 (지금 세션은 늘 보인다). 고른 것은 그 탭에서 그 porchr-ui를 닫을 때까지 (처음부터 모든 세션으로 보려면 `porchr.opt.tree_scope = "all"`). 제목이 `~/경로 아래 3/12` 또는 `모든 세션 12개`. 답 대기 수와 `<leader>aj`는 범위와 상관없이 모든 세션 |
| `M` | 지금 main만 ↔ 되돌리기: 지금 세션의 main과 그 sub만 보인다 (제목 `지금 main만 3/12`, `H`는 이것을 끈다) |
| `A` | 폴더 골라 새 세션 (`<leader>fN`과 같은 창) |
| `s` | 커서 줄의 main 아래에 sub 세션 (sub 줄이면 그 main, 폴더는 main의 폴더). 폴더 줄이면 알리기만 한다 |
| `a` / `d` / `q` / `?` | 커서 폴더에 새 세션 / 지우기 (확인 창: `y`·Enter, `n`·Esc. sub가 딸린 main이면 `y`는 sub도 같이, `m`은 main만 지우고 sub를 main으로) / 트리 닫기 / 이 창의 키 도움말 (트리 키만) |
| `y` | 커서 세션의 id 전체 복사 (폴더 줄이면 폴더 경로). 시스템 클립보드에도 들어간다 |
| `r` / `e` | 커서 세션 이름 바꾸기 (`<leader>bR`과 같은 창) / 가장 긴 줄만큼 넓게 (화면 폭의 60%까지) ↔ `porchr.opt.tree_width`(기본 32)로 되돌리기 (neo-tree의 키) |
| `c` | 커서 줄 세션을 fork (`<leader>bf`와 같다, neo-tree에서 copy인 `c` 자리). 폴더 줄이면 알리기만 한다 (`tree.fork`) |
| `x` | 커서 줄 세션의 에이전트 프로세스 닫기 (`<leader>bx`와 같다: 기록은 남고 다음 글이 다시 띄운다). 턴이 도는 중이거나 백그라운드 작업이 남았으면 확인 창으로 묻는다 (`y`·Enter 닫기, `n`·Esc 그만두기), 쉬면 바로, 끝남이면 알리기만. 폴더 줄이면 알리기만 한다 (`tree.close_agent`) |
| `Alt+j` `Alt+k` | 커서 줄을 같은 묶음 안에서 아래·위로 옮기기: 폴더 안의 main끼리, main 안의 sub끼리, 폴더끼리. 차례는 코어가 가져서 모든 UI에 같고, 새 세션은 그대로 맨 위 |
| `V` → `j k gg G` → `Enter` / `d` / `Esc` | 여러 개 고르기: 범위 → 고르기·풀기(범위를 닫는다) / 고른 것 지우기 / 그만 |

내장 키맵(조작 플러그인 없이)으로는 트리 안 `↑` `↓` `Home` `End` `←` `→` `PgUp` `PgDn` `H` `M` `Enter` `Del` `Esc`.

**normal 조작의 키** (조작 플러그인이 `porchr-code.keymap`, 모드 `chat`, 트리 창에서만): ↑↓·`j` `k`·Ctrl+N 옮기기, Home End·`g` `G`, PgUp PgDn 반 화면, Enter 열기, `t` 새 탭에 열기, ← → 접기·펴기, Space 폴더·main 접기/펴기, `H` `M` 범위, `a` 새 세션, `s` sub 세션, `A` 폴더 골라 새 세션, `y` id 복사, `r` 이름 바꾸기, `e` 넓게, `c` fork, `x` 에이전트 프로세스 닫기, Alt+↑↓ 옮기기, `d`·Del 지우기, `v` 여러 개 고르기(↑↓로 범위, Enter 고르기/풀기), Esc 고르기 그만·입력창으로, `q` 닫기, `?` 도움말. 트리는 글을 받지 않아 글자 키가 동작이다 (한글 자모도 같은 자리 영문 키로)

## 상태 줄

입력창 둘레와 대화 창 맨 아래의 줄들. `statusline` 플러그인이 porchr-ui가 읽어 준 값(`porchr.status()`, `porchr.usage()`, `porchr.sessions()`)으로 그린다. 값은 에이전트가 준 그대로이고 플러그인은 모양만 정한다.

- **머리줄** (창 `header`, 입력창 아래): 왼쪽은 Claude Code 상태줄 모양 `[Opus 5.5] | 폴더 | 브랜치* | ctx 34% | ses 5% (4h32m) | wk 7% (4d23h) | eff high`, 오른쪽은 `⏵⏵ acceptEdits · 3f2a9c1b · idle · <main>의 sub · ② 분석 · ⑂ 세션 이름`(찾은 결과·프로토콜 다름·연결 끊김이 먼저). 좁으면 덜 중요한 것부터 빠지고, 권한 모드·id·상태보다 이름이 먼저 준다. **왼쪽 끝에 세션 트리 버튼(`◧`)**: 누르면 열고 닫는다 (`tree.toggle`, 그 플러그인이 읽혔을 때만). 세션에 정한 모델·effort(agent spec, `porchr.status().spec`: 세션에서 고른 값 → 설정 파일)이 있으면 모델·effort 칸은 그 값이다 (대화 전, claude를 띄우기 전에도). 정한 것이 없는 칸만 Claude가 알린 값이고, ctx·ses·wk는 늘 Claude가 알린 값이다. spec 모델로 돌고 있으면 Claude가 알린 표시 이름을 쓴다 (별칭 `default`도 `[Opus 5.5]`). Claude가 받아들였지만 다르게 알리면 경고 표시와 알린 값 `[Sonnet 5.5] ⚠ 알린 값 Opus 5.5`·`eff max ⚠ 알린 값 high` (`HeaderSpecDiffers`: porchr는 덮어쓰지 않는다), 턴 중에 바꿔 그 턴이 끝나면 보낼 것이 있으면 `턴 끝에 바뀜` (`HeaderSpecPending`). 권한 모드는 Claude가 알린 지금 모드 (세션 안에서 바꾼 모드도 porchr가 이어 띄울 때 넘긴다), 아직 모르면 porchr가 넘긴 모드, claude를 띄우기 전이면 처음 띄울 때 넘길 모드 (설정 파일 → 처음 실행 답)
- **브랜치:** `git --no-optional-locks status --porcelain=v2 --branch`로 읽는다 (`porchr.system`, `GIT_DIR` 같은 저장소 변수는 물려주지 않는다). 켤 때·세션을 바꿀 때·지금 세션의 턴이 끝날 때·1분마다. 읽은 것은 `require("porchr_code.statusline").branch` (폴더 → 브랜치, 저장소가 아니면 `false`)
- **진행 줄** (창 `progress`, 대화 창 맨 아래, 보일 것이 없으면 숨는다): Claude Code 터미널처럼 늘 영어 `⠼ Thinking… (12s · ↓ 1.2k tokens) · (도는 도구) · <키> to stop`, `◆ Waiting for permission (1)`, `1 other session waiting`, 깐 판·도는 판 차이, 연결 중인 MCP 서버. 입력창이 숨었으면 모드가 맨 앞. 도는 글리프는 조각의 `anim`
- **작업 줄** (창 `tasks`, 입력창 밑): 백그라운드 작업 줄 `↻ 백그라운드 2 · …`과 도는 sub 줄 `⇉ 도는 sub 2 · …`, 있을 때만
- **바닥 안내 줄** (창 `footer`, 맨 아래 줄): 내장 키맵이나 조작 플러그인 모드의 키
- **찾기 줄** (`/` `?`, 떠 있는 동안 머리줄 자리): `/글`과 치는 동안 찾은 결과(` W [1/5] `, ` [없음] `), 터미널 커서는 그 줄에 (입력기가 한글을 조합하는 자리). 키와 찾기는 porchr-ui 것이고(`porchr.cmdline()`) 이 플러그인은 `porchr.cmdline.claim`으로 맡는다. 이름표: porchr-ui의 `CmdlinePrompt`, `NotFound`, `Dim`
- **세션이 없는 탭 (welcome):** 머리줄 오른쪽은 권한 모드·id·상태 대신 `welcome`, 보이는 window가 welcome 하나가 아니면(canvas를 곁에 나눴거나 canvas만) 입력창 제목에 ` 입력 → 새 세션 ` (보내면 새 세션을 연다)
- **입력창 제목** (엔진 창 `input`): ` 입력 · NORMAL · d2 `. 조작 플러그인 모드의 이름과 누르는 중인 키(vim showcmd, 입력창에 있을 때만). 보이는 window가 지금 세션 하나일 때만 빼고(window를 나눴으면 같은 세션 둘이어도, canvas가 곁에 있어도, canvas만 보여도) 보내는 세션의 이름도: ` 입력 → 세션 이름 · NORMAL `. 제목만 정한다 (`porchr.win.set_config("input", { title })`: 입력창 테두리·여백은 porchr-ui 기본이나 다른 플러그인이 정한 것 그대로). 모드가 바뀔 때마다 제목을 다시 정하므로, 입력창 제목을 직접 정하려면(사용자 `init.lua`) `porchr.opt.input_title = false`
- **옵션** (`~/.config/porchr/init.lua`): `porchr.opt.hintline` (기본 `true`, porchr-nvim은 `false`), `porchr.opt.header_buttons` (기본 `true`), `porchr.opt.input_title` (기본 `true`, `false`면 입력창 제목을 정하지 않는다)
- **이름표:** `HeaderText`, `HeaderTitle`, `HeaderAlert`, `HeaderButton`, `HeaderButtonOn`, `HeaderStateIdle`·`Running`·`Waiting`·`Exited`, `PermissionAuto`, `PermissionPlan`, `PermissionAcceptEdits`, `PermissionDefault`, `PermissionDanger`, `UsageHigh`, `ResetSoon`·`Mid`·`Far`, `EffortLow`·`Medium`·`High`·`Max`, `SearchWrap`, `AgentVerb`, `AgentDetail`, `AgentWaiting`, `AgentMode` (porchr-ui의 `AgentBusy`, `StateWaiting`, `TreeCurrent`, `TreeFolder`, `Info`, `Dim`, `ErrorMsg`도 쓴다). 아이콘: `AgentWaiting` `◆`, `Background` `↻`, `Subs` `⇉`, `ButtonTree` `◧` (`theme/`의 `nerd` 세트에 앞의 셋이 따로 있다)
- 이 플러그인이 없으면(`[ui] disable = ["porchr-code.statusline"]`) porchr-ui가 머리줄 자리에 최소 상태 한 줄 `<세션 id> · <상태> · <권한 모드>`만 그리고, 입력창 제목은 ` 입력 `(모드 없이), 찾기 줄은 porchr-ui 최소판(같은 글·커서, 색 없이)이다

## 대화 창 꾸밈

대화 글(에이전트 글·Markdown·도구 결과)은 porchr-ui가 그리고, 그 둘레의 꾸밈 넷(블록 머리표·접힌 줄 글·도구 요약 줄·턴 끝 줄)은 플러그인이 `porchr.transcript.decorate`로 정한다. `transcript` 플러그인은 그중 턴 끝 줄을 놓고, 질문에 붙인 그림을 보인다.

- **턴 끝 줄:** Claude Code 터미널 모양 `✻ Worked for 30s · done 3:10 AM`. 설정 `lang`과 상관없이 영어 하나다 (진행 줄과 같다). 걸린 시간은 턴 시작부터 끝까지, 시각은 12시간제이고 오늘이 아니면 앞에 날짜(`Nov 17 3:10 AM`). 멈춤 `✻ Interrupted after 12s · 3:10 AM`, 에이전트 프로세스 끝남·porchr 코어 다시 뜸·오류로 끝남은 다른 말과 색, 오류 글이 있으면 ` · errors 2` (그 글은 줄을 펴면 porchr-ui가 보인다). 작업 과정을 숨겨도(normal `Ctrl+X t`, porchr-nvim `<leader>ut`) 이 줄은 남는다. 글 규칙은 `lua/porchr_code/transcript/model.lua`
- **이름표:** porchr-ui의 `TurnEnd`, `TurnCancelled`, `TurnError` (porchr-ui가 턴이 끝난 까닭으로 고른다)
- 블록 머리표·접힌 줄 글·도구 요약 줄은 porchr-ui 기본 그대로다 (porchr-ui의 아이콘 이름과 이름표: 아이콘 글리프는 `theme/`의 세트, 색은 테마). 바꾸려면 사용자 `init.lua`에서 같은 종류를 놓는다 (뒤가 이긴다)
- **질문에 붙인 그림:** porchr-ui가 질문 밑에 그림마다 한 줄(`[Image #1] 16×16 png`)을 그리고, 이 플러그인은 그 질문의 첫 그림을 질문 오른쪽 상자에 놓는다. 상자는 대화 글의 일부다 (같이 스크롤하고 글이 상자를 비켜 감긴다). 질문 블록이 상자 아래 끝까지 차지해서 답은 상자 밑 한 줄 뒤에서 시작한다. 높이 4칸, 폭은 그림 모양대로 대화 창 폭의 1/3까지. 사용자 `init.lua`의 `porchr.opt.prompt_images = { height = 8 }`로 높이를, `{ clear = false }`면 답 글도 상자를 비켜 감기고(상자가 답 옆까지 내려갈 수 있다), `false`로 상자를 끈다 (한 줄은 남는다). 그림을 그리지 않는 곳(`[ui] images = "never"`, kitty graphics가 없는 터미널)에서는 놓지 않는다. tmux 안에서는 된다 (자리 글자). 지금 탭의 window가 보이는 세션의 그림만 64개까지 읽어 둔다 (window마다 다른 세션을 보이면 그 window에도 상자를 놓는다). 코드: `lua/porchr_code/transcript/images.lua`
- **그림 갤러리:** 질문 밑 그림 줄(`[Image #2] 8×4 png`)을 누르거나 그 줄에서 Enter면 (질문 그림 상자를 눌러도: 첫 그림) (normal 조작은 대화 창에서 그 질문 블록을 고르고 Enter: 첫 그림) 화면 가운데 창이 그 질문의 그림을 그 그림부터 하나씩 크게 보인다. 제목은 `[Image #2] 8×4 png · 2/3`. `←`/`→`로 앞·다음 그림 (porchr-nvim은 `h`/`l`도, 끝에서는 그대로), `Esc`·`q`·`Ctrl+O`로 닫는다 (고르기 창과 같다). 창 밖을 누르거나 세션을 바꿔도 닫힌다. 그림을 그리지 않는 곳(`[ui] images = "never"`, kitty graphics가 없는 터미널)에서는 창 대신 그림 파일 경로를 알린다. porchr-ui가 그 질문의 그림과 함께 동작 `image.view`를 부르고 이 플러그인이 등록한다. 코드: `lua/porchr_code/transcript/gallery.lua`
- 이 플러그인이 없으면(`[ui] disable = ["porchr-code.transcript"]`) porchr-ui가 최소 턴 끝 줄 `턴 끝 (end_turn) · 30초`(설정 `lang`을 따른다)를 그린다

## welcome

`welcome` 플러그인: 탭에 지금 세션이 없을 때(새 탭, 목록의 마지막 세션을 뺐을 때, 마지막 탭의 마지막 window를 닫았을 때) 대화 자리의 welcome window에 짧은 사용 안내를 그린다 (대화 창 꾸미기 고리 `welcome`: porchr-ui가 가운데에 놓는다). 첫 줄 `porchr`, 첫 글 안내 `글을 보내면 <띄운 폴더>에 새 세션을 연다`, 그리고 지금 조작 플러그인에 묶인 주요 키 (`porchr.keymap.lookup`: 새 세션·세션 고르기·세션 트리·canvas 열기·오른쪽으로 나누기·새 탭·모든 키·나가기, 묶인 것만). 처음 쓰는 사람이 보니 `<leader>`는 leader 키 이름(`Space`)으로 풀어 보인다. 이름표: `Info`(제목·키), `Dim`(안내·설명). 이 플러그인이 없으면 porchr-ui의 최소 welcome 글 (같은 안내와 몇 키, 색 없이)

## 시작 화면

`start` 플러그인: porchr-ui를 세션 없이 켜면 첫 탭에 LazyVim 첫 화면 같은 시작 화면이 뜬다 (입력창 없음). 대화 창 꾸미기 고리 `start`로 그린다: porchr-ui가 준 제목 줄(`ctx.title`: 고리 `start_title`, 기본 `porchr`, 테마 플러그인이 바꿀 수 있다)과 메뉴, 항목마다 한 줄에 이름 왼쪽·키 오른쪽 열 (`ctx.items`: 시작 화면 window에 묶인 키, porchr-ui가 정한 차례: 세션 찾기 `f`, 캔버스 찾기 `c`, Restore `s`, 최근 세션 `r`, 새 세션 `n`, 세션 글 찾기 `/`, 세션 트리 `e`, 나가기 `q`. 조작 플러그인들이 같은 글자를 묶는다). 되살릴 화면이 없으면 Restore는 흐리게, 코어와 끊겨 있으면 맨 아래에 `Warn` 한 줄. 칠하기 묶음: `Info`(키), `Dim`, `Warn`. 이 플러그인이 없으면 porchr-ui의 최소판 시작 화면 (같은 줄)

## buffer 줄

`bufferline` 플러그인 (창 `bufferline`, 가운데 칸 맨 위 두 줄, 모든 탭에 보인다): 지금 탭의 buffer(세션의 대화·캔버스, `porchr.tabs()`)를 목록 차례로 보이고 지금 window의 buffer를 칠한다 (`BufferLineSel`: 포커스가 있는 입력창 테두리 색 `WinBorder`, 나머지 `BufferLine`, 대화를 보이는 window가 없어 숨은 지금 세션은 `BufferLineHidden`, 사이 `│`·잘린 쪽 `‹` `›`은 `BufferLineEdge`). 항목은 `아이콘 이름 ×` (이름은 17글자까지, 넘으면 17글자 + `…`, 한글도 한 글자): session buffer는 세션 트리와 같은 상태 아이콘(도는 중·쉼·답 대기·끝남·지우는 중), canvas buffer는 문서 아이콘(아이콘 세트의 `Canvas`). 넘치면 지금 buffer 둘레만. 누르면 그 buffer를 지금 window에 (`buffer.select`), `×`를 누르면 목록에서 뺀다 (`buffer.close`, porchr-nvim `<leader>bd`와 같다: 세션을 지우거나 에이전트를 닫지 않는다). 탭이 둘 이상이면 오른쪽 끝에 탭 번호 ` 1  2  3 ` (지금 탭 `BufferLineTabSel`: `WinBorder` 색 바탕, 굵게는 쓰지 않고 지금 buffer·탭은 색으로만 가른다, 나머지 `BufferLineTab`, 누르면 그 탭: `tab.select`). 아래 줄은 window 자리와의 경계 구분선으로 칸 맨 위에 긋는 `▔`다 (`BufferLineSep`, 회색: window 사이 줄과 같은 `WinBorderNC`, 항목 글과 붙어 보인다): buffer 사이 `│` 바로 아래도 `▔`(`│`의 아래 끝과 만난다)이고, porchr-ui가 window 사이 세로 줄이 닿는 칸을 `│`로 잇는다. buffer 줄이 보이는 동안은 window가 그 바로 아래부터다 (`layout` 플러그인이 대화 창 위 여백 `porchr.opt.transcript_padding_top`을 뺀다). buffer가 하나이고 탭도 하나면 줄이 없다.

## 고르기 창

`pickers` 플러그인이 키·입력에 붙어 뜨는 창을 그린다. 무엇을 언제 보이나와 키는 porchr-ui가 갖고, 이 플러그인은 porchr-ui가 읽어 준 것을 그린다.

- **which-key 창** (창 `which_key`, 아래 오른쪽 바닥 안내 줄 위): 앞 키(`<leader>`·`g`·`z` …)를 누르고 잠깐 있으면(`porchr.opt.timeoutlen`, 300ms) 다음에 누를 수 있는 키 (`porchr.keys.pending()`): `키 → 설명`, 묶음은 `+이름`, 낮으면 여러 칸으로. 마크 글자를 기다리면(`'` `` ` ``) 마크 목록. Esc 그만두기·BS 한 키 뒤로(porchr-ui의 키). 답 창에 있는 동안은 답 창 위에 뜬다 (porchr-ui는 포커스가 있는 답 창을 떠 있는 창 위에 그린다). 눌러도 밑의 창으로 가지 않는다. 이름표: porchr-ui의 `WhichKey`, `WhichKeyGroup`, `WhichKeyDesc`, `FloatBorder`, `Dim`
- **자동완성 메뉴** (창 `completion`, 입력창 커서 줄 위, 이름 첫 글자를 바꿀 낱말 첫 글자에 맞춰): 슬래시 명령 ` /이름 (별칭)  인자 힌트  설명 첫 줄`(porchr가 맡는 명령은 뒤에 `(porchr)`), 낱말 ` 낱말  출처`, `@` 경로 ` @경로`(긴 경로는 앞을 줄인다). 고른 줄은 `PmenuSel`, 친 글과 맞은 글자는 `PmenuMatch`, 힌트·설명·출처는 `PmenuExtra`, 아래 테두리에 `고른 줄/모두`와 글 가운데 메뉴(스킬만)면 ` 스킬 `, 경로 후보의 기준 폴더가 세션 폴더와 다르면 위 테두리에 ` @ · 폴더 `. 10줄까지. 커서 자리는 porchr-ui가 그리기 전에 프레임마다 센다 (`porchr.completion().anchor`)
- **설명 창** (창 `completion_docs`): 슬래시 명령 줄에 잠깐 머물면 메뉴 오른쪽(자리가 없으면 왼쪽, 그다음 위)에 설명 전체·`인자: …`·`다른 이름: …`. `completion.docs_down`·`docs_up`으로 넘긴다
- **canvas 고르기** (`canvas.pick`, porchr-nvim `<leader>ff`, normal Ctrl+X e): 캔버스만(main 세션 폴더의 `.porchr/canvas/` 아래 `.md`, 하위 폴더·숨은 폴더까지, sub 세션은 그 main의 것), 그 폴더에서 상대 경로로. 세션 폴더의 다른 파일은 보이지 않는다: porchr-ui가 캔버스만 연다. 치면 거르고 Enter로 연다 (`canvas.open`: 대화를 보이는 window에서는 오른쪽에 나눠서, canvas window면 그 window에. `canvas.pick{ where }`로 부르면 그쪽에), `Ctrl+T`는 새 탭에 (`where = "tab"`). 파일은 `porchr.fs`로 읽는다
- **buffer 고르기** (`buffer.pick`, porchr-nvim `<leader>,`): 지금 탭의 buffer 목록, 커서는 지금 buffer, Enter는 지금 window에 (`buffer.select`)
- 메뉴는 그린 뒤 `porchr.completion.claim`으로 맡는다. 이름표: porchr-ui의 `Pmenu`, `PmenuSel`, `PmenuMatch`, `PmenuExtra`, `PmenuBorder`. 키는 porchr-ui의 `completion.*` 동작이고 조작 플러그인이 `win = "completion"`으로 묶는다
- 찾기 줄(`/` `?`)은 `statusline`이 머리줄 자리에 그린다 (위 "상태 줄")
- **고르기 창 `porchr.ui.select(items, opts, on_choice)`** (창 `ui_select`, 화면 가운데, vim.ui.select 모양): 맨 위 거르기 줄(`거르기 › `, 친 글이 든 줄만), 줄마다 칸(마지막 칸은 감는다), 커서 줄 `❯`, 아래 안내 줄과 `커서/모두`. 키: ↑↓·Ctrl+P/N 옮기기, Ctrl+D·Ctrl+U 반 화면, Home·End, Enter 고르기, Esc·Ctrl+O 그만두기(`on_choice(nil)`), BS·Ctrl+W·Ctrl+C 거르는 글 지우기. 거르기 줄이 없는 창(`filter = false`)은 `j` `k` `gg` `G`·`q`. `opts`: `prompt`(제목, 준 글 그대로), `format_item`(글 또는 칸 표), `filter`, `hint`, `empty`, `cursor`, `detail`(커서 줄의 Markdown 미리 보기를 목록 아래에), `on_move`(커서 줄이 바뀔 때), `multi`(Tab으로 여럿 고르기: 첫 칸 `✓`·`·`), `keys`(창 안 키 더하기), `col_max`(앞 칸 폭 한도, 기본 24), `key`(같은 줄을 가리는 값), `tail`(목록 끝의 동작 줄인가: `update`로 커서 줄이 없어져도 커서를 거기 두지 않는다). 돌려주는 손잡이로 `update(items, opts)`·`close()`·`is_open()`. 이름표: porchr-ui의 `PickerCursor`, `PickerPrompt`, `FloatHint`, `Dim`과 이 플러그인의 `ListBorder`(떠 있는 창 테두리 굵게)·`ListSeparator`(미리 보기 위 가름 줄)
- **고르기·목록 창의 마우스:** 누르면 그 줄로 커서, 두 번 누르면 고른다 (Enter와 같다), 바퀴는 커서를 옮긴다. 창 밖을 누르면 닫힌다 (포커스를 잃어 Esc와 같다). 그래서 고르기 창이 그리는 항목 줄은 `data = { pick = 커서 번호 }`를 단다
- **글 받는 창 `porchr.ui.input(opts, on_confirm)`** (창 `ui_input`): `opts.prompt`가 글 앞 머리, `opts.default`가 처음 글. Enter는 `on_confirm(글)`, Esc·Ctrl+C는 `on_confirm(nil)`
- 둘 다 **다른 플러그인이 덮을 수 있다** (`porchr.ui.select = function(items, opts, on_choice) … end`를 이 묶음 뒤에 읽는 플러그인이 놓으면 아래 목록 창들도 그것을 부른다). 떠 있는 동안 그 창을 연 창(입력창·대화 창·트리)은 porchr-ui가 포커스 모양 그대로 그리고, `tree`는 그리로 간 포커스(`on_ui("focus")`의 `to_modal`)를 나간 것으로 보지 않는다 (좁은 화면의 떠 있는 트리에서 `?`를 눌러도 닫히지 않는다)
- **목록 창** (porchr-ui 동작 이름 그대로 등록: 조작 플러그인·`init.lua`가 그 이름으로 묶는다):
  - `keymap.list` 키맵 목록 (`porchr.keymap.list()`, 제목에 `<leader>`가 무엇인지), `keymap.window` 지금 창에만 쓰는 키 (맨 끝에 모든 키 보기 키, 트리는 빼고)
  - `notify.history` 지난 알림 (새것부터 `N초 전  수준  글`)
  - `theme.pick` 테마 고르기: 지금 테마 줄에서 시작, 커서 줄 테마를 바로 입혀 보고 Esc는 되돌린다, Enter로 정하면 알린다 (`porchr.theme.list()`·`theme.set`, 이 porchr-ui를 닫을 때까지)
  - `flow.view` 흐름 보기: 지금 세션(sub면 그 main)이 든 흐름의 단계 줄(`●`·`① 이름`·상태·세션), 커서 줄 단계의 보고 미리 보기, Enter 그 단계 세션, Ctrl+G 그 보고 파일을 `$EDITOR`로, Ctrl+E 흐름 끝내기·끝낸 흐름 다시 열기 (끝낸 흐름은 제목에 `· 끝남`, 마지막 단계 줄에 `흐름 끝`) (`porchr.flows()`·`porchr.flow.report`·동작 `flow.edit_report`·`flow.end`, 흐름이 바뀌면 다시)
  - `session.info` 세션 정보: 거르기 없이, Enter 커서 줄의 값 복사, `y` 세션 id 복사, `r` 이름 바꾸기 (두벌식 자모도). 세션에 정한 spec이 있으면 `spec` 줄에 모델·effort와 정한 곳(`세션`·`설정 파일`), 턴 끝에 바뀜, 알린 값과 다름. 토큰 줄은 이 세션이 porchr에서 돈 턴의 토큰이다 (코어가 센다): 머리 줄에 턴 수·어림 비용 합, 모델마다 `입력 4, 출력 41, 캐시 읽기 28.6k, 캐시 쓰기 21.8k ($0.1807)` (Claude Code `/usage` 모양, 비용은 에이전트 CLI가 정가로 어림한 것이라 구독이어도 청구액이 아니다), main이면 sub 합 한 줄. 턴의 몫을 본 고리만 알리던 옛 CLI 판으로 센 턴이 있으면 `서브에이전트 빠짐`. `대화 압축` 줄은 이 porchr 세션에서 대화 맥락이 압축된 횟수 (`/compact`와 자동 압축, 이어받은 앞 대화의 것은 빼고), 상태 줄에는 도는 백그라운드 작업 수
  - `usage.view` 구독 사용량: 거르기 없이, 열 때 코어에 다시 묻고(`usage.refresh`) 바뀌면 다시 그린다
- **세션 고르기** `session.pick` (창 `session_pick`, 화면 가운데, 내장 키맵 Ctrl+O, porchr-nvim `<leader><Space>`, normal `Ctrl+X s`): 모든 세션을 폴더로 묶는다: 폴더마다 머리 줄 `~/경로` 한 번(`TreeFolder`)·묶음 사이 빈 줄, sub는 트리처럼 main의 폴더 묶음에. 묶음 안은 답을 기다리는 세션 → 턴이 도는 세션 → 최근 활동 순, 묶음끼리는 각 묶음 첫 줄의 차례 (답을 기다리는 세션이 있는 폴더가 위로). 줄은 `❯ 상태 이름 (지금)  id 8자`(이름 앞 출처 아이콘 ⑂·⤷), 커서는 머리 줄·빈 줄을 건너뛴다. 글자로 거른다(이름·폴더·id에 든 글, 대소문자 무시: 조작 모양과 상관없이 `j` `k`도 거르는 글. 거르는 중에도 묶음 그대로, 맞는 줄이 없는 묶음은 빠진다), Enter 그 세션으로(`session.switch`), `Ctrl+T` 그 세션을 새 탭에(`tab.new{ session }`), Esc·Ctrl+O 닫기, ↑↓·Ctrl+P/N·Ctrl+D/U·Home·End, BS·Ctrl+W·Ctrl+C 거르는 글 지우기
- **최근 세션** `session.recent` (창 `session_recent`, 시작 화면 `r`): 모든 세션을 폴더로 묶지 않고 최근 활동 순으로 (맨 위가 직전 세션, 답을 기다리는 세션을 앞으로 올리지 않는다), 줄마다 뒤에 폴더. 거르기·Enter·`Ctrl+T`와 다른 키는 세션 고르기와 같다
- **세션 찾기** `search.sessions` (창 `session_search`, 내장 키맵·normal Ctrl+F, porchr-nvim `<leader>sg`): 위에 `찾기 › ` 입력 줄, 아래 결과 줄 `❯ 시각  세션 이름  종류  앞뒤 글`(찾은 말은 `Search`, 서브에이전트 안쪽은 종류 앞 `↳`). 치고 150ms 멈추면 porchr-ui가 코어 색인에서 찾는다(`porchr.fetch("search")`, 늦게 온 옛 답은 버린다), Ctrl+T 이 폴더 아래만 ↔ 모든 세션, 말이 세션 id 앞 4글자 이상이면 그 세션 줄이 맨 위, Enter 그 결과로(`search.go`: 다른 세션이면 바꾼 뒤 그 블록). 닫아도 말·결과·커서는 남아 다시 열면 그대로다 (오류였거나 색인 중이었거나 범위의 폴더가 바뀌었으면 다시 찾는다). 창보다 긴 말은 앞을 `…`로 자른다. `search.sessions_word`(커서 낱말로)는 porchr-ui가 말을 만들어 `search.sessions{ text }`를 부른다
- **보낸 글 찾기** `search.history` (창 `history_search`, porchr-nvim `<leader>si`, normal Ctrl+R): 사용자가 보낸 글에서 찾는다 (`porchr.fetch("prompt_history")`: 코어가 받은 글만, 다른 세션·에이전트가 보낸 글은 없다). 위에 `찾기 › ` 입력 줄, 아래 줄 `❯ 시각  세션 이름  글`(여러 줄 글은 줄바꿈 자리에 `↵`), 지금 세션의 글이 먼저 새 것부터. 열면 바로 묻고 치고 150ms 멈추면 그 말로 다시 묻는다 (세션 찾기와 같은 뜻, 늦게 온 옛 답은 버린다). 제목에 범위와 수, Ctrl+T 다음 범위(모든 세션 → 이 폴더 → 이 세션, 처음은 모든 세션), Enter 입력창에 넣기(`input.set`: 보내지 않는다, 실행 취소 한 번으로 그 앞 글. 그 글에 붙여 보낸 그림도 같은 번호로 붙는다: 파일이 없으면 알린다. 입력창에 붙어 있던 그림은 그 글의 그림으로 바뀐다, 그림 없이 보낸 글이면 뗀다), Esc 닫기. 열 때마다 처음 범위·빈 말로
- **이름 바꾸기** `session.rename` (창 `session_rename`, porchr-nvim `<leader>bR`, normal `Ctrl+X r`, 인자 없이 지금 세션, `{ id }`면 그 세션: 트리 `r`·세션 정보 `r`): 한 줄, 제목에 세션 id 8자, 아래 안내. Enter 바꾸기(`session.title.set`: 그대로면 아무것도 하지 않는다, 사용자가 정한 이름을 비우면 자동 이름으로), Esc·Ctrl+C 그만두기. 글 편집 키는 porchr-ui의 글 받는 줄 (←→·Home·End·Ctrl+A/E·Ctrl+W·Ctrl+U·Alt+BS·Del)
- **에이전트 골라 새 세션** `session.new_agent` (`porchr.ui.select` 창, porchr-nvim `<leader>fA`·normal `Ctrl+X g`): 코어가 띄울 수 있는 에이전트마다 한 줄 (이름, 판, `기본`·`찾지 못함`·`로그인 안 됨`), 기본 에이전트가 맨 위이고 커서는 그다음 줄, 찾지 못한 것은 맨 아래. Enter는 지금 세션의 폴더에 그 에이전트의 새 세션. 그 에이전트의 권한 모드를 아직 고르지 않았으면 처음 실행 창이 이어서 뜬다. 찾지 못한 CLI면 열지 않고 알린다
- **폴더 골라 새 세션** `session.new_folder` (창 `session_folder`, 트리 `A`·porchr-nvim `<leader>fN`·normal `Ctrl+X N`): 위에 `폴더 › ` 입력 줄, 처음엔 세션을 연 폴더가 최근 순(`세션 n개`·`지금 세션 폴더`), 치면 거른다. `/` `~` `.`로 시작하면 경로: 그 폴더(맨 위)와 아래 폴더, 이름은 NFC로 맞추고, 숨은 폴더는 `.`으로 쳤을 때만, 200줄까지. Tab은 셸처럼 채운다 (겹치는 앞부분 → 하나뿐이면 그 폴더 + `/` → 커서 줄 폴더로 들어가기), Enter 그 폴더에 새 세션(`session.new{ cwd }`: 없는 폴더는 만들지 않고 알린다, 창은 남는다). 폴더는 porchr-ui가 읽어 준다 (`porchr.fs.realpath`·`is_dir`·`dir`, `porchr.str.nfc`). 붙여 넣은 글의 끝 줄바꿈은 뗀다 (글 받는 줄 `on_paste`)
- **에이전트 세션 이어받기** `session.adopt` (창 `session_adopt`, porchr-nvim `<leader>fa`, normal `Ctrl+X A`): 열 때 porchr-ui에 그 CLI 기록의 세션 목록을 묻는다 (`porchr.fetch("agent_sessions")`). `{ text }`(입력창 `/resume <글>`)면 그 글로 거른 채 연다. 지금 세션의 폴더와 그 아래가 먼저, 줄마다 `이름  폴더 · 고친 때  porchr <가진 세션>|열림 pid …`, 아래 커서 줄 자세히 네 줄. Enter: 가진 porchr 세션이 있으면 그리로, 아니면 이어받는다(`session.adopt_id`), 맞는 줄이 없으면 친 글을 id·이름으로. 이어받는 동안 `이어받는 중: …`이고 Enter를 받지 않는다. 창이 그 이어받기를 기다리는 동안만 답이 화면을 옮긴다 (닫았거나 보는 세션이 바뀌었으면 알리기만). porchr 밖에서 열려 있으면 porchr-ui의 충돌 창(`session.adopt_conflict`: y 닫은 뒤 다시·f fork·n 그만)
- **휴지통** `trash.view` (`porchr.ui.select` 창, porchr-nvim `<leader>ft`, normal `Ctrl+X z`): 지운 세션을 지운 때가 늦은 것부터. 줄마다 지운 때·크기·폴더·이름 (sub였으면 `(sub)`), 제목에 수와 전체 크기. Enter는 되살려 그 세션으로 가고, `Ctrl+R`은 되살리기만 하고 창을 그대로 둔다. `Ctrl+E`는 커서 줄을 영구히 지우고, 맨 아래 줄은 휴지통을 비운다: 둘 다 늘 porchr-ui의 확인 창을 거친다. 목록은 창을 열 때와 바꾼 뒤마다 읽는다 (`porchr.fetch("trash")`)
- **porchr가 맡는 슬래시 명령** (`pickers/lua/porchr_code/pickers/slash.lua`, `porchr.slash.register`): porchr는 Claude Code를 `-p`로 띄워서 터미널의 화면 명령 여럿은 거기서 Claude Code의 `Unknown command`다. 그중 porchr에 기능이 있는 것을 그 동작으로 잇는다: 입력창에서 보내면 porchr-ui가 Claude에 보내지 않고 porchr 동작을 부른다 (턴 중에도). 슬래시 메뉴에는 설명 끝에 `(porchr)`로 보이고 설명 창에 porchr가 맡는다고 적힌다. 같은 이름의 Claude 명령은 가린다. 명령 뒤 글은 "글"이 적힌 명령만 받는다: 다른 명령 뒤에 글이 있으면(`/plan 계획 세워줘`) 그대로 Claude에 간다. 이 표에 없는 명령은 바꾸지 않고 Claude에 간다

  | 명령 | porchr 동작 |
  |---|---|
  | `/model [모델]`·`/effort [단계]` | 모델·effort·권한 모드 창 (`session.spec`, 아래), 글: 처음 골라 둘 값 |
  | `/plan` | 권한 모드 plan (`session.spec.set`) |
  | `/login` | 이 세션의 에이전트 CLI 로그인 (`agent.login`, `porchr login`) |
  | `/status` | 세션 정보 (`session.info`: spec, 에이전트 판·로그인) |
  | `/resume [글]` (`/continue`) | Claude Code 대화 이어받기 (`session.adopt`), 글: 처음 거르는 글 |
  | `/branch` | 이 세션 fork (`session.fork`) |
  | `/tasks` (`/bashes`) | 백그라운드 작업으로 (`tasks.jump`) |
  | `/help` | 키맵 목록 (`keymap.list`) |
  | `/exit` (`/quit`) | porchr-ui 닫기 (`quit`, 그 뒤 코어가 할 일은 코어 설정 `[core] on_ui_quit`대로: porchr-ui 안내서) |
- **모델·effort·권한 모드** `session.spec` (창 `session_spec`, porchr-nvim `<leader>bm`, 입력창 `/model [값]`·`/effort [값]`: porchr-ui가 Claude에 보내지 않고 이 창을 연다, 턴 중에도): 지금 값·spec·다름·턴 끝에 바뀜은 머리줄이 보인다. **에이전트마다 영역이 하나씩** 있다: 코어가 띄울 수 있는 에이전트가 모두 나오고, 처음 커서는 지금 세션의 에이전트(세션이 없으면 기본 에이전트)의 지금 모델이다. 영역의 차례는 옵션 `porchr.opt.agent_order` (`~/.config/porchr/init.lua`, 에이전트 이름 목록. 기본 `{ "claude", "codex", "antigravity", "grok" }`, 그 밖의 에이전트는 이름순): 적은 것이 적은 차례로 먼저 오고 나머지는 기본 차례로 뒤에 온다. 예: `porchr.opt.agent_order = { "grok" }`이면 Grok이 맨 위. **다른 에이전트의 줄에서 `Enter`는 새 세션이다**: 세션의 에이전트는 바뀌지 않으니, 지금 세션의 폴더에 그 모델·effort·권한 모드로 새 세션을 만들어 지금 window에 연다 (보던 세션은 그대로, 안내 줄 맨 앞이 `Enter 새 세션 (Grok)`으로 바뀐다. 세션이 없으면 모든 줄이 그렇다). 그 줄의 effort·권한은 그 에이전트가 받는 것이고 `(고르지 않음)`에서 시작한다: 고르지 않은 칸은 설정대로이고, 권한 모드를 정한 적이 없는 에이전트면 만든 뒤 묻는다. 로그인하지 않은 에이전트는 모델 대신 `로그인` 줄이 있다 (`Enter`는 그 에이전트로 로그인). CLI를 찾지 못한 다른 에이전트는 나오지 않는다. 맨 위는 **Pinned**, 에이전트 영역(`Claude` …)과 같은 층이다: 설정 파일 `[[pinned]]`에 이름을 붙여 둔 spec (`porchr.pinned()`, 적은 차례), 왼쪽 이름, 오른쪽 `모델 이름·effort·권한 모드` (적은 칸만. 모델은 그 CLI가 알린 목록에 있으면 표시 이름, 아니면 적은 값 그대로, `default`는 `manual`로). 다른 에이전트의 항목을 고르면 그 spec으로 새 세션이다. 코어가 모르거나 CLI를 찾지 못한 에이전트의 항목은 흐리게 보이고 고를 수 없다 (커서가 건너뛴다). Pinned 줄에서는 effort·권한 줄이 그 항목의 값이고 (적지 않은 칸은 지금 값) effort·권한 키로 바뀌지 않는다. `Enter`는 그 항목의 칸 가운데 지금과 다른 칸만 보낸다 (모델·effort는 세션 spec과, 권한은 지금 모드와 맞댄다. 다른 것이 없으면 닫기만). 거르는 글은 Pinned 줄의 이름·값도 거르지만, 거르는 글이 바뀌면 커서는 지금 에이전트의 맞은 첫 모델로 간다 (없으면 다른 에이전트의 것, 다른 줄이 남지 않았을 때만 Pinned 줄): 거르다 `Enter`로 Pinned 항목이 뜻하지 않게 골라지지 않는다. 지금 에이전트의 모델 목록이 아직 없으면 처음 커서가 다른 에이전트의 줄이나 Pinned 줄에 서고, 움직이지 않고 `Enter`면 닫기만 한다 (그 줄을 누르면 고른 것). `/model <Pinned 이름>`이나 `/model <다른 에이전트의 모델 값>`은 그 줄에 커서를 두고 열고 `Enter`로 정한다. `[[pinned]]`가 없으면 Pinned 영역도 없다. 에이전트 이름 머리 줄(`Claude`) 아래 줄마다 모델 이름과 설명 (지금 에이전트는 `porchr.models()`, 다른 에이전트는 `porchr.agents()`의 `models`: 그 CLI가 알린 차례). 별칭(그 값이 가리키는 모델 id가 따로 있다: `default`·`opus`·`sonnet` …)은 늘 보이고, 판(값이 곧 그 CLI가 알린 모델 id: `claude-opus-4-8` …)은 감춰 두고 `+ 판 9개 더`로 수만 보인다 (가르는 것은 이름이 아니라 값과 `resolved_model`이다). spec·받은 값·처음 커서의 모델이 판이면 감춰도 그 줄은 보인다. 아래에 커서 모델이 받는 effort (고른 것은 `[ ]`와 머리줄의 effort 색 `Effort*`, 받지 않는 모델이면 그렇다고)·권한 모드 줄 (머리줄과 같은 글리프·이름·색 `⏸ manual`·`⏵⏵ auto` …, 바꾸면 `⏸ manual → ⏵⏵ acceptEdits`). 거르기는 조작마다 다르다: **porchr-nvim 조작**은 거르기 줄 없이 열고 `Ctrl+F`로 켜고 끈다 (끄면 거르는 글은 지운다). 거르기 줄이 없으면 `j` `k` 모델, `h` `l` effort (한글 상태의 `ㅓ` `ㅏ` `ㅗ` `ㅣ`도), `gg` `G` 맨 위·아래, `H` 판 보이기·감추기, `q` 닫기. **다른 조작**(normal, 조작 플러그인 없음)은 Claude Code처럼 치면 거른다 (판은 글자로 찾는다). 거르는 글은 이름·값·설명으로, 판까지 거르고 (에이전트 이름의 앞부분을 세 글자부터 치면 그 영역 모두), 지금 에이전트의 목록에 똑같은 값이 없으면 친 글이 `(입력한 값)` 줄로 그 영역 맨 아래에 온다 (거르다 `Enter`는 맞은 첫 모델로, 맞는 모델이 없으면 그 줄 하나). 늘 되는 키: `↑` `↓` 모델, `←` `→` effort (그 모델이 받는 단계만), `Tab` `Shift+Tab` 권한 모드 (Claude Code Shift+Tab 차례: manual·acceptEdits·plan·bypassPermissions·auto. Claude Code가 `default`로 알리는 모드는 그 CLI가 받는 이름 `manual`로 보이고 보낸다), `Enter` 정하기, `Esc` 닫기. `Enter`는 바꾼 칸만 `session.spec.set`으로 보낸다 (바꾼 것이 없으면 닫기만). 보내는 동안 `보내는 중…`, 코어가 받으면 닫고 (일부 칸만 됐으면 porchr-ui가 된 칸과 안 된 칸을 까닭과 같이 주의 알림 하나로 알린다) 거절하면 그 글을 창에 보인다. `/model sonnet`처럼 값을 붙이면 그 모델에 커서를 두고 연다 (목록에 없으면 거르는 줄에 그 글, 커서는 입력한 값 줄). 에이전트에 가는 때(쉬면 바로, 턴 중이면 그 턴이 끝난 뒤, 떠 있지 않으면 다음에 띄울 때)와 결과는 대화 창의 접힌 spec 블록(`▸ spec: …`, 펴면 Claude Code의 `/model` 기록 줄도)에 보인다. **로그인 안 됨·CLI 없음** (`porchr.agents()`, 코어가 뜰 때 뒤에서 확인한 에이전트 CLI 상태): 지금 에이전트에 로그인하지 않았고 고를 다른 에이전트도 없으면 창 전체가 로그인 안내다 (로그인 전에는 모델·effort·권한을 고르는 뜻이 없다): `Enter`는 창을 닫고 로그인 (동작 `agent.login`, 묶은 키가 있으면 그 키도 보인다), 셸에서는 `porchr login`. 열 때 코어에 로그인을 다시 묻는다 (`porchr.fetch("agent_check")`, 그동안 `로그인을 다시 보는 중…`): 그사이 로그인했으면 받은 값 그대로 목록으로 바뀐다. 지금 에이전트의 CLI를 찾지 못했고 고를 다른 에이전트도 없으면 창 전체가 `Claude Code(claude)를 찾지 못했다` 안내다 (설치했는지, 코어의 PATH에 있는지). 상태를 모르면(확인 전, 옛 코어) 목록. 에이전트마다의 모델 목록을 주지 않는 옛 코어면 지금 에이전트의 영역만 있다
- **처음 실행 창** (창 `setup`, porchr-ui가 켤 때·`setup.permission`으로 연다): `porchr.setup.get()`을 화면 가운데에 그리고 `porchr.setup.claim`으로 맡는다. manual → auto → bypass, 처음엔 고른 줄이 없다, bypass 아래 Claude Code 경고 원문(`SetupWarnTitle`, 테두리는 `SetupBorder`), 낮으면 안내 글·빈 줄부터 빼고 다 안 들어가면 까닭과 Esc만. ↑↓·Ctrl+N/P·1~9 고르기, Enter 정하기(`porchr.setup.answer`: porchr-ui가 지킨다, 받지 않으면 그 까닭을 알린다), Esc는 아무것도 기억하지 않고 닫는다(`porchr.setup.close`). 바닥 안내 줄은 그 뒤를 porchr-ui가 알린 대로(`esc`) 보인다: 답도 설정 파일 값도 없으면 다음에 다시, 켤 때의 조작 쪽은 이번에는 건너뛰기(조작은 처음 실행에만 묻는다), 그 밖에는 바꾸지 않고 닫기. 창이 떠 있는 동안 키는 모두 이 창으로 온다
- 같은 창의 **조작 고르기** (`kind = "keymap"`: 처음 실행이면 권한 모드 앞에, 또는 `setup.keymap`으로): 깔린 조작 플러그인을 이름 차례로 그 매니페스트의 설명과 같이(없으면 조작 모양 이름), 처음엔 고른 줄 없이, 답에 `(지금)`, `--plugin`·`[ui] plugins`가 이기면 그 알림. 키는 같다. Enter면 답을 남기고 porchr-ui가 그 플러그인으로 다시 읽는다 (이 창의 Lua 상태는 버린다)
- 세 창(세션 고르기·세션 찾기·이름 바꾸기)·폴더 고르기·이어받기 창과 `porchr.ui.select` 창은 보는 세션이 바뀌거나 포커스가 나가면 그만둔다. 열었는데 포커스를 받지 못했으면(사용자 키가 아닌 길로 열려 답을 기다리는 답 창이 포커스를 지켰다) 다음 고리에 그만둔다. 거르는 줄은 늘 끝에 쓴다 (←→는 꾸밈 키가 붙어도 커서를 옮기지 않는다, BS는 끝 글자 모음 하나), 대소문자 무시는 유니코드 (`porchr.str.lower`). 이름표: porchr-ui의 `PickerCursor`, `PickerPrompt`, `FloatHint`, `Dim`, `Search`, `Warn`, `StateRunning`·`StateIdle`·`StateExited`, `TreeCurrent`와 이 플러그인의 `ListBorder`, `PickerWaiting`(답 대기 수 굵게), `PickerCurrent`(지금 세션 이름 굵게)
- 이 플러그인이 없으면(`[ui] disable = ["porchr-code.pickers"]`) which-key 창이 없고 (키는 같다), porchr-ui가 최소판 자동완성 메뉴를 그린다: 같은 줄·자리, 색 없이 (고른 줄 뒤집기, 맞은 글자 굵게, 힌트 흐리게), 설명 창 없이. 목록 창과 세션 고르기·세션 찾기·이름 바꾸기·폴더 고르기·이어받기·모델 창도 없다: 그 키는 등록한 플러그인이 없다고 알린다 (`porchr.ui.select`도 없다). 처음 실행 창은 porchr-ui의 최소판 (같은 글·키, 색 없이)

## normal 조작

`keymap/` (`kind = "keymap"`, `style = "normal"`): 글을 받는 모드 `chat` 하나(이름표 없음: 입력창 제목에 모드가 없다)라 바로 입력한다. 키는 Claude Code 2.1.328 기본 키를 따르고, Claude Code에 없는 porchr 기능은 Ctrl+X 묶음에 둔다 (Claude Code도 Ctrl+X를 앞 키로 쓴다). porchr-ui 처음 실행 창에서 고르거나 `porchr setup --keymap porchr-code.keymap`, 또는 `[ui] plugins = ["porchr-code.keymap"]`.

| 어디서 | 키 |
|---|---|
| 입력창 | Enter 보내기, Esc 턴 멈추기(턴 중에만: 진행 줄에 `Esc to stop`), Shift+Tab 다음 권한 모드, 빈 입력창의 `?` 키맵 목록(글이 있으면 `?` 글자), 첫 줄의 ↑ 앞 보낸 글·불러오는 중 마지막 줄의 ↓ 뒤 보낸 글(이 세션 다음 같은 폴더의 다른 세션 글, 가장 새 글을 지나면 쓰던 글로: 여러 줄 글의 가운데에서는 줄 이동), Ctrl+R 보낸 글 찾기, Tab 흐린 글 받기, Ctrl+Space 자동완성 열기, Ctrl+K·Ctrl+U 줄 끝·앞까지 지우기, Alt/Shift+Enter·Ctrl+J 줄바꿈, Ctrl+V 클립보드 그림 붙이기(`[Image #1]`. 글은 터미널 붙여넣기 Cmd+V, 터미널에 끌어 놓은 그림 파일도 붙는다. 터미널이 붙여넣기 이벤트를 하면(Ghostty 1.4.0 이상, tmux 안이면 `focus-events on`) Cmd+V로도 화면 갈무리·Finder에서 복사한 그림 파일이 붙는다: porchr-ui 안내서 "질문에 그림"). 자동완성 메뉴: ↑↓·Ctrl+P/N, Tab 고르고 넣기, Enter 넣기(고른 것이 없으면 보내기), Esc 닫기 |
| 어디서나 | Ctrl+C 글 지우기 → 턴 멈추기 → 두 번 누르면 나가기 (트리 등 다른 창에서는 입력창으로 돌아가기만, 답 창에서는 턴 멈추기, 시작 화면에서는 두 번 누르면 나가기), Ctrl+D(빈 입력창·시작 화면에서만) 두 번 누르면 나가기, Ctrl+G `$EDITOR`로 편집, Ctrl+L 입력 지우기, Ctrl+O 대화 창 ↔ 입력창, Ctrl+F 세션 찾기, Ctrl+T 세션 트리 |
| Ctrl+X 다음 | `s` 세션 고르기, `n` 새 세션, `N` 폴더 골라 새 세션, `g` 에이전트 골라 새 세션, `u` sub 세션, `f` fork, `A` 에이전트 세션 이어받기, `r` 이름 바꾸기, `i` 세션 정보, `y` 세션 id 복사, `d` 세션 지우기, `z` 휴지통 (지운 세션 되살리기·비우기), `Q` 에이전트 프로세스 닫기 (기록은 남고 다음 글이 다시 띄운다, 턴 중·백그라운드 작업이 남았으면 묻는다. 한글 상태 ㅃ), `o` 바로 전 세션, `[` `]` 이 탭 buffer 목록의 앞·다음(세션의 대화·canvas), `e` canvas 열기, `E` 에이전트가 마지막으로 쓴 캔버스 열기 (`canvas.open_last`: 캔버스 알림이 이 키를 보인다), `Tab` 다음 window, `q` window 닫기, `+` 새 탭, `{` `}` 앞·다음 탭, `1`~`9` 그 번호의 탭, `x` 탭 닫기 (Ctrl+Tab은 Ghostty가, Cmd 키는 터미널이 가져간다), `a` 답 창으로, `w` 답 대기 세션으로, `c` 턴 멈추기, `b` 백그라운드 작업, `j` 도는 sub, `v` 흐름 보기, `h` 흐름 넘기기, `t` 작업 과정 숨기기/보이기 (턴의 사용자 글과 마지막 에이전트 글 사이를 줄 없이 뺀다, 턴 끝 줄은 남는다), `T` 테마 고르기, `I` 입력창 켜기/끄기, `l` 지난 알림, `U` 구독 사용량, `p` 권한 모드 다시 고르기, `k` 조작 플러그인 다시 고르기, `L` 에이전트 로그인(`porchr login`, 이 세션의 에이전트로: Claude Code의 `/login`은 porchr 안에서 막힌다. 화면을 넘겨 돌리고 Enter로 돌아온다), `?` 키맵 목록, `R` 코어 다시 붙기, Ctrl+E `$EDITOR`, Ctrl+C 나가기 (Claude Code의 Ctrl+X Ctrl+K는 없다고 알리기만) |
| 시작 화면 | `f` 세션 찾기, `c` 캔버스 찾기, `s` Restore, `r` 최근 세션, `n` 새 세션 (띄운 폴더에 바로 연다), `/` 세션 글 찾기, `e` 세션 트리 (Ctrl+T도), `q` 나가기: porchr-nvim과 같은 글자 |
| canvas window | ↑↓·`j` `k` 한 줄, Space·`b`·PgDn PgUp 쪽, Esc·`q`·Ctrl+C 입력창으로 |
| 대화 창 | ↑↓·`j` `k`·Ctrl+N 블록, `g` `G`·Home End 맨 위·아래, Space·`b`·PgDn PgUp·Ctrl+D Ctrl+U·Ctrl+F 쪽, Enter 펼치기/접기(그림이 붙은 질문이면 그림 갤러리), → ← 전부·한 단계 (이미 접혔거나 접을 수 없는 블록의 ←는 그 블록이 든 작업 과정을 한 줄 `⋯ 작업 과정 · 도구 3 · …`로 접고, 그 줄의 Enter·→는 편다), Ctrl+E 모든 블록·작업 과정 펴기 ↔ 접기, `y` 블록 원문 복사(시스템 클립보드에도), `[` `]` 턴, Esc·`q`·Ctrl+C 입력창으로 |
| 마우스 | 누르면 입력창은 그 글자로 커서, 대화 창은 그 블록, 트리·목록 창은 그 줄. 두 번은 낱말, 세 번은 줄, 끌면 누른 창 안에서 고르고 **놓을 때 클립보드로 복사한다** (알림. 고른 채 남길 모드가 없다). 바퀴는 마우스 밑 창으로 가서 3줄씩 (`porchr.opt.mousescroll`). 대화 창의 링크(링크 글·보이는 주소·표 안 링크 글)는 누르면 porchr-ui가 연다: macOS Ghostty·Warp는 그냥 클릭(Cmd+클릭도), 그 밖은 Ctrl·Alt+클릭, 두 번 누르기 시간(0.5초) 뒤에 (끄기는 `porchr.opt.mouselinks = false`). 터미널 자체로 고르려면 Shift+끌기 |

묶지 않은 것: Ctrl+h/j/k/l 창 이동(여기서는 입력 편집 키다: Ctrl+T·Ctrl+P·Ctrl+O·Esc와 마우스로 옮긴다), 실행 취소 Ctrl+_ (porchr-ui의 실행 취소는 INSERT 한 번 단위라 모드 없는 입력에 맞지 않는다), Claude Code의 치워 두기 Ctrl+S·모델 고르기 Alt+P (porchr에 아직 없다). 보낸 글 찾기 창의 범위는 Claude Code의 Ctrl+S가 아니라 porchr의 다른 찾기 창과 같은 Ctrl+T. 답 창 키는 `ask` 것이라 조작 모양과 상관없다. 한글 입력 상태면 입력창 밖의 글자 키와 Ctrl+X 다음 키는 같은 자리 영문 키로 읽는다(`ㅂ` = `q`), 입력창에서는 한글 그대로. nvim의 "normal" 모드에 묶은 키(사용자 `init.lua`, 다른 플러그인)는 모드 이름이 `chat`이라 여기서 먹지 않는다

## 답 창

`ask` 플러그인이 권한 요청·질문(AskUserQuestion)·계획 승인·흐름 넘기기(사용자의 문)·잡아 둔 우편함 글의 답 창(창 `permission`, 대화 창과 입력창 사이, 내용만큼 화면의 60%까지)을 그린다. 기다리는 요청은 `porchr.asks()`로 읽고 맨 앞 요청을 `porchr.ask.claim`으로 맡으며, 답은 `porchr.ask.respond`·`porchr.ask.edit_report`로 간다 (코어가 받아 기록에 남긴다).

- **키:** ↑↓·Ctrl+P/N 고르기(porchr-nvim이면 `j` `k`도), 숫자 바로 답, Enter 확정, Esc 나가기(요청은 기다린다, Tab이나 `<leader>aa`로 돌아온다), ←→ 질문 사이, Space 여럿 고르기 질문에서 체크, PgUp/PgDn 긴 계획·보고·글 넘기기, Home·End. **글자 키는 답이 아니다.** 답 창이 받지 않는 키(leader Space, Tab, Ctrl+h/j/k/l …)는 조작 플러그인으로
- **쓰기:** "거절하고 할 말 쓰기…"·"직접 쓰기…"와 글·수 질문은 답 줄 아래에 글 받는 칸 (Enter 보내기, Esc 줄 고르기로, Ctrl+C 지우기)
- **porchr-ui가 지키는 것:** 어느 답 창 플러그인이든 답 창이 요청을 고른 답 줄이 보이게 보일 때만 답을 받는다 (이 플러그인은 고른 줄을 창 커서로 알린다). 요청이 보인 뒤 0.3초 안의 답과 그 0.3초 안에 키를 눌렀으면 그 뒤 첫 확정, 답 창이 받지 않은 글자 키 바로 뒤의 Enter(한글 상태 ㅛ+Enter)는 받지 않고, 답은 사용자가 누른 키·마우스로만 (답 창이 까닭을 보인다). 요청이 오면(입력창이 비어 있을 때) 답 창으로 포커스를 옮기는 것과 답 창에서 나가기(Esc는 `ask.leave`)도 porchr-ui다
- **이 창이 맨 앞 요청을 보이지 않으면** (이 플러그인이 꺼졌거나 고장 났다, 창이 숨었거나 자리가 없다, 다른 요청을 맡았다) porchr-ui의 최소판 답 고르기가 그 위에 뜬다: 같은 줄·글 받는 칸·키, 색 없이 (떠 있는 동안 이 창의 키는 그것에 간다: `j` `k`는 최소판의 답 줄)
- **이름표:** porchr-ui의 `AskBorder`·`AskSelected`·`AskHint`·`Asking`·`Warn`·`Dim`과 이 플러그인의 `AskBorderFocused`(답 창에 있을 때의 테두리, 기본은 `AskBorder` + 굵게)
- 답 줄과 키 규칙은 `lua/porchr_code/ask/model.lua`
- 이 플러그인이 없으면(`[ui] disable = ["porchr-code.ask"]`) porchr-ui의 최소판 답 고르기

## 확인 창

porchr-ui의 동작이 되돌리기 어려운 일 앞에서 여는 확인 창(세션 지우기, 흐름 넘기기, 이어받기·보내기 충돌)을 화면 가운데에 그린다 (창 이름 `confirm`). 제목·설명 줄·안내 줄은 porchr-ui의 글이고(`porchr.confirm.get()`), 예를 고르면 할 일도 porchr-ui가 갖는다. 키는 모든 조작 모양에 같다:

| 키 | 하는 일 |
|---|---|
| `y` `Y` `ㅛ` `Enter` | 예 |
| `n` `N` `ㅜ` `q` `ㅂ` `Esc` | 아니오 |
| `m` `M` `ㅡ` / `f` `F` `ㄹ` | 둘째 갈래가 있을 때만: sub가 딸린 main 지우기의 main만 / 이어받기·보내기 충돌의 fork |

- 폭은 화면 폭 - 4를 20~64칸으로, 설명 줄은 접는다. 테두리·제목은 이름표 `ConfirmBorder`, 안내 줄은 `FloatHint`
- 확인 창이 떠 있는 동안 키는 모두 이 창으로 온다 (porchr-ui가 보낸다: 묶지 않은 키는 삼킨다). porchr-ui가 예를 받지 않으면(막 뜬 창, 다 보이지 않는 창) 그 까닭을 알림으로 보인다. 글이 다 들어가지 않는 낮은 화면이면 이 창은 그리지 않고 porchr-ui의 최소판이 뜬다 (예는 받지 않는다)
- 이 플러그인이 없으면(`[ui] disable = ["porchr-code.confirm"]`) porchr-ui의 최소판 확인 창 (같은 글·키, 색 없이)

## 알림

**알림 창:** porchr-ui와 플러그인의 알림(`porchr.notify`)을 대화 창 오른쪽 위에 띄운다 (창 이름 `notice1`~`notice3`). 새것이 위에 셋까지, 테두리 색은 수준마다 `Notify`(정보)·`NotifyWarn`(주의)·`NotifyError`(오류)이고 주의·오류는 테두리에 제목이 붙는다 (아이콘 세트의 `NotifyWarn`·`NotifyError` 글리프). 네 줄이 넘는 글은 넷째 줄 끝에 `…`. 떠 있는 시간(정보·주의 5초, 오류 8초)은 porchr-ui가 정하고, 기록(`debug`)은 띄우지 않는다. 맨 위 층이라 고르기·목록·이름 바꾸기 창 위에 뜬다 (확인·처음 실행 창 밑, 보이는 답 창과 겹치면 porchr-ui가 그동안 그리지 않는다). 띄울 칸이 없는 낮은(6줄 아래)·좁은(24칸 아래) 화면에서 온 알림은 맡지 않아 porchr-ui가 맨 아래 줄 끝에 보인다. 이 플러그인이 없으면 porchr-ui가 새 알림 하나를 창 없이 맨 아래 줄 끝에 보인다

데스크톱 알림을 언제·어떤 글로 낼지는 `notify` 플러그인이 정하고, 내보내기(벨·OSC 9·OSC 777, tmux 안이면 감싸기)는 porchr-ui가 한다 (`porchr.desktop_notify`). 방법은 설정 파일 `[ui] notify`다.

사용자가 볼 일이 있을 때만 알린다. 종류마다 설정 파일 `[ui]`에서 켜고 끈다:

| 종류 | 설정 (기본) |
|---|---|
| 답 대기 (권한 요청·질문·계획 승인·잡아 둔 글) | `notify_wait` (켬) |
| 사용자가 보낸 글로 연 턴의 끝 (porchr-ui·`porchr prompt`·`porchr send`) | `notify_turn_end` (켬) |
| 다른 porchr 세션이 보낸 글로 연 턴의 끝 (main이 띄운 sub의 턴, `session_send`, sub의 끝 보고를 받은 main의 턴) | `notify_message_turn_end` (끔) |
| 흐름 넘기기로 연 턴의 끝 (다음 단계의 첫 턴) | `notify_flow_turn_end` (끔) |
| 에이전트가 스스로 연 턴의 끝 (백그라운드 작업이 끝났다는 알림을 받았을 때 등) | 알리지 않는다 |

- **어느 세션:** 설정 파일 `[ui] notify_scope = "this"`(기본)면 보는 세션 것만, `"all"`이면 모든 세션 것. `"all"`이어도 종류 설정은 그대로다 (다른 세션이 보낸 글로 연 sub의 턴 끝은 `notify_message_turn_end`를 켜야 알린다)
- **답 대기:** 새로 생긴 권한 요청 `권한 요청: <도구 제목>`, `질문: <질문>`, `계획 승인`, `잡아 둔 글: <제목>` (설정 `lang`을 따른다). porchr-ui가 처음 붙을 때 이미 기다리던 것은 알리지 않는다 (다시 붙거나 목록을 다시 읽을 때 그사이 생긴 것은 알린다). 다른 세션의 답 대기는 설정과 상관없이 porchr-ui 알림 창에도 (`다른 세션이 답을 기다린다: … (Ctrl+G 가기)`, `session.next_waiting`에 묶인 키)
- **턴 끝:** 턴이 끝나면 `턴이 끝났다`, 오류로 끝나면 `턴이 오류로 끝났다`, 에이전트가 턴 도중에 끝나면 `에이전트가 턴 도중에 끝났다` (설정 `lang`을 따른다). 사용자가 멈춘 턴, 이 화면에서 프로세스를 닫아(`session.close_agent`) 끝난 턴, 글을 보내지 못해 턴 없이 쉼으로 돌아온 것은 알리지 않는다. 에이전트의 글은 넣지 않는다. porchr-ui가 알려 준 턴을 마친 세션(`on_ui("sessions")`의 `ended`: 끝난 때의 값)으로 가르므로, 끝나자마자 다음 턴이 이어져도, 세션을 다시 띄울 때 다시 받는 지난 이벤트와 상관없이 한 번
- **백그라운드 작업이 남으면 미룬다:** 잘 끝난 턴인데 그 세션에 백그라운드 작업(백그라운드 명령·하위 에이전트)이 남았으면 그때는 알리지 않고, 그 세션이 턴 밖이고 작업이 없어졌을 때 `턴과 백그라운드 작업이 끝났다`를 한 번 (작업 끝을 받은 에이전트가 스스로 연 턴이 그사이 돌아도). 그사이 알릴 턴이 또 끝나면 그것으로 바뀐다. 오류로 끝남·에이전트가 끝남은 바로 알린다. 미룬 채 세션이 끝남(프로세스를 닫았다·에이전트가 죽었다·코어가 다시 떴다)·지우는 중이 되면 알리지 않는다 (작업이 다 끝난 것이 아니라 같이 끝났다)
- **sub에 맡긴 일도 기다린다** (`notify_message_turn_end`를 껐을 때, 기본): 잘 끝난 턴인데 그 세션이 띄운 sub(`session_spawn`)가 그 세션이 맡긴 일로 연 턴(그 세션이 보낸 글로 연 턴, 그 일을 이어 sub가 스스로 연 턴)이 아직 돌면(권한 요청·질문을 기다리는 것도), 또는 그런 sub의 끝 보고가 와 있으면(우편함에 있거나 그 보고로 연 턴이 돈다) 그때는 알리지 않는다. sub의 끝 보고로 이어 간 main의 턴도 이어서 기다리고, main이 쉬고 우편함이 비고 백그라운드 작업과 일하는 sub가 없을 때 `턴과 sub 세션의 일이 끝났다`를 한 번 (백그라운드 작업도 남았으면 알림은 하나). 그러면 main이 sub에 맡기고 기다리지 않고 턴을 끝내도 일이 정말 끝났을 때 한 번 받는다. 이어 간 턴이 오류로 끝나거나 에이전트가 끝나면 그때 알린다. sub의 답 대기는 따로 알린다. 사용자가 만든 sub, 사용자가 sub에 직접 보낸 글로 연 턴, sub 우편함에 남은 글(띄우지 못한 글)은 기다리지 않는다. 사용량 한도로 쉬는 sub·지운 sub·프로세스를 닫은 sub는 일하는 중이 아니다: main이 쉬면 알리고, 한도가 풀려 sub가 이어 간 뒤의 끝은 따로 알리지 않는다 (sub가 스스로 이어 하던 일이면 아래의 둘째 알림이 온다). 미루는 사이 main에 새 글을 보내면 그 턴의 끝이 미룬 것을 대신한다. `notify_message_turn_end`를 켰으면 기다리지 않는다 (sub의 턴 끝과 이어 간 턴의 끝을 따로 받는다)
- **sub가 백그라운드 작업을 남기면 두 번 알린다** (`notify_message_turn_end`를 껐을 때, 기본): 맡긴 일의 작업(시험, 빌드, 개발 서버)을 남긴 채 쉬는 sub는 기다리지 않는다. 그때는 `턴이 끝났다. sub 세션에 백그라운드 작업이 남았다`, 작업이 끝나 sub가 스스로 이어 한 일의 보고로 연 main의 턴이 끝나면 `턴과 sub 세션의 일이 끝났다`. `끝났다`는 그 순간 남은 작업이 없을 때만 말한다: 다른 작업이 아직 있으면 이때도 남았다고 한다. 이미 남았다고 말한 작업뿐이면 그 뒤 main에 보낸 글의 턴 끝은 보통처럼 `턴이 끝났다`라서, 끝나지 않는 작업이 알림을 막지 않는다. 결과를 main이 자기 턴 안에서 받았으면(`session_wait`) 그 턴의 알림 하나다. 작업이 끝났는데 sub가 이어 한 일이 없거나, 그 sub를 닫거나 지우거나, 사용자가 그 sub에 글을 보냈으면 둘째 알림은 없다. sub의 프로세스가 작업과 함께 죽거나 sub가 스스로 이어 한 턴이 오류(사용량 한도 등)로 끝나면 그 보고로 연 main의 턴 끝을 `턴이 끝났다`로 알린다. 둘째 알림은 처음에 그 일을 시킨 턴의 종류를 따르고 (흐름 넘기기로 연 턴이면 `notify_flow_turn_end`), 첫 알림을 받았으면 그사이 다른 세션을 보고 있어도 온다
- 제목은 `porchr · <세션 이름>`(이름이 없으면 세션 id 앞 8글자). `[ui] notify = "off"`면 데스크톱 알림·벨이 없다 (다른 세션 답 대기의 알림 창은 있다)
- **소리:** `init.lua`에 `porchr.opt.sounds = { turn_end = "~/sounds/done.wav", error = "~/sounds/oops.wav", wait = "~/sounds/ask.wav", volume = 0.5 }` (기본은 없음, 칸마다 빼도 된다). 데스크톱 알림과 같은 때 낸다: 새 답 대기는 `wait`, 턴이 끝나면 `turn_end`, 오류로 끝나거나 에이전트가 턴 도중에 끝나면 `error` (`notify_scope`와 종류 설정·미루기를 따르고, 멈춘 턴은 소리가 없다). `[ui] notify = "off"`여도 낸다. `volume`은 0~1. porchr-ui가 macOS `afplay`, Linux `paplay`(없으면 `aplay`)로 내서 터미널을 지나지 않는다. 읽지 못하는 경로는 알린다
- 글 규칙은 `lua/porchr_code/notify/model.lua`, 알림 창은 `lua/porchr_code/notify/notices.lua`
- 이 플러그인이 없으면(`[ui] disable = ["porchr-code.notify"]`) 답 대기·턴 끝을 알리지 않는다 (답을 기다리는 다른 세션 수는 `statusline`의 진행 줄에, 그것도 없으면 porchr-ui 최소판 상태 줄에 보인다). 알림 창도 없다: porchr-ui가 새 알림 하나를 창 없이 맨 아래 줄 끝에 보인다

## 라이선스

Apache-2.0 (`LICENSE`). catppuccin 테마는 [Catppuccin](https://github.com/catppuccin/catppuccin) 팔레트(MIT)를 쓴다.
