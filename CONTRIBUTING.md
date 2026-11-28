# Contributing · 기여하기

The rules for all porchr repositories (what porchr won't change, where a change goes, commits, license) are in [porchr's CONTRIBUTING.md](https://github.com/porchr/porchr/blob/main/CONTRIBUTING.md). This page has only what is particular to porchr-code.

porchr의 모든 저장소에 같은 규칙(porchr가 지키는 것, 어디에 넣나, 커밋, 라이선스)은 [porchr의 CONTRIBUTING.md](https://github.com/porchr/porchr/blob/main/CONTRIBUTING.md)에 있다. 여기에는 porchr-code에만 있는 것만 둔다.

- **The screen, not the features.** [porchr-ui](https://github.com/porchr/porchr-ui) is the engine: drawing, key handling, the editing engine, the conversation text, and the actions that reach the core. The plugins here decide what the screen looks like: layout, panes, floating windows, themes, icons. Something the plugins need that porchr-ui doesn't give yet (an action, a read, a hook) goes to porchr-ui first. Keys outside the screen windows belong to a keymap plugin ([porchr-nvim](https://github.com/porchr/porchr-nvim), or `keymap/` here).
- **Lua only, no build step.** Each folder is one plugin: `porchr-plugin.toml`, `init.lua`, and modules under `lua/porchr_code/<folder>/`. `porchr-bundle.toml` lists the folders porchr-ui loads, in order, and the keymap plugins (`keymaps`). The API is in porchr-ui's [plugin API reference](https://github.com/porchr/porchr-ui/blob/main/docs/plugin-api.md).
- **Window keys for each control style.** A plugin with windows binds the keys inside them for each style it supports (`porchr.style()`: `"nvim"` for porchr-nvim, `"normal"` for `keymap/`) and writes those styles in its manifest's `styles` (porchr-ui doesn't read that field; it is for people reading the manifest). Keep the README key tables of both styles in step with the code.
- **Answers stay with porchr-ui.** The answer pane, the confirm window and the first-run window answer only through porchr-ui (`porchr.ask.respond`, `porchr.confirm.answer`, `porchr.setup.answer`), which takes an answer only for a request that is shown and only from the user's own input. porchr never approves or answers for the user, and neither does a plugin here.
- **Trying a change:** `porchr-ui --screen <this repository folder>` reads this folder instead of the installed bundle (add `--plugin <porchr-nvim folder>` for the nvim keys). Start porchr-ui again to read changed Lua. `[ui] disable = ["porchr-code.<folder>"]` in the config file turns one plugin off, so you can see porchr-ui's minimal version.
- **Text** (window text, key descriptions, notifications) comes in both languages: `L("한국어", "English")` in each plugin, following `porchr.lang()`. The progress line and the turn-end line are English only, like Claude Code's.
- **Tests** live in porchr-ui: its unit tests and `bash tests/ui_tmux.sh` (screen tests) load this repository from `../porchr-code`, so clone it next to porchr-ui and porchr-nvim.
- **The README** comes in two files with the same lines: `README.md` (English) and `README.ko.md` (Korean).

- **기능이 아니라 화면.** [porchr-ui](https://github.com/porchr/porchr-ui)는 엔진이다: 그리기, 키 처리, 편집 엔진, 대화 글, 코어에 가는 동작. 여기의 플러그인은 화면 모양을 정한다: 배치, 창, 떠 있는 창, 테마, 아이콘. 플러그인에 필요한데 porchr-ui가 아직 주지 않는 것(동작, 읽기, 고리)은 porchr-ui에 먼저 넣는다. 화면 창 밖의 키는 조작 플러그인([porchr-nvim](https://github.com/porchr/porchr-nvim)이나 여기의 `keymap/`) 것이다
- **Lua만, 빌드 없음.** 폴더 하나가 플러그인 하나다: `porchr-plugin.toml`, `init.lua`, `lua/porchr_code/<폴더>/` 아래 모듈. `porchr-bundle.toml`에 porchr-ui가 읽는 폴더가 차례대로, 조작 플러그인(`keymaps`)도 있다. API는 porchr-ui [플러그인 API 설명서](https://github.com/porchr/porchr-ui/blob/main/docs/plugin-api.ko.md)에 있다
- **창 키는 조작 모양마다.** 창이 있는 플러그인은 그 창 안의 키를 지원하는 조작 모양마다 묶고 (`porchr.style()`: porchr-nvim은 `"nvim"`, `keymap/`은 `"normal"`) 그 모양을 매니페스트 `styles`에 적는다 (porchr-ui는 이 칸을 읽지 않는다: 매니페스트를 읽는 사람을 위한 것이다). README의 두 조작 모양 키 표를 코드와 맞춘다
- **답은 porchr-ui가 지킨다.** 답 창·확인 창·처음 실행 창은 porchr-ui를 거쳐서만 답한다 (`porchr.ask.respond`, `porchr.confirm.answer`, `porchr.setup.answer`): porchr-ui는 보이는 요청에만, 사용자가 직접 한 입력으로만 답을 받는다. porchr는 사용자 대신 승인하거나 답하지 않고, 여기의 플러그인도 그렇다
- **고친 것 써 보기:** `porchr-ui --screen <이 저장소 폴더>`로 깔린 묶음 대신 이 폴더를 읽는다 (nvim 키는 `--plugin <porchr-nvim 폴더>`를 더한다). 고친 Lua는 porchr-ui를 다시 띄우면 읽는다. 설정 파일에 `[ui] disable = ["porchr-code.<폴더>"]`면 플러그인 하나를 꺼서 porchr-ui의 최소판을 볼 수 있다
- **글**(창 글, 키 설명, 알림)은 두 언어로: 플러그인마다 `L("한국어", "English")`, `porchr.lang()`을 따른다. 진행 줄과 턴 끝 줄은 Claude Code처럼 영어 하나다
- **시험**은 porchr-ui에 있다: 거기의 단위 시험과 `bash tests/ui_tmux.sh`(화면 시험)가 `../porchr-code`의 이 저장소를 읽는다. 그래서 porchr-ui·porchr-nvim 옆에 받아 둔다
- **README**는 같은 줄의 두 파일이다: `README.md`(영어), `README.ko.md`(한국어)
