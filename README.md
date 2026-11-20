# porchr-code

English · [한국어](README.ko.md)

The default screen for [porchr-ui](https://github.com/porchr/porchr-ui). porchr-ui is a drawing engine: it draws the conversation and the input text, and plugins define everything else on screen (layout, panes, themes, icons). This repository is the bundle of plugins that makes up porchr's default screen.

> Work in progress. The screen moves out of porchr-ui into this bundle one part at a time (themes → layout and session tree → context board → header line → answer pane → confirm and notification windows → which-key and completion menu → list windows → session picker, session search and rename windows → …). Until then porchr-ui still draws the parts that have not moved (the new-session folder picker, the adopt window, the first-run window).

## What is in it

| Folder | Plugin | What it does |
|---|---|---|
| `theme/` | `porchr-code.theme` | The themes `terminal` (follows the terminal's ANSI colors, the default), `catppuccin-mocha`, `catppuccin-latte`, and the `nerd` icon set |
| `layout/` | `porchr-code.layout` | The layout: session tree on the left \| middle column (conversation pane, answer pane, input box, header line) \| context board on the right. The tree floats when the screen is narrower than 100 columns, the board when tree + board + 60 columns of conversation don't fit |
| `tree/` | `porchr-code.tree` | The session tree (see "Session tree" below) |
| `board/` | `porchr-code.board` | The context board and its add·edit window (see "Context board" below) |
| `statusline/` | `porchr-code.statusline` | The header line (with tree·board buttons), progress line, tasks line, hint line, the mode in the input box title and the search line (see "Status lines" below) |
| `transcript/` | `porchr-code.transcript` | Conversation decorations: the turn-end line (see "Conversation decorations" below) |
| `ask/` | `porchr-code.ask` | The answer pane for permission requests, questions, plan approval, flow handoffs and held messages (see "Answer pane" below) |
| `confirm/` | `porchr-code.confirm` | The confirm window: deleting sessions, a board item or section, handing off a flow, adopt conflicts (see "Confirm window" below) |
| `pickers/` | `porchr-code.pickers` | The which-key window, the completion menu and its docs window, the picker `porchr.ui.select` and input box `porchr.ui.input`, the list windows, the session picker, session search and rename windows (see "Pickers" below) |
| `notify/` | `porchr-code.notify` | The notification window, and when and with what text to send desktop notifications: answer waits and turn ends (see "Notifications" below) |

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

## Context board

On the right, from the top of the screen to the bottom (floats when tree + board + 60 columns of conversation don't fit, and closes when you leave it). Claude writes decisions, open questions, to-dos and notes with the porchr MCP tools (it doesn't ask). The source is `board.md` in the session folder (the porchr core keeps it), so if you edit it directly the board changes about a second later (`porchr board <session> --path`). Sections are the four built-in ones, then the config file's `[board] sections` (all sessions), then this session's own sections; inside a section, finished items sink to the bottom. Each item shows its marker, its text (wrapped), the turn of its original message on the right (`#4`), and up to three lines of details. **After you pick with Enter·`p` in the board, the conversation pane stays on that message even when you go to the input box** (you write while looking at the board and that message). After you send, it follows the bottom again.

- **Open:** built-in Ctrl+P, or `<leader>mm` with porchr-nvim (action `board.toggle`: opening moves to the board; in the board, it closes and goes back to the window you came from)
- **Add·edit window:** the first line is the text, the lines after it (Alt+Enter, Shift+Enter or Ctrl+J) are the details (dimmed, `BoardDetail`). `Tab`·`Shift+Tab` change the section (user sections too), `Enter` saves, `Esc`·`Ctrl+C` cancel. Only what changed is sent
- **Options** (`~/.config/porchr/init.lua`): `porchr.opt.board_width` (default 36, 24–80), `porchr.opt.board_open` (default `false`: open at launch, without moving the focus there)
- **Actions** (to bind other keys): `board.toggle`, `board.add_block`, `board.down/up/first/last` (count prefix), `board.prev_section/next_section`, `board.half_down/half_up`, `board.open`, `board.preview`, `board.add`, `board.edit`, `board.done`, `board.delete`, `board.fold`, `board.section_add`, `board.info`, `board.copy_prev`. Actions inside the board only work while you are in the board. `board.show` (args `{ id }`) opens the board on an item: porchr-ui calls it for a board item picked in search sessions
- **Board width in a layout:** another layout function asks `require("porchr_code.board").width()`
- **Highlights:** `BoardSection`, `BoardDecision`, `BoardQuestion`, `BoardTodo`, `BoardNote`, `BoardCustom`, `BoardDone`, `BoardDetail`, `BoardTurn`, `BoardCursor` (and `BoardSectionBold`, `BoardDimBold`, `BoardDoneBold`, `BoardEditBorder`). Icons: `BoardDecision` `◆`, `BoardQuestion` `?`, `BoardTodo` `○`, `BoardDone` `✓`, `BoardNote` `·`, `BoardCustom` `▪` (the `nerd` set in `theme/` has its own)

**Keys** (this plugin binds them when the keymap plugin is porchr-nvim. Inside the board they work only in the board window, `win = "board"`. Ctrl+l enters the board and Ctrl+h goes back to the conversation side. The basic vim motions are left out of the `?` help):

| Key | What it does |
|---|---|
| `<leader>mm` / `<leader>ma` | Toggle context board (opening it moves to the board) / Add the current block of the conversation pane (in visual, the selected text) to the board (an add window opens, the section starts at Notes; the original message is that block) |
| `j` `k` `↑` `↓` `gg` `G` `{` `}` / `Ctrl+d` `Ctrl+u` / `Enter` / `p` | Move by line, move by section (count prefix) / Half page down·up / Go to the original message (that block in the conversation pane, `''` returns), on a section title close·open it / Preview (moves only the conversation pane, you stay in the board) |
| `a` / `r` / `x` / `d` / `za` / `q` / `?` | Add to the cursor section / Edit / Mark done, again to undo (To do·Open questions·user sections) / Delete (confirm window) / Toggle section / Close board / Key help for this window |
| `A` / `K` / `r` `d` on a session section title | Add a section to this session (first line name, Alt+Enter description) / Section·item info (source·description·original message) / Change the section name·description, delete the section (its items move to Notes). Sections for all sessions go in the config file `[board] sections` |
| `P` | Copy from the session before (the session before `/clear` for a session opened with `/clear`, the previous step's session for a later flow step, the session it was forked from for a fork): a picker of that board's items (read with `porchr.fetch("board")`, shown with `porchr.ui.select`), `Tab` picks several, `Enter` copies (the cursor row if none picked). `Enter` on a copied item goes to that message in the old session. Pairs with `p` (preview) |

With the built-in keymap (no keymap plugin): Ctrl+P, and `↑` `↓` `Home` `End` `PgUp` `PgDn` `Enter` `Del` `Esc` in the board.

## Status lines

The lines around the input box and at the bottom of the conversation pane, drawn by the `statusline` plugin from what porchr-ui reads it (`porchr.status()`, `porchr.usage()`, `porchr.sessions()`). The values are the agent's as received; the plugin only shapes them.

- **Header line** (window `header`, under the input box): the left in the shape of a Claude Code status line, `[Opus 5.5] | folder | branch* | ctx 34% | ses 5% (4h32m) | wk 7% (4d23h) | eff high`; the right `⏵⏵ acceptEdits · 3f2a9c1b · idle · sub of <main> · ② Analysis · ⑂ session name`, with search results, a protocol difference and a lost connection first. When it is narrow, the less important parts go first and the name shrinks before the permission mode, id and state. **At its two ends, buttons for the session tree (`◧`) and the context board (`◨`)**: click them to open and close (`tree.toggle`·`board.toggle`, shown only when those plugins are loaded)
- **Branch:** read with `git --no-optional-locks status --porcelain=v2 --branch` (`porchr.system`, repository variables like `GIT_DIR` are not passed on): at start, on switching sessions, when the current session's turn ends, and every minute. `require("porchr_code.statusline").branch` holds what was read (folder → branch, `false` for not a repository)
- **Progress line** (window `progress`, the last line of the conversation pane, hidden when there is nothing to show): always English, like the Claude Code terminal, `✻ Thinking… (12s · ↓ 1.2k tokens) · (running tool) · <key> to stop`, `◆ Waiting for permission (1)`, `1 other session waiting`, an installed·running version difference, MCP servers still connecting. While the input box is hidden, the mode comes first. The spinning glyph is a chunk `anim`
- **Tasks line** (window `tasks`, under the input box): the background tasks line `↻ 2 background · …` and the running subs line `⇉ 2 running subs · …`, each only while there is something
- **Hint line** (window `footer`, the bottom line): the keys of the built-in keymap or of the keymap plugin's mode
- **Search line** (`/` `?`, in the header line's place while it is open): `/text` and, while you type, what was found (` W [1/5] `, ` [none] `), with the terminal cursor on it (where an input method composes Korean). The keys and the search are porchr-ui's (`porchr.cmdline()`); this plugin claims it with `porchr.cmdline.claim`. Highlights: porchr-ui's `CmdlinePrompt`, `NotFound`, `Dim`
- **Input box title** (engine window `input`): ` Input · NORMAL · d2 `, the keymap plugin mode's name and the keys being pressed (vim showcmd, only while you are in the input box). It sets only the title (`porchr.win.set_config("input", { title })`: the input box border and padding stay porchr-ui's default or what another plugin set). It sets the title again whenever the mode changes, so to set the input box title yourself (your `init.lua`), use `porchr.opt.input_title = false`
- **Options** (`~/.config/porchr/init.lua`): `porchr.opt.hintline` (default `true`; porchr-nvim sets `false`), `porchr.opt.header_buttons` (default `true`), `porchr.opt.input_title` (default `true`; `false` leaves the input box title alone)
- **Highlights:** `HeaderText`, `HeaderTitle`, `HeaderAlert`, `HeaderButton`, `HeaderButtonOn`, `HeaderStateIdle`·`Running`·`Waiting`·`Exited`, `PermissionAuto`, `PermissionPlan`, `PermissionAcceptEdits`, `PermissionDefault`, `PermissionDanger`, `UsageHigh`, `ResetSoon`·`Mid`·`Far`, `EffortLow`·`Medium`·`High`·`Max`, `SearchWrap`, `AgentVerb`, `AgentDetail`, `AgentWaiting`, `AgentMode` (and porchr-ui's `AgentBusy`, `StateWaiting`, `TreeCurrent`, `TreeFolder`, `Info`, `Dim`, `ErrorMsg`). Icons: `AgentWaiting` `◆`, `Background` `↻`, `Subs` `⇉`, `ButtonTree` `◧`, `ButtonBoard` `◨` (the `nerd` set in `theme/` has its own for the first three)
- Without this plugin (`[ui] disable = ["porchr-code.statusline"]`), porchr-ui shows only its minimal status line `<session id> · <state> · <permission mode>` in the header line's place, the input box title is ` Input ` (no mode), and the search line is porchr-ui's minimal one (the same text and cursor, without colors)

## Conversation decorations

porchr-ui draws the conversation text (agent text, Markdown, tool results); the four decorations around it (block markers, folded-line text, tool summary lines, the turn-end line) are set by plugins with `porchr.transcript.decorate`. The `transcript` plugin sets the turn-end line.

- **Turn-end line:** the Claude Code terminal's shape, `✻ Worked for 30s · done 3:10 AM`. Always English whatever `lang` is set (like the progress line). The time taken is from the turn's start to its end; the clock is 12-hour, with the date first when it isn't today (`Nov 17 3:10 AM`). Interrupted `✻ Interrupted after 12s · 3:10 AM`; the agent process ending, the porchr core restarting and ending with an error have their own words and colors; when there are error texts, ` · errors 2` (porchr-ui shows the texts when you open the line). The rules are in `lua/porchr_code/transcript/model.lua`
- **Highlights:** porchr-ui's `TurnEnd`, `TurnCancelled`, `TurnError` (porchr-ui picks one from why the turn ended)
- Block markers, folded-line text and tool summary lines stay porchr-ui's default (porchr-ui's icon names and highlights: the glyphs come from the icon set in `theme/`, the colors from the theme). To change them, set the same kind in your `init.lua` (the later one wins)
- Without this plugin (`[ui] disable = ["porchr-code.transcript"]`), porchr-ui draws its minimal turn-end line `Turn ended (end_turn) · 30s` (following `lang`)

## Pickers

The `pickers` plugin draws the windows that pop up with keys and typing. What to show and when, and the keys, stay porchr-ui's; this plugin draws what porchr-ui reads it.

- **which-key window** (window `which_key`, at the bottom right above the hint line): when you press a leading key (`<leader>`, `g`, `z` …) and wait a moment (`porchr.opt.timeoutlen`, 300 ms), the keys you can press next (`porchr.keys.pending()`): `key → description`, groups as `+name`, in several columns when the screen is low. While waiting for a mark letter (`'` `` ` ``), the marks. Esc cancels and BS goes back one key (porchr-ui's keys). While you are in the answer pane it sits above the pane (porchr-ui draws a focused answer pane over floating windows). A click on it doesn't reach the window below. Highlights: porchr-ui's `WhichKey`, `WhichKeyGroup`, `WhichKeyDesc`, `FloatBorder`, `Dim`
- **Completion menu** (window `completion`, above the cursor line of the input box, the first letter of the names under the first letter of the word being replaced): slash commands ` /name (alias)  argument hint  first line of the description`, words ` word  source`, `@` paths ` @path` (long paths lose their beginning). The selected row is `PmenuSel`, the letters that match what you typed `PmenuMatch`, hints·descriptions·sources `PmenuExtra`; the bottom border shows `selected/all` and, for a menu in the middle of the text (skills only), ` Skills `; when the path candidates' base folder isn't the session folder, the top border shows ` @ · folder `. Up to 10 rows. porchr-ui works out where the cursor is for each frame before it is drawn (`porchr.completion().anchor`)
- **Docs window** (window `completion_docs`): rest on a slash command row for a moment and its whole description, `Arguments: …` and `Aliases: …` show to the right of the menu (left when there is no room, then above). `completion.docs_down`·`docs_up` scroll it
- The menu is claimed with `porchr.completion.claim` after it is drawn. Highlights: porchr-ui's `Pmenu`, `PmenuSel`, `PmenuMatch`, `PmenuExtra`, `PmenuBorder`. The keys are porchr-ui's `completion.*` actions, bound by the keymap plugin with `win = "completion"`
- The search line (`/` `?`) is drawn by `statusline` in the header line's place (see "Status lines")
- **Picker `porchr.ui.select(items, opts, on_choice)`** (window `ui_select`, centered, shaped like vim.ui.select): a filter line at the top (`Filter › `, keeps the rows that contain what you type), cells per row (the last cell wraps), the cursor row `❯`, a hint line with `cursor/total` at the bottom. Keys: ↑↓·Ctrl+P/N move, Ctrl+D·Ctrl+U half a page, Home·End, Enter chooses, Esc·Ctrl+O cancel (`on_choice(nil)`), BS·Ctrl+W·Ctrl+C erase the filter. A window without a filter line (`filter = false`) moves with `j` `k` `gg` `G` and closes with `q`. `opts`: `prompt` (the title, as given), `format_item` (text or a table of cells), `filter`, `hint`, `empty`, `cursor`, `detail` (a Markdown preview of the cursor row under the list), `on_move` (when the cursor row changes), `multi` (Tab picks several: the first cell is `✓` or `·`), `keys` (more keys inside the window), `col_max` (width cap of the leading cells, default 24), `key` (identifies the same row). The returned handle has `update(items, opts)`, `close()`, `is_open()`. Highlight groups: porchr-ui's `PickerCursor`, `PickerPrompt`, `FloatHint`, `Dim`, and this plugin's `ListBorder` (bold float border) and `ListSeparator` (the line above the preview)
- **Input box `porchr.ui.input(opts, on_confirm)`** (window `ui_input`): `opts.prompt` before the text, `opts.default` as the first text. Enter calls `on_confirm(text)`, Esc·Ctrl+C `on_confirm(nil)`
- **Other plugins can replace both** (a plugin read after this bundle sets `porchr.ui.select = function(items, opts, on_choice) … end`, and the list windows below call it). While one is open, porchr-ui keeps drawing the window it was opened from (input box, conversation, tree, board) as focused, and `tree` and `board` don't treat focus moving onto it (`to_modal` in `on_ui("focus")`) as leaving (a floating tree or board on a narrow screen stays open when you press `?`)
- **List windows** (registered under porchr-ui's action names, which keymap plugins and `init.lua` bind):
  - `keymap.list` all keys (`porchr.keymap.list()`, the title says what `<leader>` is), `keymap.window` the keys just for this window (the last row is the key for all keys, except in the tree)
  - `notify.history` past notifications (newest first: `Ns ago  level  text`)
  - `theme.pick` pick a theme: starts on the current theme, the cursor row's theme applies at once, Esc reverts, Enter keeps it and says so (`porchr.theme.list()`·`theme.set`, until this porchr-ui closes)
  - `flow.view` the flow of this session (or of its main): a row per step (`●`, `① name`, state, session), a preview of the cursor step's report, Enter goes to that step's session, Ctrl+G opens the report file in `$EDITOR` (`porchr.flows()`, `porchr.flow.report`, action `flow.edit_report`; redrawn when the flow changes)
  - `session.info` session info: no filter, Enter copies the cursor row's value, `y` copies the session id, `r` renames (Korean jamo keys too)
  - `usage.view` subscription usage: no filter, asks the core again on open (`usage.refresh`) and redraws when it changes
  - The board's copy window opens from `board`'s `P` (`board.copy_prev`) with the same `porchr.ui.select` (see "Context board")
- **Session picker** `session.pick` (window `session_pick`, centered, built-in Ctrl+O): every session, those waiting for an answer first, then those in a turn, then by latest activity; rows are `❯ state name (current)  first 8 of the id · folder` (with the origin icon ⑂ or ⤷ before the name). Typing filters (text in the name, folder or id, case-insensitive: `j` and `k` are filter text too, whatever the keymap style), Enter switches to it (`session.switch`), Esc or Ctrl+O closes, ↑↓·Ctrl+P/N·Ctrl+D/U·Home·End move, BS·Ctrl+W·Ctrl+C erase the filter
- **Session search** `search.sessions` (window `session_search`, built-in Ctrl+F): a `Search › ` line on top and result rows `❯ time  session name  kind  snippet` below (the found words in `Search`, `↳` before the kind inside a subagent). After a 150 ms pause in typing porchr-ui searches the core's index (`porchr.fetch("search")`, late answers to an older query are dropped), Ctrl+T toggles only under this folder ↔ all sessions, a query that is 4 or more leading characters of a session id puts that session's row on top, Enter goes there (`search.go`: switching session first if needed; a board item without its original message opens the board on it). Closing keeps the query, results and cursor for the next open (it searches again if the last answer was an error or partial while indexing, or the folder of the scope changed). A query wider than the window shows its end, with `…` in front. `search.sessions_word` (the word under the cursor) has porchr-ui build the query and call `search.sessions{ text }`
- **Rename** `session.rename` (window `session_rename`; without arguments the current session, `{ id }` that session: the tree's and session info's `r`): one line, the first 8 of the session id in the title, a hint below. Enter renames (`session.title.set`: nothing happens if unchanged, clearing a name you set goes back to the automatic name), Esc or Ctrl+C cancels. Editing keys are porchr-ui's input line (←→·Home·End·Ctrl+A/E·Ctrl+W·Ctrl+U·Alt+BS·Del)
- These three and the `porchr.ui.select` window close when the viewed session changes or focus leaves them. One that opened without getting focus (opened by something other than your key while an answer pane waiting for an answer kept focus) closes on the next loop. The filter is always typed at its end (←→ never move the cursor, even with modifiers; BS erases the last grapheme), and case-insensitive matching is Unicode (`porchr.str.lower`). Highlight groups: porchr-ui's `PickerCursor`, `PickerPrompt`, `FloatHint`, `Dim`, `Search`, `Warn`, `StateRunning`·`StateIdle`·`StateExited`, `TreeCurrent` and this plugin's `ListBorder`, `PickerWaiting` (waiting count, bold), `PickerCurrent` (current session name, bold)
- Without this plugin (`[ui] disable = ["porchr-code.pickers"]`) there is no which-key window (the keys work the same), and porchr-ui draws its minimal completion menu: the same rows and place without colors (selected row reversed, matched letters bold, hints dim) and no docs window. There are no list windows, session picker, session search or rename windows either: their keys say no plugin registers them (and there is no `porchr.ui.select`)

## Answer pane

The `ask` plugin draws the answer pane (window `permission`, between the conversation pane and the input box, as tall as its content up to 60% of the screen) for permission requests, questions (AskUserQuestion), plan approval, flow handoffs (the user's gate) and held mailbox messages. It reads the waiting requests with `porchr.asks()`, takes the first one with `porchr.ask.claim` and answers with `porchr.ask.respond`·`porchr.ask.edit_report` (the answer goes to the core, which records it).

- **Keys:** ↑↓·Ctrl+P/N choose (with porchr-nvim also `j` `k`), digits answer at once, Enter confirms, Esc leaves (the request waits; Tab or `<leader>aa` comes back), ←→ between questions, Space checks in a multiple choice question, PgUp/PgDn scroll a long plan·report·message, Home·End. **Letter keys aren't answers.** Keys the pane doesn't take (Space as leader, Tab, Ctrl+h/j/k/l …) go to the keymap plugin
- **Writing:** "Reject and write a message…", "Write your own…" and text·number questions open a text field under the answer rows (Enter sends, Esc goes back to choosing, Ctrl+C clears)
- **What porchr-ui keeps:** for any answer pane plugin, porchr-ui takes an answer only while the pane shows the request with its selected row on screen (this plugin tells the row as the window cursor), not in the first 0.3 seconds after the request shows nor the first confirm after a key pressed in them, not an Enter right after a letter key the pane didn't take (with a Korean input source on, ㅛ+Enter), and only from a key or click you press; the pane shows why. Moving the focus to the answer pane when a request comes (while the input box is empty) and leaving it (Esc calls `ask.leave`) are porchr-ui's too
- **When this pane doesn't show the first request** (this plugin is off or broken, its window is hidden or has no room, it took another request), porchr-ui shows its minimal answer picker on top of it: the same rows, text field and keys, without colors (while it is up, this pane's keys go to it: `j` `k` move its rows)
- **Highlights:** porchr-ui's `AskBorder`, `AskSelected`, `AskHint`, `Asking`, `Warn`, `Dim` and this plugin's `AskBorderFocused` (the border while you are in the pane; by default `AskBorder` and bold)
- The answer rows and their keys are in `lua/porchr_code/ask/model.lua`
- Without this plugin (`[ui] disable = ["porchr-code.ask"]`), porchr-ui's minimal answer picker

## Confirm window

Draws, in the screen center, the confirm window porchr-ui's actions open before something hard to undo (deleting sessions, deleting a board item or section, handing off a flow, an adopt or send conflict) (window name `confirm`). The title, the lines and the hint line are porchr-ui's text (`porchr.confirm.get()`), and what happens on yes stays with porchr-ui too. The keys are the same for every control style:

| Key | Does |
|---|---|
| `y` `Y` `ㅛ` `Enter` | Yes |
| `n` `N` `ㅜ` `q` `ㅂ` `Esc` | No |
| `m` `M` `ㅡ` / `f` `F` `ㄹ` | Only when there is a second choice: delete only the main of a main with subs / fork in an adopt or send conflict |

- The width is the screen width - 4, kept to 20~64 cells; the lines wrap. The border and title use the group `ConfirmBorder`, the hint line `FloatHint`
- While a confirm window is open every key comes to this window (porchr-ui sends them; unbound keys are swallowed). When porchr-ui doesn't take a yes (the window just appeared, or isn't fully shown), the reason shows as a notification. On a screen too low for all its text this window isn't drawn and porchr-ui's minimal one shows instead (it takes no yes)
- Without this plugin (`[ui] disable = ["porchr-code.confirm"]`) porchr-ui shows its minimal confirm window (the same text and keys, without colors)

## Notifications

**Notification window:** shows porchr-ui's and plugins' notifications (`porchr.notify`) at the top right of the conversation pane (left of the context board while it is docked; window names `notice1`~`notice3`). Newest on top, up to three; the border color by level is `Notify` (info), `NotifyWarn` (warning) or `NotifyError` (error), and warnings and errors get a border title (the icon set's `NotifyWarn`·`NotifyError` glyphs). Text longer than four lines ends the fourth with `…`. porchr-ui decides how long one stays (info and warnings 5 s, errors 8 s), and log entries (`debug`) don't pop up. It is on the top layer, above pickers, lists and the rename window (below confirm and first-run windows; porchr-ui doesn't draw it while it would overlap a shown answer pane). A notification that comes while the screen has no room for it (lower than 6 rows, narrower than 24 cells) isn't claimed, so porchr-ui shows it at the end of the bottom row. Without this plugin porchr-ui shows the newest notification on its own, without a window, at the end of the bottom row

The `notify` plugin decides when and with what text to send a desktop notification; porchr-ui sends it (bell, OSC 9, OSC 777, wrapped when inside tmux: `porchr.desktop_notify`). The method is `[ui] notify` in the settings file.

- **Answer waits:** a new permission request `Permission request: <tool title>`, `Question: <question>`, `Plan approval`, `Held message: <title>` (following `lang`) for the session you are viewing, and with `[ui] notify_scope = "all"` for other sessions too. Requests that were already waiting when porchr-ui attached aren't notified. Another session's wait also shows as a notice in porchr-ui (`Another session is waiting for an answer: … (Ctrl+G go)`, with the key of `session.next_waiting`)
- **Turn ends, the session you are viewing:** `Turn finished` when a turn ends, `Turn ended with an error`, `The agent exited during the turn` (following `lang`). A turn you stopped isn't notified, nor are the past turn ends porchr-ui receives again when it opens a session. The agent's text isn't put in
- **Turn ends, other sessions:** with `[ui] notify_scope = "all"` in the settings file, when a session in a turn becomes idle or exited (also when its next turn starts right after)
- The title is `porchr · <session name>` (the first 8 characters of the session id when it has no name). With `[ui] notify_turn_end = false` in the settings file, turn ends aren't notified (answer waits are). With `[ui] notify = "off"` there are no desktop notifications or bells (the notice for another session's wait stays)
- The rules are in `lua/porchr_code/notify/model.lua`, the notification window in `lua/porchr_code/notify/notices.lua`
- Without this plugin (`[ui] disable = ["porchr-code.notify"]`), answer waits and turn ends aren't notified (how many other sessions wait still shows on the progress line of `statusline`, or on porchr-ui's minimal status line without it). There is no notification window either: porchr-ui shows the newest notification without a window at the end of the bottom row

## License

Apache-2.0 (see `LICENSE`). The catppuccin themes use the [Catppuccin](https://github.com/catppuccin/catppuccin) palette (MIT).
