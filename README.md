# porchr-code

English · [한국어](README.ko.md)

The default screen for [porchr-ui](https://github.com/porchr/porchr-ui). porchr-ui is a drawing engine: it draws the conversation and the input text, and plugins define everything else on screen (layout, panes, themes, icons). This repository is the bundle of plugins that makes up porchr's default screen.

> Work in progress. The screen moves out of porchr-ui into this bundle one part at a time (themes first). Until then porchr-ui still draws the parts that have not moved.

## What is in it

| Folder | Plugin | What it does |
|---|---|---|
| `theme/` | `porchr-code.theme` | The themes `terminal` (follows the terminal's ANSI colors, the default), `catppuccin-mocha`, `catppuccin-latte`, and the `nerd` icon set |

`porchr-bundle.toml` lists the plugins porchr-ui loads from this bundle, in order. Each folder is a plugin with its own `porchr-plugin.toml` (plugin API 3).

## Use

- **Installed:** porchr-ui finds the bundle in `~/.local/share/porchr/plugins/porchr-code/` (or `share/porchr/plugins/porchr-code` next to the porchr-ui binary).
- **Development:** `porchr-ui --screen <this repository folder>` (or `PORCHR_SCREEN_DIR=<folder>`) reads this folder instead of the installed one.
- **Turn one plugin off:** `[ui] disable = ["porchr-code.theme"]` in the config file (`~/.config/porchr/config.toml`). `porchr-ui --no-plugins` loads no plugins at all (the engine's minimal look, without colors).
- **Pick a theme:** `[ui] theme = "catppuccin-mocha"` in the config file. **Icons:** `[ui] icons = "nerd"` (needs a Nerd Font in your terminal).

## License

Apache-2.0 (see `LICENSE`). The catppuccin themes use the [Catppuccin](https://github.com/catppuccin/catppuccin) palette (MIT).
