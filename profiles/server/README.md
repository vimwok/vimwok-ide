# VimWok IDE Server

[Українська](README.UK.md)

A console configuration for Neovim 0.10+ with a native file browser, search, tabs and sessions. It ships in the same repository as the desktop IDE. The default server profile runs with Neovim and the bundled Lua modules.

## Installation

Run `./setup.sh` from the vimwok-ide repository and select **Server**. With a compatible Neovim already installed, use these commands for offline installation, launch and subsequent updates.

```sh
./setup.sh --profile server --offline
nvim-ide-server
./setup.sh --sync --appname nvim-ide-server --offline
```

Run `:checkhealth nvim_profile` to compare installed VimWok modules with the versions in `profile.lock`. The check works offline.

A new login shell picks up the profile command from `~/.local/bin`. Setup prints the full command for the current shell.

To install over a previous Easy configuration in its existing directory, add `--appname nvim-easy` to the install command. Setup backs up the configuration before replacing it. Starting without a file opens the dashboard. Use `:Dashboard` to reopen it.

## Keys

`<leader>` is **Space**; type sequentially, up to two seconds between keys.
`Space Space` searches commands, `Space ?` selects a group, `Space h` /
`:KeymapHelp` opens the reference generated from the same registry.
Unavailable IDE language/formatting actions are omitted.
`Space :` searches Ex commands and puts the selection on the command line.

| Keys | Action |
| --- | --- |
| `F2` | Save, ask for a new file name when needed; no formatting |
| `F5` / `F6` | Previous / next tab |
| `F8` / `Space tl` | Search tabs |
| `F9` / `Space be` | File browser |
| `Space bh` | Working-directory history, shared format with IDE |
| `F10` / `Space bl` / `Space bb` | Open file buffers |
| `Space bn` / `bp` / `bd` | Next / previous / delete buffer |
| `Space tn` / `tq` / `tQ` | New / close / discard tab |
| `Space tc` / `to` / `ta` | Close saved tabs / other tabs / quit |
| `Space th` / `tj` | Move tab left / right |
| `Alt+Left/Right`, `Alt+1..9` | Switch / jump to tab |
| `Shift+Left/Right` | Move the current tab left / right |
| `<` / `>` in Visual mode | Indent left / right and keep the selection |
| `Esc Esc` in a terminal | Return to Normal mode |
| `Space ff` / `fg` / `fo` / `fh` | Files / project text / recent files / help |
| `Space fs` / `fc` | Literal search / replacement in current file |
| `Space oc` | Open the installed Neovim configuration |
| `Space fr` / `fR` / `fw` | Review project replacement / include ignored files / start with the current word |
| `Space ed` / `ec` | Delete / change without yanking |
| `Space ej` / `ek` | Move a visual selection down / up |
| `Space eu` | Native undo history; restore a state in memory |
| `Space ey` / `ep` / `ea` | Copy / paste / copy all; editor register without clipboard |
| `Space dx` | Explicitly trim trailing whitespace |
| `Space d2` / `d4` / `dt` | Two spaces / four spaces / tabs |
| `Space dS` / `dT` / `dI` | Convert tabs / spaces; indentation settings |
| `Space uw` / `ul` / `uc` | Wrapping / whitespace / column guide |
| `Space ut` / `ui` | Built-in themes / current theme |
| `Space us` | Select and save a built-in theme for future starts |
| `Space rf` / `rh` / `rv` | Native floating / horizontal / vertical terminal |
| `Space ws` / `wr` / `wf` / `wl` / `wD` | Save / restore / choose / last / delete session |
| `Space wa` / `ww` | Name / choose a workspace |
| `Space wL` | Import a legacy session |
| `Space xq` / `xl` / `xh` | Quickfix / location list / native health |
| `Space xt` / `xT` | TODO comments / TODO, FIX and FIXME |
| `]t` / `[t` / `Space xL` | Next / previous TODO; file size and limits |
| `ZZ` / `:Wq` | Save and close current tab |

Native `:w`, `:q`, `:wq`, `:new`, Ctrl-W windows, Ctrl-T tags, Ctrl-K digraphs,
operators and `z` folds retain their meaning. `gc`/`gcc` use native comments.
Completion: Ctrl-N/P words, Ctrl-X Ctrl-F paths. `:Q[!]` closes the tab; closing
the final tab quits when no unsaved buffers remain. Hidden modified buffers
survive closing other tabs. The default Save keeps whitespace and formatting. The optional `formatters` module adds explicit formatting and a format-on-save toggle.

Ukrainian aliases match the IDE: `і=b`, `и=s`. Inserted text is not translated.
Windows layout: `vim.g.nvim_easy_ukrainian_layout = "windows"` or
`NVIM_EASY_UKRAINIAN_LAYOUT=windows`.

## Lists and search

Buffers have stable padded IDs: `0005`, `0031`, `0033`. Numeric `3` matches all
IDs containing `3`; text filters paths. Enter opens the selected buffer in its
existing window or a new tab, preserving unsaved text. `%` current, `+` unsaved,
`h` hidden. Lists use up to 20 rows: type to filter, Ctrl-N/P, Ctrl-J/K or arrows
to move, Enter to choose, Esc to enter results, q/Esc to close, `/` / `i` / Tab
to filter again, `gg`/`G` to scroll. Neovim 0.11 also shows a bottom-border hint;
0.10 supports the same controls.

The browser uses the IDE keys. **C (Shift+C)** / Ctrl-] makes the selected
directory the working root; for a file it chooses its parent. B returns to cwd,
P / - selects the parent root, gR accepts a root path, H toggles dotfiles and R
refreshes. F / f / / starts filtering; X clears the filter. Enter opens;
n / a creates a file or directory (end its name with `/`), d / Del deletes a
file or empty directory after confirmation, and r renames it. c / x / p copies,
cuts and pastes; y / Y / gy / ge copies the name / relative path / absolute path /
basename. Tab opens a read-only preview, Ctrl-V / Ctrl-X opens a split, Ctrl-T
opens a tab. Copying stops at 5000 entries or 64 MiB; existing destinations are
preserved. Moving an open file also updates its buffer name without saving it.

`Space bh` shows up to 20 recent working roots; Enter selects one without
closing files. `/` filters, d removes a history entry and C clears the list
after confirmation. Global `:cd` changes are remembered too. History uses the
IDE-compatible `.last_projects.json` in the profile's data directory and
survives restarts. It is separate from saved sessions and named workspaces.

The simple editor, file, tab, history, search, session and display keys follow
the IDE. Project replacement opens quickfix to review matches before editing.

Project scans run only on explicit actions, skip `.git`, dependency/cache and
symlink directories, and stop after 5000 files/directories. Text search reads
up to 16 MiB, skips files over 1 MiB, and shows up to 2000 matching lines in
quickfix. Matching is literal with ignorecase/smartcase. No background index.
`Space fG` includes the normally skipped dependency/cache directories while
keeping the same limits and excluding `.git`.
In-buffer replacement supports undo and never writes automatically.

Sessions store files, tabs, windows and folds, **not unsaved text**. Restore and
workspace changes require saving/discarding modified buffers. Autosave starts
only after an explicit session save/restore; quick file visits cannot replace
saved projects. Mason, LSP, nvim-cmp, Tree-sitter builds, Telescope/fzf, Git
daemons and plugin bootstrapping from the older profile have been removed.
