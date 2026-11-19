# porchr-code

[English](README.md) · 한국어

[porchr-ui](https://github.com/porchr/porchr-ui)의 기본 화면. porchr-ui는 그리는 엔진이다: 대화 글과 입력 글을 그리고, 화면의 나머지(배치, 창, 테마, 아이콘)는 플러그인이 정한다. 이 저장소는 porchr의 기본 화면을 이루는 플러그인 묶음이다.

> 만드는 중. 화면은 porchr-ui에서 이 묶음으로 부품 하나씩 옮겨 온다 (테마가 먼저). 그때까지 옮기지 않은 부품은 porchr-ui가 그린다.

## 든 것

| 폴더 | 플러그인 | 하는 일 |
|---|---|---|
| `theme/` | `porchr-code.theme` | 테마 `terminal`(터미널의 ANSI 색을 따른다, 기본), `catppuccin-mocha`, `catppuccin-latte`와 `nerd` 아이콘 세트 |

`porchr-bundle.toml`에 porchr-ui가 이 묶음에서 읽는 플러그인이 차례대로 있다. 폴더마다 자기 `porchr-plugin.toml`을 가진 플러그인이다 (플러그인 API 3).

## 쓰기

- **설치한 것:** porchr-ui가 `~/.local/share/porchr/plugins/porchr-code/`(또는 porchr-ui 실행 파일 옆 `share/porchr/plugins/porchr-code`)에서 찾는다.
- **개발:** `porchr-ui --screen <이 저장소 폴더>`(또는 `PORCHR_SCREEN_DIR=<폴더>`)로 설치한 것 대신 이 폴더를 읽는다.
- **플러그인 하나 끄기:** 설정 파일(`~/.config/porchr/config.toml`)에 `[ui] disable = ["porchr-code.theme"]`. `porchr-ui --no-plugins`는 플러그인을 하나도 읽지 않는다 (엔진의 최소판, 색 없음).
- **테마 고르기:** 설정 파일에 `[ui] theme = "catppuccin-mocha"`. **아이콘:** `[ui] icons = "nerd"` (터미널에 Nerd Font가 있어야 한다).

## 라이선스

Apache-2.0 (`LICENSE`). catppuccin 테마는 [Catppuccin](https://github.com/catppuccin/catppuccin) 팔레트(MIT)를 쓴다.
