# porchr-code

English · [한국어](README.ko.md)

The default screen for [porchr-ui](https://github.com/porchr/porchr-ui). porchr-ui is a drawing engine: it draws the conversation and the input text, and plugins define everything else on screen (layout, panes, themes, icons). This repository is the bundle of plugins that makes up porchr's default screen.

> Work in progress. The screen moves out of porchr-ui into this bundle one part at a time (themes → layout and session tree → context board → …). Until then porchr-ui still draws the parts that have not moved (context board, answer pane, header line, pickers, …).

## What is in it

| Folder | Plugin | What it does |
|---|---|---|
| `theme/` | `porchr-code.theme` | The themes `terminal` (follows the terminal's ANSI colors, the default), `catppuccin-mocha`, `catppuccin-latte`, and the `nerd` icon set |
| `layout/` | `porchr-code.layout` | The layout: session tree on the left \| middle column (conversation pane, answer pane, input box, header line) \| context board on the right. The tree floats when the screen is narrower than 100 columns, the board when tree + board + 60 columns of conversation don't fit |
| `tree/` | `porchr-code.tree` | The session tree (see "Session tree" below) |

`porchr-bundle.toml` lists the plugins porchr-ui loads from this bundle, in order. Each folder is a plugin with its own `porchr-plugin.toml` (plugin API 3).

## Use

- **Installed:** porchr-ui finds the bundle in `~/.local/share/porchr/plugins/porchr-code/` (or `share/porchr/plugins/porchr-code` next to the porchr-ui binary).
- **Development:** `porchr-ui --screen <this repository folder>` (or `PORCHR_SCREEN_DIR=<folder>`) reads this folder instead of the installed one.
- **Turn one plugin off:** `[ui] disable = ["porchr-code.theme"]` in the config file (`~/.config/porchr/config.toml`). `porchr-ui --no-plugins` loads no plugins at all (the engine's minimal look, without colors).
- **Pick a theme:** `[ui] theme = "catppuccin-mocha"` in the config file. **Icons:** `[ui] icons = "nerd"` (needs a Nerd Font in your terminal).

## Session tree

On the left, from the top of the screen to the bottom (floats when narrow and closes when you leave it). Rows are path > main > sub: mains are grouped by folder (cwd), and a sub sits right under its main, indented one more step (with its path relative to the main's folder dimmed when it differs). The core keeps the order, so every UI shows the same one. The current session has its own color, running sessions a spinner, sessions waiting for an answer `?2`, mailbox messages waiting `✉2`, flow steps `② Analysis` after the name, adopted and forked sessions `⤷`·`⑂` before it. While you are in the tree, the cursor row is painted to its end (`TreeCursorLine`, in themes with a background color).

- **Open:** built-in Ctrl+T, or `<leader>e` with porchr-nvim (action `tree.toggle`: opening moves to the tree; in the tree, it closes and goes back to the window you came from)
- **Scope:** by default the sessions in the folder porchr-ui was started in (`--cwd`) and the folders under it (the current session is always shown). The title is `Under ~/path 3/12`, `All sessions (12)` or `Current main only 3/12`
- **Options** (`~/.config/porchr/init.lua`): `porchr.opt.tree_width` (default 32, 16–80), `porchr.opt.tree_open` (default `false`: open at launch, without moving the focus there), `porchr.opt.tree_scope` (default `"under"`, `"all"` to start with all sessions)
- **Actions** (to bind other keys): `tree.toggle`, `tree.down/up/first/last` (count prefix), `tree.prev_folder/next_folder`, `tree.half_down/half_up`, `tree.open`, `tree.collapse`·`tree.expand`·`tree.fold`, `tree.scope`·`tree.scope_main`, `tree.new`·`tree.new_sub`, `tree.yank`, `tree.rename`, `tree.toggle_width`, `tree.fork`, `tree.move_down/move_up`, `tree.delete`·`tree.select`·`tree.cancel`. Actions inside the tree only work while you are in the tree
- **Tree width in a layout:** another layout function asks `require("porchr_code.tree").width(screen width)`

**Keys** (this plugin binds them when the keymap plugin is porchr-nvim. They work only in the tree window, `win = "tree"`, and are looked up before normal keys that start with the same key. The basic vim motions are left out of the `?` help):

| Key | What it does |
|---|---|
| `j` `k` `↑` `↓` `gg` `G` `{` `}` / `Enter` | Move by line, move by folder (count prefix: `3j`, `2}`, `5G`) / Go to that session (focus goes to the conversation side), close·open a folder |
| `h` `←` / `l` `→` / `za` | Close (an open folder or main row: close it; a row inside one: go up to that folder or main row and close it) / Open (if the folder or main is open, go to its first row) / Toggle the cursor row's folder or main (same as neo-tree). The tree is path > main > sub, and a main with subs is a block that folds too |
| `Ctrl+d` `Ctrl+u` | Half page down·up (moves the view and the cursor together) |
| `H` | All sessions ↔ under the launch folder. By default only sessions in the folder `porchr ui` was launched in and the folders under it are shown (the current session is always shown). The choice lasts until that porchr-ui closes (to start with all sessions, `porchr.opt.tree_scope = "all"`). The title is `Under ~/path 3/12` or `All sessions (12)`. The count of sessions waiting for an answer and `<leader>aj` cover all sessions, whatever the scope |
| `M` | Current main only ↔ back: only the current session's main and its subs are shown (title `Current main only 3/12`; `H` turns it off) |
| `A` | New session in a picked folder (same window as `<leader>fN`) |
| `s` | Sub session under the cursor row's main (on a sub row, its main; in the main's folder). On a folder row it only shows a notice |
| `a` / `d` / `q` / `?` | New session in the cursor's folder / Delete (confirm window: `y`·Enter, `n`·Esc. For a main with subs, `y` deletes the subs too and `m` deletes only the main, making its subs mains) / Close tree / Key help for this window (tree keys only) |
| `y` | Copy the full id of the cursor session (on a folder row, the folder path). It goes to the system clipboard too |
| `r` / `e` | Rename the cursor session (same window as `<leader>br`) / Widen to the longest row (up to 60% of the screen) ↔ back to `porchr.opt.tree_width` (default 32; neo-tree's keys) |
| `c` | Fork the cursor session (same as `<leader>bf`; neo-tree's copy key `c`). On a folder row it only shows a notice (`tree.fork`) |
| `Alt+j` `Alt+k` | Move the cursor row down·up within its group: mains within a folder, subs within their main, folders among folders. The core keeps the order, so every UI shows the same order; new sessions still go on top |
| `V` → `j k gg G` → `Enter` / `d` / `Esc` | Select multiple: range → select·unselect (closes the range) / Delete the selected ones / Stop |

With the built-in keymap (no keymap plugin): `↑` `↓` `Home` `End` `←` `→` `PgUp` `PgDn` `H` `M` `Enter` `Del` `Esc` in the tree.

## License

Apache-2.0 (see `LICENSE`). The catppuccin themes use the [Catppuccin](https://github.com/catppuccin/catppuccin) palette (MIT).
