# Neovim IDE 2.8.0

[Українська](README.UK.md)

A terminal editor with file tabs, a floating explorer, searchable commands and
language tools. The dashboard, dark themes and tab workflow remain familiar;
version 2 uses native Neovim facilities for sessions, terminals, comments and snippets.

## Installation

On Debian or Ubuntu, paste this into a terminal as your normal user:

```sh
cd /tmp
rm -rf nvim-ide
git clone https://gitlab.com/orbisgloria/nvim-ide.git
cd nvim-ide
bash setup.bash
```

If the computer has no Git yet, run `sudo apt install git` first. Repeat the same commands
to update later.

The script shows what is already installed and what is missing, with the usual choices
preselected. Besides `OK` and `missing`, it reports `partial` (some parts are present), `old`
(Neovim is too old), `differs` (another configuration) and `other` (a different Nerd Font);
selecting a component installs only what it lacks. In the checklist, Space toggles a component and Enter installs the selection;
in the numbered menu, type a number to toggle and `i` to install. Then it:

- asks before installing missing system packages with apt;
- installs Neovim 0.11.5 into `~/.local` if yours is missing or too old;
- moves an existing `~/.config/nvim` to `~/.config/nvim.backup.<time>`;
- moves plugins of another configuration to `~/.local/share/nvim/lazy.backup.<time>`,
  keeping sessions and other data;
- installs the plugins from `lazy-lock.json` and the syntax parsers.

When it finishes, it prints the command that starts the editor. Install the font on the
computer displaying the terminal and select it in the terminal profile: icons do not
appear until the font is selected.

### Installer options

```sh
bash setup.bash --check
bash setup.bash --dry-run --install editor,config,plugins,font
bash setup.bash --install editor,config,plugins
```

`--check` and `--dry-run` do not modify the system. The menu uses whiptail when
available, otherwise a numbered terminal checklist. Space toggles components;
Enter installs the selection. Language runtimes and tools are installed only
for the selected language groups. `--appname nvim-ide` installs beside another
configuration; start it with `NVIM_APPNAME=nvim-ide nvim`.

### Adding language support

Select language groups in the installer, or install tools later inside Neovim:

```vim
:ParsersInstall
:LspInstall pyright lua_ls
:MasonInstall ruff stylua
```

These commands are a Python/Lua starting set. `:LanguageToolsInstall` installs
the complete configured server set; web formatting also needs `:MasonInstall prettierd`
and a compatible Node.js. Follow the setup guide for per-language choices. Parser builds
need a compiler and network access. Restart after installing language tools.
`:Lazy restore` restores the plugin revisions
in `lazy-lock.json`; update plugins deliberately with `:Lazy update`.

### Requirements and other systems

- Neovim **0.11.3+**; this configuration is tested with **0.11.5**.
- Git for plugins and ripgrep (`rg`) for file and text search.
- A C compiler for Tree-sitter parsers; `make` enables the optional native Telescope sorter.
- A Nerd Font for icons and a terminal with 24-bit colour.
- Language runtimes and servers only for the languages you use. Node.js is required
  by several web/Python language servers; Python, Go and C/C++ tools have their own runtimes.
- Alacritty is optional, for the separate desktop window. Clipboard integration
  uses the provider available on your OS (`:checkhealth vim.provider`).

For a complete Debian setup, follow [SETUP_DEBIAN.md](SETUP_DEBIAN.md)
([українською](SETUP_DEBIAN.UK.md)): installing Neovim, selecting a Nerd Font,
setting up the terminal, language tools, clipboard, tmux colours and an optional
application-menu launcher and a custom OS keyboard shortcut. The guide separates
editor plugins, language servers and formatters, and includes theme selection and
`:IdeHealth` checks. This README covers configuration and everyday use.

## Ukrainian keyboard layouts

Command keys follow physical QWERTY positions. **`mac` is the default on every OS**:

| Setting | Physical `b` | Physical `s` |
| --- | --- | --- |
| `mac` (default) | `і` / `І` | `и` / `И` |
| `windows` | `и` / `И` | `і` / `І` |

Choose the layout before startup, for example in your shell configuration:

```sh
export NVIM_IDE_UKRAINIAN_LAYOUT=mac
# For the Windows-style Ukrainian layout:
export NVIM_IDE_UKRAINIAN_LAYOUT=windows
```

Alternatively, set this **before** `require("config.langmap").setup()` in `init.lua`:

```lua
vim.g.nvim_ide_ukrainian_layout = "mac" -- or "windows"
```

An explicit Lua value takes precedence over the environment variable. Restart
Neovim after changing it. This selects keyboard positions; it does not change
the OS layout or infer it from the OS name.

`<leader>` is **Space**. `Space wD`, `Space цВ`, `Space wВ` and `Space цD` all delete
the current session. Native commands such as `dw` also work at the same physical
positions. Command maps receive Ukrainian aliases as they are registered,
including lazy plugins and buffer-local menus; the command legend lists only
the English spelling. Insert, search and Ex-command text is not transliterated.
Ctrl/Alt combinations still depend on the keycodes sent by your terminal; the
layout option does not intercept terminal or OS shortcuts.

## Keys and command groups

`Space Space` searches the command legend; `Space ?` selects a group.
Keys are sequential, not held together. Uppercase letters require Shift.
You have two seconds between keys in a mapping, including `Space b l`.
The tables below list configured global mappings. `n` = Normal, `x` = Visual,
`o` = operator-pending, `i` = Insert. Native Vim commands remain available.

`Space h` / `:KeymapHelp` opens a read-only keyboard reference in a centered
floating window, about 90% of the terminal width and 85% of its height. It adapts
when the terminal is resized and leaves the source window sizes unchanged.
The border shows the language, result count and key hints; closing returns
focus to the window from which the reference was opened.
It lists every configured global mapping by group, local menu keys and native
Vim essentials, with the mode and description for each entry. It loads on demand
and does not load the plugins whose keys it describes. The command legend stays
available through `Space Space` for finding and running actions.

In the reference, `/` opens a literal filter; type a word or several words and
press Enter. It searches English and Ukrainian descriptions and group names
together, regardless of the display language. For example, `копіювати` or `copy`
finds copying actions. All words must match; `c` clears the filter. `e` selects
English, `u` Ukrainian, `[[` / `]]` move between sections, and `q` / Esc closes
the reference. Enter on an entry never executes its action. Normal Vim scrolling,
selection and copying work; `g/` starts native search within the displayed text,
with `n` / `N` to repeat it.

English is the default. `:KeymapHelp uk` opens Ukrainian directly; the last
chosen language is remembered for this Neovim process. For a persistent default,
set `vim.g.nvim_ide_help_language = "uk"` in `init.lua`. This preference is
independent of the OS keyboard layout and `nvim_ide_ukrainian_layout`; key labels
always use their canonical English spelling. Full native documentation remains
available through `:help index`, and `g?` lists all active explorer mappings.

| Prefix | Group |
| --- | --- |
| `Space b` | Buffers and explorer |
| `Space c` | Code navigation, symbols and environments |
| `Space d` | Document formatting and indentation |
| `Space e` | Editing and clipboard |
| `Space f` | Finding and replacing |
| `Space g` | Git |
| `Space o` | Tool managers and configuration |
| `Space r` | Running terminals and REPLs |
| `Space t` | Tabs |
| `Space u` | Appearance |
| `Space w` | Workspaces and sessions |
| `Space x` | Checks and diagnostics |

| Key | Mode | Action |
| --- | --- | --- |
| `<leader><leader>` | n | Search commands |
| `<leader>?` | n | Browse key groups |
| `<leader>h` | n | Keyboard reference |
| `<leader>:` | n | Search Ex commands |
| `<leader>bb` | n | Find buffer |
| `<leader>bl` | n | Open file list |
| `<leader>bn` | n | Next buffer |
| `<leader>bp` | n | Previous buffer |
| `<leader>bd` | n | Delete buffer |
| `<leader>be` | n | File explorer |
| `<leader>bh` | n | Project history |
| `<leader>ca` | n/x | Code action |
| `<leader>cr` | n | Rename symbol |
| `<leader>cd` | n | Go to definition in tab |
| `<leader>cD` | n | Go to declaration in tab |
| `<leader>ci` | n | Go to implementation in tab |
| `<leader>ct` | n | Go to type definition in tab |
| `<leader>ch` | n | Signature help |
| `<leader>cs` | n | Document symbols |
| `<leader>cS` | n | Grouped document symbols |
| `<leader>cw` | n | Workspace symbols |
| `<leader>co` | n | Toggle code outline |
| `<leader>cO` | n | Outline navigation |
| `<leader>cva` | n | Detect Python environment |
| `<leader>cvc` | n | Select Python environment |
| `<leader>cvd` | n | Use system Python |
| `<leader>cvs` | n | Python environment status |
| `<leader>cvf` | n | Refresh Python environment |
| `<leader>cpt` | n | Toggle Copilot |
| `<leader>cps` | n | Copilot status |
| `<leader>cpa` | n | Copilot setup |
| `<leader>cpx` | n | Copilot sign out |
| `<leader>df` | n | Format document |
| `<leader>di` | n | Sort Python imports |
| `<leader>db` | n | Format Python with Black |
| `<leader>ds` | n | Toggle format on save |
| `<leader>dx` | n | Trim trailing whitespace |
| `<leader>d2` | n | Use two-space indentation |
| `<leader>d4` | n | Use four-space indentation |
| `<leader>dt` | n | Use tab indentation |
| `<leader>dS` | n | Convert tabs to spaces |
| `<leader>dT` | n | Convert spaces to tabs |
| `<leader>dI` | n | Show indentation settings |
| `<leader>dr` | n | Toggle Markdown / RST rendering |
| `<leader>ed` | n/x | Delete without yanking |
| `<leader>ec` | n/x | Change without yanking |
| `<leader>ey` | n/x | Yank to system clipboard |
| `<leader>ep` | n/x | Paste system clipboard |
| `<leader>ea` | n | Yank entire document |
| `<leader>eu` | n | Undo history |
| `<leader>ej` | x | Move selection down |
| `<leader>ek` | x | Move selection up |
| `<leader>ff` | n | Find files |
| `<leader>fg` | n | Search project text |
| `<leader>fG` | n | Search including ignored files |
| `<leader>fo` | n | Recent files |
| `<leader>fh` | n | Find help |
| `<leader>fs` | n | Find text in current file |
| `<leader>fc` | n | Replace text in current file |
| `<leader>fr` | n | Find and replace in project |
| `<leader>fR` | n | Find and replace including ignored files |
| `<leader>fw` | n | Replace current word in project |
| `<leader>fj` | n/x/o | Flash jump |
| `<leader>fJ` | n/x/o | Flash syntax selection |
| `<leader>gs` | n/x | Stage Git hunk |
| `<leader>gr` | n/x | Reset Git hunk |
| `<leader>gp` | n | Preview Git hunk |
| `<leader>gb` | n | Blame current line |
| `<leader>gd` | n | Diff current file |
| `<leader>gt` | n | Toggle line blame |
| `<leader>ol` | n | Plugin manager |
| `<leader>om` | n | Language tool manager |
| `<leader>oc` | n | Open editor configuration |
| `<leader>rf` | n | Floating terminal |
| `<leader>rh` | n | Horizontal terminal |
| `<leader>rv` | n | Vertical terminal |
| `<leader>rp` | n | Python REPL |
| `<leader>rn` | n | Node REPL |
| `<leader>rd` | n | Django shell |
| `<leader>rr` | n | Django development server |
| `<leader>tn` | n | New tab |
| `<leader>tq` | n | Close current tab |
| `<leader>tQ` | n | Discard and close current tab |
| `<leader>tc` | n | Close saved tabs |
| `<leader>to` | n | Close other tabs |
| `<leader>tl` | n | Tab list |
| `<leader>th` | n | Move tab left |
| `<leader>tj` | n | Move tab right |
| `<leader>ta` | n | Quit editor |
| `<leader>ut` | n | Preview and select theme |
| `<leader>us` | n | Select and save theme |
| `<leader>ui` | n | Current theme |
| `<leader>uI` | n | Toggle indent guides |
| `<leader>uw` | n | Toggle wrapping |
| `<leader>ul` | n | Toggle whitespace marks |
| `<leader>uc` | n | Toggle column guide |
| `<leader>ws` | n | Save session |
| `<leader>wr` | n | Restore session |
| `<leader>wl` | n | Restore last session |
| `<leader>wD` | n | Delete current session |
| `<leader>wf` | n | Find session |
| `<leader>wL` | n | Import legacy session |
| `<leader>ww` | n | Find workspace |
| `<leader>wa` | n | Add workspace |
| `<leader>xx` | n | Line diagnostics |
| `<leader>xb` | n | Buffer diagnostics |
| `<leader>xw` | n | Workspace diagnostics |
| `<leader>xq` | n | Quickfix list |
| `<leader>xl` | n | Location list |
| `<leader>xt` | n | Find TODO comments |
| `<leader>xT` | n | Find TODO / FIXME |
| `<leader>xp` | n | Python tools status |
| `<leader>xi` | n | LSP health |
| `<leader>xh` | n | Editor / terminal health |
| `<leader>xH` | n | Language tools and feature health |
| `<leader>xL` | n | Buffer performance mode |
| `<F2>` | n/i | Save file |
| `<F5>` | n | Previous tab |
| `<F6>` | n | Next tab |
| `<F7>` | n | Document symbols |
| `<F8>` | n | Tab list |
| `<F9>` | n | File explorer |
| `<F10>` | n | Buffer list |
| `gd` | n | Go to definition in tab |
| `gD` | n | Go to declaration in tab |
| `gri` | n | Go to implementation in tab |
| `grt` | n | Go to type definition in tab |
| `gl` | n | Line diagnostics |
| `<C-LeftMouse>` | n | Go to definition in tab |
| `zR` | n | Open all folds |
| `zM` | n | Close all folds |
| `zr` | n | Reduce fold level |
| `zm` | n | Fold one more level |
| `zp` | n | Preview fold |
| `]t` | n | Next TODO |
| `[t` | n | Previous TODO |
| `]c` | n | Next Git hunk |
| `[c` | n | Previous Git hunk |
| `<Esc>` | n | Clear search highlight |

### Native editing and local menus

Use `hjkl`, `w/b/e`, `f/t`, `ciw`, `dap`, `y/p`, `u`, `Ctrl-r` and text objects as
in Vim. `gc` comments a motion or selection; `gcc` comments a line. `=` indents
and `gq` wraps text. Window commands use `Ctrl-w`; `gt`/`gT` switch tabs.
`Ctrl-t` returns through the tag stack, `Ctrl-o`/`Ctrl-i` through jumps.
Native `:q`, `:new`, `:split` and `:vsplit` retain their meanings. `:Q` closes the
current IDE tab with a save/discard/cancel prompt; `:Q!` discards its changes.

- Completion: `Ctrl-n`/`Ctrl-p` navigate, `Ctrl-Space` requests completion,
  `Tab` accepts the current/first suggestion or advances a snippet, `Shift-Tab`
  goes back. `Enter` accepts only an explicitly selected suggestion, otherwise
  inserts a newline. `Ctrl-e` closes completion. Command-line completion is native.
- Telescope: `Ctrl-n`/`Ctrl-p` (also `Ctrl-j`/`Ctrl-k`) move, `Tab` selects multiple
  results, `Enter` accepts. File results open or reuse a tab. `Esc` leaves Insert
  mode; another `Esc` closes the picker.
- Explorer: `Enter` opens a file in a tab, `t` expands a directory, `T` collapses,
  `C` makes the selected directory the root, `B` uses the working directory,
  `P` goes to the parent, `gR` asks for a root path. `R` refreshes, `H` toggles
  hidden files, `F` filters, `X` clears the filter; `n/d/r/c/x/p` create/delete/
  rename/copy/cut/paste. `g?` shows local help, `Esc` closes the explorer.
- Project history (`Space bh`): `/` filters paths, `j/k` move, `Enter` selects,
  `d` removes an entry, `C` clears history and `q` closes the window.
- Tab list: `j/k` move, `/` or `i` searches, `Enter` selects, `d` closes with
  unsaved-work protection, `q` closes the list.
- Terminal: `Ctrl-\ Ctrl-n` returns to Normal mode. Run the same terminal mapping
  again to hide/show its buffer. Jobs are reused by working directory and task.
- Copilot remains optional and disabled initially. `Space cpt` enables it;
  `Space cpa` configures authentication. Insert-mode `Ctrl-g Ctrl-y` accepts,
  `Ctrl-g Ctrl-n`/`Ctrl-g Ctrl-p` cycle, `Ctrl-g Ctrl-e` dismisses suggestions.

## Language support

Filetype settings are retained for all previously supported languages. A server
starts only when its executable exists and a supported, ordinary-sized file opens.

| Files | Language servers | External formatting (`Space df`) |
| --- | --- | --- |
| Python | pyright | Ruff imports + format; isort/Black fallback |
| JavaScript, TypeScript, JSX, TSX | ts_ls, emmet_ls | prettierd / Prettier |
| Vue | vue_ls + ts_ls with Vue TypeScript plugin | prettierd / Prettier |
| HTML | html, emmet_ls | prettierd / Prettier |
| Django HTML | html, emmet_ls | Native `=` / `gq`; external formatting disabled |
| CSS, SCSS, Less | cssls; emmet_ls for CSS/SCSS | prettierd / Prettier |
| Sass | Native syntax/indentation | Native `=` |
| Go | gopls | gofmt |
| Rust | Native syntax/indentation | rustfmt |
| C, C++ | clangd | clang-format |
| JSON, JSONC | jsonls with SchemaStore | prettierd / Prettier |
| YAML | yamlls with SchemaStore | prettierd / Prettier |
| Lua | lua_ls | StyLua |
| Shell | bashls | shfmt |
| Dockerfile | dockerls | Native `=` |
| Markdown | marksman | prettierd / Prettier |
| reStructuredText | Native syntax + local renderer | Native `gq` |
| TOML, XML, INI, Make, plain text | Native filetype settings | Native `=` / `gq` |

LSP provides completion, definitions, references (`grr`), rename and diagnostics.
Files without project markers use a single-file client where supported; broad
roots such as HOME, `/` and `/tmp` are never used as indexed workspaces.
Without a supporting LSP, `gd`/`gD` retain native Vim navigation and Ctrl-click
uses tags. TODO highlighting loads on the first TODO command or `]t`/`[t`.
The table lists integrations, not bundled language runtimes. Linters such as
mypy and flake8 are optional external tools; no background lint job is started.
`:PythonToolsStatus` reports executable availability, not lint results.

Markdown opens in raw mode. `Space dr` loads and toggles its renderer on demand;
opening the file alone does not load the renderer or the completion UI.

Python environments are resolved per project (`.venv`, `venv`, `env`, `.env`,
then an inherited `VIRTUAL_ENV`, then system Python). `Space cvc` selects an
environment directory, `Space cvd` chooses system Python for the current project.
This does not rewrite the process PATH or change other projects' pyright clients.
Standalone Python directories also keep separate clients and interpreter choices.
For Vue, install both `vue-language-server` and `typescript-language-server`
through Mason. For C/C++, provide `compile_commands.json` when the project needs it.

### Line widths and wrapping

The filetype detected by Neovim selects these defaults automatically. These are
practical preferences for this configuration; a project's style guide can differ.
The marker occupies the **first column beyond** the preferred width, so Python's
79-column recommendation puts the marker at column 80. Widths count display
columns, including expanded tabs, rather than bytes.

| Language / format | Preferred width | Marker column | Guidance |
| --- | --- | --- | --- |
| Python | 79 | 80 | PEP 8; comments and docstrings preferably 72 |
| C | 100 | 101 | Project default; Linux kernel style prefers 80 |
| C++ | 100 | 101 | Project default; Google C++ style uses 80 |
| Go | 120 | 121 | Soft guide; gofmt has no fixed line-length limit |
| Rust | 100 | 101 | rustfmt default; project configuration takes precedence |
| JavaScript, TypeScript, JSX, TSX, Vue | 100 | 101 | Keep expressions readable |
| HTML, Django HTML, XML | 120 | 121 | Allow room for attributes |
| CSS, SCSS, Sass, Less | 100 | 101 | Keep declarations readable |
| Lua | 100 | 101 | Shared by the guide and StyLua fallback |
| Shell / Bash | 80 | 81 | Shell style convention |
| Dockerfile, Makefile | 100 | 101 | Guide only; long commands can be split manually |
| JSON, JSONC, YAML, TOML, INI | 100 | 101 | Project configuration can override this |
| Vimscript | 80 | 81 | Guide only |
| Vim help source | 78 | 79 | When editing a help source as an ordinary file |
| TXT, reStructuredText, Markdown | Window width | None | Soft wrapping for reading; preserve paragraphs |
| `.gitignore`, help viewer, tool windows | — | None | No column guide |
| Other ordinary files | 100 | 101 | Fallback when no language profile applies |

`Space uc` toggles the current file's guide; `Space uw` toggles display wrapping.
These window preferences survive switching away and back. TXT, RST and Markdown
always have no guide, including after `Space uc`. They use word-aware display
wrapping with an indented continuation. Typing and ordinary saves do not insert
line breaks into paragraphs (`textwidth=0`, `wrapmargin=0`, no automatic reflow).
Explicit `gq` remains available. Markdown formatting uses Prettier's
`proseWrap: preserve`, including when a project requests paragraph reflow.

An `.editorconfig` `max_line_length` overrides the guide for code; `off` hides it.
For TXT/RST/Markdown the reading profile takes priority and keeps the guide off
and automatic reflow disabled. For example:

```ini
root = true

[*.py]
max_line_length = 99

[*.{c,cpp,h,hpp}]
max_line_length = 100
```

Reopen a file after changing its EditorConfig rules. The guide itself never
rewrites code. Ruff, Black/isort, StyLua, Prettier and clang-format use the profile
width as a fallback; their project configuration takes precedence. Keep the
formatter's width and EditorConfig in agreement if the project chooses another
width: the guide does not parse each formatter's configuration. `gofmt` and
`shfmt` retain their native formatting rules.

References: [PEP 8](https://peps.python.org/pep-0008/#maximum-line-length),
[Go review comments](https://go.dev/wiki/CodeReviewComments#linelength),
[Linux kernel style](https://docs.kernel.org/process/coding-style.html#breaking-long-lines-and-strings),
[Google C++ style](https://google.github.io/styleguide/cppguide.html#Line_Length),
[Shell style](https://google.github.io/styleguide/shellguide.html#s5.1-line-length-and-long-strings).
Prettier's [print width](https://prettier.io/docs/options#print-width) is a
formatting preference rather than a hard limit; 100/120 here are our defaults.

### Formatting and replacement

`Space fs` / `:FindInBuffer` opens a floating search dialog for the current
buffer, including unsaved text. Type literal, single-line text: punctuation
such as `.`, `#`, `/` and `[` needs no escaping. Matching follows Vim's
`ignorecase` and `smartcase` settings. Results update after a short typing pause;
`Ctrl-n` / `Ctrl-p` preview the next / previous match and wrap through the list.
Enter jumps to the match and closes the dialog; native `n` / `N` then repeat
the same search. Esc cancels the preview and restores the original cursor view.

`Space fc` / `:ReplaceInBuffer` adds a replacement field. Enter in Find moves
to Replace; Enter in Replace (or `Ctrl-r` in either field) replaces one match
and advances. `Ctrl-a` explicitly replaces all matches in this buffer. Tab /
Shift-Tab cycle through the fields and result list; Enter in the list jumps
without replacing. `Ctrl-u` clears the active input field. An empty replacement
deletes matches. Replacement text is literal, including `&`, `~` and backslashes.
Each replacement action is one undo step; close the dialog and use `u` to undo.
The dialog never saves files. Esc keeps completed replacements.

The preview displays up to 2,000 matches, marked `2000+` when capped; replace-all
still covers the entire buffer. A capped preview stays near the current cursor,
including positions beyond the first 2,000 matches. Large-file mode searches only after an explicit
Enter or navigation/replacement action, rather than on every typing pause.
Native `/text` and `:%s#pattern#replacement#g` remain available for Vim patterns.

Formatting is manual by default. `Space df` processes the in-memory document
asynchronously; it applies results only if the buffer has not changed in the
meantime. Formatters receive stdin and never overwrite your file directly.
Project Python tools and `node_modules/.bin` take precedence over PATH. If no
external formatter is available, an attached LSP formatter is used when supported.
An asynchronous LSP formatting request times out after 10 seconds; retry without
reopening the file. Late responses are ignored, including after a buffer becomes
read-only.

Menu launches can inherit a shorter PATH than your shell. At startup the editor
keeps Mason first, preserves the inherited PATH order, and appends existing
`~/.local/bin`, `$GOPATH/bin` (default `~/go/bin`) and `$GOROOT/bin` (default
`/usr/local/go/bin`) directories, plus `$CARGO_HOME/bin` (default `~/.cargo/bin`).
This makes user-installed tools available in desktop windows too, without
launching a shell or installing anything.

Web formatting prefers `prettierd`; if it is not installed, the editor uses
`prettier`. The daemon starts only on the first formatting request and is shared
by files under the same nearest `package.json` / Git root. It can remain running
between editor sessions. Install it with `:MasonInstall prettierd`; use
`:MasonInstall prettier` if you prefer the CLI fallback.

`vim.g.nvim_ide_web_formatter = "prettier"` explicitly selects the CLI;
`"prettierd"` is the default. Both preserve project formatting settings, with
our width as a fallback and `proseWrap: preserve` forced for Markdown.
`prettierd` uses the project's installed Prettier and plugins when available;
otherwise it uses its bundled Prettier. That bundled version may differ from
another globally installed CLI. After upgrading Prettier or plugins, run
`prettierd stop` in a terminal to stop its daemons; the next format starts them
again. Syntax/configuration errors are reported without retrying with another
backend. `Space xH` shows the selected backend and executable path.

Newer prettierd versions require Node.js 22+. With Node.js 20, install the
compatible version using `:MasonInstall prettierd@0.28.0`. The daemon remains an
optional tool; it is never installed automatically.

Rust formatting uses `rustfmt` on stdin for the current buffer. In Cargo projects,
`cargo metadata --no-deps --offline --frozen` resolves the package edition, including
workspace inheritance, without network access or lockfile changes. A metadata error
leaves the buffer unchanged. Standalone files use edition 2021 unless a
`rustfmt.toml` / `.rustfmt.toml` supplies the edition. Project Rustfmt settings take
precedence over the 100-column fallback; sibling modules are never rewritten.

`Space ds` toggles formatting on save for this editor process. Saving then waits
up to 1.5 seconds per formatter; a failure leaves the text unchanged. Set
`vim.g.format_on_save = true` before setup for a persistent preference. Install
only the tools you need, e.g. `python -m pip install ruff` inside a project virtual
environment, or `:MasonInstall ruff`. Prettier can be a project development dependency.

Python uses Ruff for import sorting and formatting (79 columns and existing quote
style preserved by default; project formatter configuration takes precedence).
Import sorting and formatting share the same fallback width. An invalid Python
formatter preference warns once and falls back to Ruff instead of interrupting saves.
If Ruff is absent, installed isort/Black tools are used.
`Space di` sorts imports with Ruff or isort; `Space db` explicitly requests Black.
To prefer the previous pipeline, set `vim.g.nvim_ide_python_formatter = "black"`
before setup and install `black isort` in the project environment. Ruff is used
as a formatter here; no additional background lint server is enabled.
Trailing whitespace is removed only by `Space dx`; Markdown hard breaks survive
ordinary saves. Formatting Django templates is deliberately left to native commands.

`Space fr` searches for **literal, case-sensitive** text. Mark result lines with
`Tab`, then `Ctrl-r` in the prompt (or `r` in the results' Normal mode) to enter a
replacement. Without a selection, all currently collected result lines are used.
Review the confirmation before applying. Changes remain in undoable buffers;
review them with `:ls` and save with `:wall`. Already modified/read-only buffers,
large files and changed result lines are skipped. `Space fR` includes ignored
files except `.git`. Native `:%s` remains available for regular expressions.
An unreadable or removed result file is reported and skipped without aborting
the other replacements. Any completed changes remain listed and undoable.
Files with another editor's swap, a recovery swap or a matching damaged swap in
the configured swap directories are skipped too; the message counts them separately.
Open such a file normally to review the conflict or recover its contents first.

## Performance and large files

Buffers larger than **1 MiB** or **20,000 lines** enter large-file mode. That
buffer skips Tree-sitter, LSP attachment, completion, diagnostics, folding and
indent guides. Other buffers keep their language tools. The original text and
normal editing remain available. `Space xL` / `:LargeFileInfo` shows the mode.
A growing buffer is checked on leaving Insert mode and after saving; reopen a
reduced file to reclassify it. Configure limits before module setup:

```lua
vim.g.nvim_ide_large_file_bytes = 2 * 1024 * 1024
vim.g.nvim_ide_large_file_lines = 30000
```

Completion searches only the current buffer. Python diagnostics cover open files.
Only the selected theme loads at startup; pickers, outlines and tool managers
load on demand. Tree-sitter indentation is disabled in favour of filetype rules.
Unused Python/Ruby/Perl/Node remote-plugin providers are disabled before runtime
loading; LSP and Copilot use their own processes. To enable a provider for an
additional remote plugin, set e.g. `vim.g.nvim_ide_enabled_providers = { python3 = true }`
before startup. The keymap registration API creates Ukrainian command aliases;
recheck them after Neovim/plugin upgrades. This release is tested on Neovim 0.11;
0.12 requires a separate Tree-sitter compatibility check.

Tab movement occurs once when a buffer becomes modified. To keep tab order fixed:

```lua
vim.g.nvim_ide_move_modified_tabs = false
```

## Sessions, tabs and themes

`Space bl` opens a modal list of all open file buffers, including hidden files and
unnamed drafts. The window is about 100 columns wide with a fixed 20-row file
list; longer lists scroll, and small terminals constrain the window to fit.
Filtering keeps the same window height. `Space bb` and `F10` open the same list.
IDs are buffer numbers padded to four digits, such as `0001` or `0035`.
Digits filter any part of the displayed ID: `3` matches both `0031` and `0033`,
while `33` narrows the list to IDs containing `33`. Leading zeros also work.
`Enter` opens the selected match. IDs stay the same when filtering or reordering
the list; if an ID exceeds four digits, the entire ID column expands together.
Other text filters paths. The bottom border shows the controls and status legend;
`Ctrl-n` / `Ctrl-p`, `Ctrl-j` / `Ctrl-k` or arrows move through results. `Enter`
focuses the file's existing tab/split, or opens a hidden buffer in a new tab,
keeping unsaved text. `+` marks unsaved changes, `h` means hidden, and `%` marks
the current file. `Esc` leaves Insert mode; a second `Esc` or `q` closes the list.
The separate `Space tl` / `F8` list still navigates tabs.

Six theme families are included: Catppuccin (Mocha by default), Tokyo Night,
Gruvbox Material, Kanagawa, Nord and One Dark, plus Neovim's built-in schemes.
`Space ut` previews/selects for this session; `Space us` saves the selection;
`Space ui` reports the active theme. `(default)` always marks the configured
`default_theme` in `lua/config/theme.lua` (Catppuccin Mocha), independently of
session changes or the theme saved with `Space us`. Dashboard content is centered inside
the preview pane, with a compact header when the pane is narrow.

File search, the explorer and definition navigation open/reuse file tabs; native
splits remain usable. `Space tq` asks before discarding unsaved work. `Space tc`
closes only tabs whose windows contain no modified buffers. Hidden unrelated
buffers are retained. `F2` saves the current file, asking for a name when needed.
If a write hook changes text after saving, `F2` keeps it marked as unsaved and
Save-and-close leaves the tab open. Changes made while closing a tab remain in
a listed buffer instead of being discarded.

Sessions use native `:mksession` under `stdpath("state")/sessions-v2`. They preserve
files, directories, tabs, windows and folds, **not unsaved buffer text**. Automatic
saving on exit is enabled for a directory only after `SessionSave` or a successful
restore in that editor process. A quick `nvim file` visit cannot overwrite its
saved project session. The previous session is retained as a `.vim.bak` file.
Restore is explicit. `Space wD` deletes the current
session and prevents automatic recreation until `Space ws` explicitly saves it.
Restoring sessions or switching workspaces is refused while buffers are modified.
Before restoring, the current layout is saved temporarily. On a restore error,
the editor attempts to restore that layout and pauses automatic session saving
until `SessionSave`. If rollback also fails, the error shows a retained recovery
session path that can be opened with `:source`, after resolving the reported error.
`Space wa` names the current directory; `Space ww` selects saved workspaces.

For version 1 sessions, use `Space wL` (`:SessionLegacy`), then `Space ws` after
restoring. Existing legacy files are retained. Add workspace names with `Space wa`.

`Space ut` previews themes, `Space us` selects and remembers one. The chosen name
is stored in Neovim's state directory; a legacy `.last_colorscheme` is read as a
fallback. Themes: Catppuccin, Tokyo Night, Gruvbox Material, Kanagawa, Nord, OneDark.
Restart after editing configuration; files are not automatically re-sourced.

## Terminal, desktop window and tmux

For the full OS setup, font configuration and application-menu entry, see the
[Debian installation guide](SETUP_DEBIAN.md#6-optional-launch-as-a-desktop-ide-in-alacritty).

Use `nvim`, `nvim file` or `nvim -p first.py second.py` in any supported terminal.
For an independent Alacritty window on Linux:

```sh
mkdir -p ~/.local/bin ~/.local/share/applications
install -m 755 ~/.config/nvim/bin/nvim-ide ~/.local/bin/nvim-ide
install -m 644 ~/.config/nvim/extras/nvim-ide.desktop ~/.local/share/applications/nvim-ide.desktop
nvim-ide -p first.py second.py
```

Ensure `~/.local/bin` is on PATH. The launcher maximizes Alacritty directly and
needs no `wmctrl`. `nvim-ide --terminal file` runs in the current terminal.
It uses the same Neovim configuration and accepts ordinary Neovim arguments.

For true colours in tmux, include the supplied fragment in `~/.tmux.conf`:

```tmux
source-file ~/.config/nvim/extras/tmux.conf
```

Reload with `tmux source-file ~/.tmux.conf`, detach/reattach the client and create
a new pane. The fragment sets `default-terminal` to `tmux-256color` and advertises
RGB for Alacritty and `xterm-256color` clients. Add your actual outer terminal
name if it differs. Keep the terminal's real TERM value; do not force it in shell
startup files. `tmux-256color` terminfo must exist on the host (including SSH hosts).
See the [tmux colour FAQ](https://github.com/tmux/tmux/wiki/FAQ) for terminal-specific setup.

`:checkhealth nvim_ide` checks editor, keyboard and terminal settings;
`:checkhealth vim.lsp` checks language clients. RGB support is separate from the
font: use a Nerd Font if icons are missing. A Linux virtual console may not
support the same palette or glyphs as a graphical terminal emulator.

## Tools and feature health

`Space xH` / `:IdeHealth [en|uk]` opens a read-only modal report for the source
buffer and project. It lists the configured languages, formatting, language servers,
optional parsers, Markdown rendering and editor tools, with resolved paths and
installation suggestions. Commands labelled `Debian:` are for Debian; Mason
commands are entered inside Neovim. Installation remains a manual action.

`OK` means found/available, `NO` means missing, `WARN` means limited,
`NATIVE` means built in, `OFF` means not enabled/configured, and `INFO` provides
context. Ruff satisfies Python formatting without Black/isort. An attached LSP
formatter is shown as a fallback for the current file when no external formatter
is available. Large-file mode and read-only buffers are explained separately.

Use `/` to filter feature blocks across both languages, `c` to clear, `r` to
refresh discovery, `e` / `u` to switch language, `[[` / `]]` to jump sections,
and `q` / Esc to close. `g/` starts native Vim search. Enter runs no commands.
The report keeps the original source context when it receives focus; reopening
it from another file changes that context. Refresh preserves a manually selected
Python environment. English is the default, following the keyboard reference's
language when no separate health language has been chosen.

This is a fast availability check: it does not run formatters, language servers,
package managers or version probes, load optional plugins, or test connections.
It cannot prove that an installed tool starts correctly or accepts the project's
configuration. Use `:checkhealth nvim_ide`, `:checkhealth vim.lsp` and
`:checkhealth vim.provider` for deeper checks. `Space xh` retains the existing
editor/terminal health command.

## Upgrading from version 1

Version 2 reorganizes leader mappings by action; consult `Space ?` and the tables
above. Formatting is under `Space d`, checks under `Space x`, terminals under
`Space r`. Native `z` folds, `Ctrl-w` windows, `Ctrl-t` tags and `Ctrl-k` digraphs
are available. The command legend uses one registry in `lua/config/keymaps.lua`.

Legendary, duplicate session managers, ToggleTerm, LuaSnip and redundant formatting
adapters are replaced by local modules/native APIs. Existing language support,
explorer, themes, Git signs, undo tree and optional Copilot remain. Install the
compatible parsers explicitly after upgrading. Back up configuration and state
before migrating; no legacy session deletion or broad package removal is required.

## Configuration layout

- `init.lua`: defaults, keyboard layout, module setup and lazy.nvim bootstrap.
- `lua/config/`: keys, tabs, sessions, Python environments, formatting, search and UI helpers.
- `lua/plugins/`: one owner per plugin configuration and its load conditions.
- `ftplugin/`: local indentation, comments and text options for each language.
- `lua/nvim_ide/health.lua`: `:checkhealth nvim_ide`.
- `bin/` and `extras/`: desktop launcher and terminal integration.
- `lazy-lock.json`: tested plugin revisions. Release version: `lua/plugins/dashboard.lua`.
