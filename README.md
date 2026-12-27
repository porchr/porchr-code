# porchr-code

English · [한국어](README.ko.md)

The default screen for [porchr-ui](https://github.com/porchr/porchr-ui). porchr-ui is a drawing engine: it draws the conversation and the input text, and plugins define everything else on screen. This repository is the bundle of plugins that makes up porchr's default screen: layout, session tree, status lines, buffer line, answer pane, confirm window, pickers, notifications, themes, and the normal controls (`keymap/`: Claude Code-like input without modes).

## Install

porchr's install script and its Homebrew formula install this bundle together with porchr, porchr-ui and porchr-nvim ([install](https://github.com/porchr/porchr#install)), and porchr-ui loads it without any setting.

- **Development:** `porchr-ui --screen <this repository folder>` (or `PORCHR_SCREEN_DIR=<folder>`) reads this folder instead of the installed one.
- **Turn one plugin off:** `[ui] disable = ["porchr-code.theme"]` in `~/.config/porchr/config.toml`; `[ui] disable = ["porchr-code"]` turns the whole bundle off.

## Use

- **Theme:** `[ui] theme = "catppuccin-mocha"` in the config file (`terminal`, the default, follows the terminal's colors; also `catppuccin-latte`). **Icons:** `[ui] icons = "nerd"` (needs a Nerd Font in your terminal).
- **Session tree:** `<leader>e` with porchr-nvim, Ctrl+T with the normal controls. `?` in the tree shows its keys.
- **Notifications:** answer waits and the end of turns you started, sent with `[ui] notify` (`bell`, `osc9`, `osc777`, `off`).
- **Normal controls:** pick them in porchr-ui's first-run window, with `porchr setup --keymap porchr-code.keymap`, or with `[ui] plugins = ["porchr-code.keymap"]`. The main keys:

| Where | Keys |
|---|---|
| Input box | Enter send, Esc stop the turn, Shift+Tab next permission mode, `?` in an empty input box: keymaps, ↑ ↓ previous·next sent message, Alt/Shift+Enter·Ctrl+J newline, Ctrl+V paste the clipboard image |
| Anywhere | Ctrl+C clear the input → stop the turn → press twice to exit, Ctrl+O conversation pane ↔ input box, Ctrl+F search sessions, Ctrl+T session tree, Ctrl+G edit in `$EDITOR` |
| Ctrl+X then | `s` pick session, `n` new session, `g` new session with a picked agent, `u` sub session, `w` session waiting for an answer, `e` open canvas, `p` pick permission mode again, `k` pick control plugin again, `z` trash, `L` agent login, `?` keymaps, Ctrl+C quit |

## More

- [Full guide](docs/guide.md): every plugin, all keys, options and highlights
- porchr-ui's [plugin API reference](https://github.com/porchr/porchr-ui/blob/main/docs/plugin-api.md) (plugin API 3; it can change until it is declared stable)
- [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md)

## License

Apache-2.0 (see `LICENSE`). The catppuccin themes use the [Catppuccin](https://github.com/catppuccin/catppuccin) palette (MIT).
