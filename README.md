# VimWok IDE 2.10.0

[Українська](README.UK.md)

A terminal editor with file tabs, a floating explorer, searchable commands and
language tools. The dashboard, dark themes and tab workflow remain familiar;
version 2 uses native Neovim facilities for sessions, terminals, comments and snippets.

## Installation

Clone the repository and run its installer on Linux or macOS as your normal user.

```sh
git clone https://github.com/vimwok/vimwok-ide.git
cd vimwok-ide
bash setup.sh
```

Run `./setup.sh` or `./setup.bash`. The **PROFILES** menu offers three choices in any text terminal. Online setup fetches public modules from GitHub at their pinned release revisions. It uses bundled snapshots if you select AI Mentor or Copilot. Use `--github-ssh` to fetch all selected modules directly, including those private repositories, if your GitHub SSH account has access.

- **Dev** installs the desktop configuration with language tools, Git integration and other development modules.
- **Server** installs the separate console configuration from `profiles/server/` for Neovim 0.10+. It works offline using native Neovim features and bundled server-compatible Lua modules.
- **Custom** uses the same desktop configuration as Dev. In **MODULES**, select features to add to the required core. Copilot and AI Mentor are available here as separate opt-in modules.

Dev and Server open **DEPENDENCIES** directly. Custom opens it after module selection. Server commands and shortcuts are documented in `profiles/server/README.md`.

Setup is a step-by-step text wizard. Each step clears the screen and shows its title, a short description and the progress through the steps. Use Up/Down or `j`/`k` to move, Space to toggle an item, `a` to toggle all items, Enter to continue, `b` to return to the previous step with your choices kept and `q` to quit. Typing an item number and pressing Enter selects or toggles that item. Colours are used when the terminal supports them; set `NO_COLOR` to turn them off. On terminals without cursor control, such as `TERM=dumb`, or with `NVIM_SETUP_PLAIN=1`, setup reads whole lines instead: type item numbers (several separated by commas or spaces), `a`, `b` or `q` and press Enter.

**DEPENDENCIES** shows the detected status of tools and preselects those recommended for the selected modules. For example, `syntax` selects parsers and `language-tools` selects language groups. Confirming the plan also approves its listed system packages. A command-line Custom install applies the same recommendations to newly selected modules. Use `--remove` to skip individual tool groups. Sync keeps saved choices available to that profile.

`--check` reports the OS, version and component status. `--dry-run` prints the install plan and the command for missing system packages. Setup supports APT, DNF, pacman and Homebrew. On macOS, setup can install Homebrew and its Bash and coreutils prerequisites. For builds it opens Apple’s Command Line Tools installer when needed. Finish the Apple dialog to continue. Offline installation on macOS requires the Homebrew prerequisites to be present. Use `--yes` to approve system packages for unattended installs. On Linux sudo handles the administrator password.

Dev and Custom require Neovim 0.11.3+. Setup restores the desktop plugins for the selected features. When syncing an older server-based Custom installation, setup records it as Server in the same app directory and keeps its module selection.

```sh
bash setup.sh --profile developer --check
bash setup.sh --profile developer --remove git-signs --add tmux --dry-run
bash setup.sh --profile server --offline
bash setup.sh --profile custom --add project-tree,buffer-search
bash setup.sh --profile custom --add copilot,ai-mentor
bash setup.sh --sync --appname nvim-ide
```

Setup installs a terminal command for each profile in `~/.local/bin`. Run `vimwok` or `nvim-ide-cli` for the standard Dev profile, `nvim-ide-server` for Server or `nvim-ide-custom-cli` for Custom. Each accepts Neovim arguments, for example `vimwok README.md`. If setup prints an absolute path, use it in the current shell or open a new login shell to pick up the PATH update. Pass `--appname nvim` to update a default installation in place. Setup prompts before installing missing OS packages. Offline setup uses an existing compatible Neovim.

After **DEPENDENCIES**, use **BACKUP** to choose whether to keep the previous configuration in `<appname>.backup.<timestamp>.<pid>`. **Keep** is selected by default; **Remove** deletes the previous configuration after a successful install. The **INSTALL PLAN** screen lists everything setup will do. Scroll it with the arrow keys, press Enter to install, `b` to go back or `q` to cancel. If startup validation fails, setup restores the previous directory regardless of the backup choice.

In a graphical session, Dev and Custom preselect **terminal** and **clipboard** on the **DEPENDENCIES** screen. The terminal component installs a font, a command in `~/.local/bin` and an application shortcut with its own icon. On Linux, it installs Alacritty and creates the shortcut in the XDG applications directory. On macOS, it creates the shortcut in `~/Applications` and opens Neovim in an existing Alacritty installation found on PATH or in the built-in Terminal app. With Terminal, select the installed Nerd Font in your Terminal profile if you want to use it. Each profile opens its own configuration. Use `--add terminal` to select it explicitly or `--remove terminal` to skip it. With no system clipboard provider, the copy and paste shortcuts use Neovim’s unnamed register.

Run `--sync` after editing `profile.conf` in the installed app directory. Put user key overrides in `local.lua`. [Package catalog and development sources](packages/README.md)

Run `:checkhealth nvim_profile` to compare installed VimWok modules with the versions in `profile.lock`. The check works offline.

### Adding language support

Select language groups in the installer, or install tools later inside Neovim:

```vim
:ParsersInstall
:LspInstall pyright lua_ls
:MasonInstall ruff black isort stylua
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
| `Space m` | Mentor chat and code review |
| `Space o` | Tool managers and configuration |
| `Space r` | Running terminals and REPLs |
| `Space t` | Tabs |
| `Space u` | Appearance |
| `Space w` | Workspaces and sessions |
| `Space x` | Checks and diagnostics |

<!-- package-keys -->
### vimwok-ide

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>bn` | n | Next buffer |
| `<leader>bp` | n | Previous buffer |
| `<leader>bd` | n | Delete buffer |
| `<leader>ed` | n/x | Delete without yanking |
| `<leader>ec` | n/x | Change without yanking |
| `<leader>ey` | n/x | Copy to clipboard |
| `<leader>ep` | n/x | Paste from clipboard |
| `<leader>ea` | n | Copy entire document |
| `<leader>ej` | x | Move selection down |
| `<leader>ek` | x | Move selection up |
| `<leader>ol` | n | Plugin manager |
| `<leader>om` | n | Language tool manager |
| `<leader>oc` | n | Open editor configuration |
| `<leader>uw` | n | Toggle wrapping |
| `<leader>ul` | n | Toggle whitespace marks |
| `<leader>xx` | n | Line diagnostics |
| `<leader>xi` | n | LSP health |
| `<leader>xh` | n | Editor health |
| `gl` | n | Line diagnostics |
| `<` | x | Indent selection left |
| `>` | x | Indent selection right |
| `<Esc>` | n | Clear search highlight |

### vimwok-editor-core

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>xL` | n | Buffer performance mode |
| `<F2>` | n/i | Save file |

### vimwok-shortcuts-manager

| Key | Mode | Action |
| --- | --- | --- |
| `<leader><leader>` | n | Search commands |
| `<leader>?` | n | Browse key groups |
| `<leader>h` | n | Keyboard reference |

#### Keyboard reference (Space h)

| Key | Mode | Action |
| --- | --- | --- |
| `/` | n | Filter keys and descriptions in both languages; Enter applies |
| `c` | n | Clear the reference filter |
| `e / u` | n | Show English / Ukrainian descriptions |
| `]] / [[` | n | Next / previous section |
| `g/` | n | Native search within the displayed reference; n / N repeat |
| `q / <Esc>` | n | Close the keyboard reference |
| `<CR>` | n | Read only; does not execute the described action |

### vimwok-smart-tabs

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>bb` | n | Buffer list |
| `<leader>bl` | n | Buffer list |
| `<leader>tn` | n | New tab |
| `<leader>tq` | n | Close current tab |
| `<leader>tQ` | n | Discard and close current tab |
| `<leader>tc` | n | Close saved tabs |
| `<leader>to` | n | Close other tabs |
| `<leader>tl` | n | Tab list |
| `<leader>th` | n | Move tab left |
| `<leader>tj` | n | Move tab right |
| `<leader>ta` | n | Quit editor |
| `<F5>` | n | Previous tab |
| `<F6>` | n | Next tab |
| `<F8>` | n | Tab list |
| `<F10>` | n | Buffer list |

#### Open files (Space bl / bb / F10)

| Key | Mode | Action |
| --- | --- | --- |
| `Text` | i | Digits filter any part of buffer IDs; other text filters paths; % current, + unsaved, h hidden |
| `<C-n> / <C-j> / <Down>` | i | Next file |
| `<C-p> / <C-k> / <Up>` | i | Previous file |
| `j / k` | n | Next / previous file |
| `<CR>` | n/i | Open the selected match in its existing window or a tab |
| `<Esc>` | i | Leave Insert mode; press again to close |
| `q / <Esc>` | n | Close without changing files or tabs |

#### Tab list (Space tl / F8)

| Key | Mode | Action |
| --- | --- | --- |
| `/ / i / <Tab>` | n | Focus the tab filter |
| `j / k` | n | Next / previous tab in the list |
| `<CR>` | n/i | Switch to the selected tab |
| `d` | n | Close selected tab with unsaved-work protection |
| `<Down> / <C-n> / <C-j>` | i | Next tab while filtering |
| `<Up> / <C-p> / <C-k>` | i | Previous tab while filtering |
| `<Esc> / <Tab>` | i | Return from filter to the list |
| `<C-c>` | i | Close the tab list |
| `q / <Esc>` | n | Close the tab list |

### vimwok-picker

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>:` | n | Search Ex commands |
| `<leader>fh` | n | Find help |

#### Telescope / command legend

| Key | Mode | Action |
| --- | --- | --- |
| `<C-n> / <C-j> / <Down>` | i | Next result |
| `<C-p> / <C-k> / <Up>` | i | Previous result |
| `j / k` | n | Next / previous result |
| `<Tab> / <S-Tab>` | n/i | Toggle result selection and move down / up |
| `<CR>` | n/i | Accept result; files open or reuse an IDE tab |
| `<Esc>` | i | Leave Insert mode; press again in Normal mode to close |
| `<Esc> / q` | n | Close the picker |

### vimwok-workspaces

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>ws` | n | Save session |
| `<leader>wr` | n | Restore session |
| `<leader>wl` | n | Restore last session |
| `<leader>wD` | n | Delete current session |
| `<leader>wf` | n | Find session |
| `<leader>wL` | n | Import legacy session |
| `<leader>ww` | n | Find workspace |
| `<leader>wa` | n | Add workspace |

### vimwok-buffer-search

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>fs` | n | Find text in current file |
| `<leader>fc` | n | Replace text in current file |

#### Current-file search / replace (Space fs / fc)

| Key | Mode | Action |
| --- | --- | --- |
| `<C-n> / <C-p>` | n/i | Preview next / previous match, wrapping through the list |
| `<CR>` | i | Find dialog: jump and close; Replace dialog: move to Replace / replace one |
| `<CR>` | n | Result list: jump to the match and close |
| `<C-r>` | n/i | Replace the current match and advance |
| `<C-a>` | n/i | Replace all matches in the current buffer |
| `<Tab> / <S-Tab>` | n/i | Next / previous field or result list |
| `<C-u>` | i | Clear the active input field |
| `j / k` | n | Result list: next / previous match |
| `<Esc> / <C-c>` | n/i | Close the dialog; completed replacements stay undoable |
| `q` | n | Close from the result list |

### vimwok-project-tree

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>be` | n | File explorer |
| `<leader>bh` | n | Project history |
| `<F9>` | n | File explorer |

#### File explorer (Space be / F9)

| Key | Mode | Action |
| --- | --- | --- |
| `<CR>` | n | Open file in an IDE tab / toggle directory |
| `t / T` | n | Toggle directory / collapse all directories |
| `C / <C-]>` | n | Use selected directory as the project root |
| `B` | n | Use the working directory as the root |
| `P / -` | n | Use the parent directory as the root |
| `gR` | n | Enter a new root path |
| `R` | n | Refresh the file tree |
| `H / I` | n | Toggle hidden / Git-ignored files |
| `F / f` | n | Start filtering filenames |
| `X` | n | Clear the filename filter |
| `n / a` | n | Create a file or directory |
| `d / <Del>` | n/x | Delete selected file or directory |
| `r` | n | Rename file or directory |
| `c / x / p` | n | Copy / cut / paste file or directory |
| `y / Y / gy / ge` | n | Copy filename / relative path / absolute path / basename |
| `<BS>` | n | Close the current directory |
| `<Tab>` | n | Preview file |
| `<C-v> / <C-x>` | n | Open in a vertical / horizontal split |
| `<C-t>` | n | Open in a new tab using the tree's native action |
| `<C-e>` | n | Open in place of the tree window |
| `<C-k>` | n | Show file information |
| `<C-r> / e / u` | n | Rename directory part / basename / full path |
| `> / < / J / K` | n | Next / previous / last / first sibling |
| `[c / ]c` | n | Previous / next Git change in the tree |
| `[e / ]e` | n | Previous / next diagnostic in the tree |
| `m` | n/x | Toggle a file bookmark |
| `M` | n | Show only bookmarked files |
| `bd / bt / bmv` | n | Delete / trash / move bookmarked files |
| `D` | n/x | Move selected files to trash when a trash command is available |
| `E / W` | n | Expand / collapse all directories |
| `L` | n | Toggle grouping of empty directories |
| `U` | n | Toggle custom file filters |
| `o / O` | n | Open with the tree's native action / without window picker |
| `. / s` | n | Run a command on the node / open with a system application |
| `S` | n | Search for a node in the tree |
| `g?` | n | Show all active tree mappings |
| `q / <Esc>` | n | Close the explorer |
| `<2-LeftMouse>` | n | Open with the tree's native action |
| `<2-RightMouse>` | n | Use selected directory as the root (tree action) |

#### Project history (Space bh)

| Key | Mode | Action |
| --- | --- | --- |
| `/ / i / <Tab>` | n | Focus the path filter |
| `j / k` | n | Next / previous project |
| `<CR>` | n/i | Select the project and change working directory |
| `d` | n | Remove the selected project from history |
| `C` | n | Clear all project history after confirmation |
| `<Down> / <C-n> / <C-j>` | i | Next project while filtering |
| `<Up> / <C-p> / <C-k>` | i | Previous project while filtering |
| `<Esc> / <Tab>` | i | Return from filter to the list |
| `<C-c>` | i | Close project history |
| `q / <Esc>` | n | Close project history |

### vimwok-project-search

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>ff` | n | Find files |
| `<leader>fg` | n | Search project text |
| `<leader>fG` | n | Search including ignored files |
| `<leader>fo` | n | Recent files |
| `<leader>fr` | n | Find and replace in project |
| `<leader>fR` | n | Find and replace including ignored files |
| `<leader>fw` | n | Replace current word in project |
| `<leader>xt` | n | Find TODO comments |
| `<leader>xT` | n | Find TODO / FIXME |
| `]t` | n | Next TODO |
| `[t` | n | Previous TODO |

#### Project replacement results

| Key | Mode | Action |
| --- | --- | --- |
| `<C-r>` | i | Project replacement: replace selected / collected result lines |
| `r` | n | Project replacement: replace selected / collected result lines |

### vimwok-terminal-tools

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>rf` | n | Floating terminal |
| `<leader>rh` | n | Horizontal terminal |
| `<leader>rv` | n | Vertical terminal |
| `<leader>rp` | n | Python REPL |
| `<leader>rn` | n | Node REPL |
| `<leader>rd` | n | Django shell |
| `<leader>rr` | n | Django development server |

#### Terminal buffers

| Key | Mode | Action |
| --- | --- | --- |
| `<C-\><C-n>` | t | Return to Normal mode; native window commands then work |

### vimwok-formatters

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>df` | n | Format document |
| `<leader>di` | n | Sort Python imports |
| `<leader>db` | n | Format Python with Black |
| `<leader>ds` | n | Toggle format on save |
| `<leader>dx` | n | Trim trailing whitespace |
| `<leader>xp` | n | Python tools status |

### vimwok-language-tools

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>ca` | n/x | Code action |
| `<leader>cr` | n | Rename symbol |
| `<leader>cd` | n | Go to definition in tab |
| `<leader>cD` | n | Go to declaration in tab |
| `<leader>ci` | n | Go to implementation in tab |
| `<leader>ct` | n | Go to type definition in tab |
| `<leader>ch` | n | Signature help |
| `<leader>cw` | n | Workspace symbols |
| `<leader>cva` | n | Detect Python environment |
| `<leader>cvc` | n | Select Python environment |
| `<leader>cvd` | n | Use system Python |
| `<leader>cvs` | n | Python environment status |
| `<leader>cvf` | n | Refresh Python environment |
| `gd` | n | Go to definition in tab |
| `gD` | n | Go to declaration in tab |
| `gri` | n | Go to implementation in tab |
| `grt` | n | Go to type definition in tab |
| `<C-LeftMouse>` | n | Go to definition in tab |

### vimwok-skin-pack

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>ut` | n | Select theme |
| `<leader>us` | n | Select and save theme |
| `<leader>ui` | n | Current theme |

### vimwok-git-signs

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>gs` | n/x | Stage Git hunk |
| `<leader>gr` | n/x | Reset Git hunk |
| `<leader>gp` | n | Preview Git hunk |
| `<leader>gb` | n | Blame current line |
| `<leader>gd` | n | Diff current file |
| `<leader>gt` | n | Toggle line blame |
| `]c` | n | Next Git hunk |
| `[c` | n | Previous Git hunk |

### vimwok-start-screen

#### Dashboard

| Key | Mode | Action |
| --- | --- | --- |
| `f` | n | Find and replace in project |
| `r` | n | Recent files |
| `g` | n | Search project text |
| `n` | n | New file |
| `q` | n | Quit editor with confirmation for unsaved changes |

### vimwok-undo-browser

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>eu` | n | Undo history |

### vimwok-editor-settings

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>d2` | n | Use two-space indentation |
| `<leader>d4` | n | Use four-space indentation |
| `<leader>dt` | n | Use tab indentation |
| `<leader>dS` | n | Convert tabs to spaces |
| `<leader>dT` | n | Convert spaces to tabs |
| `<leader>dI` | n | Show indentation settings |
| `<leader>uc` | n | Toggle column guide |

### vimwok-editor-ui

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>uI` | n | Toggle indent guides |

### vimwok-syntax

Highlighting runs automatically. Use `:ParsersInstall` to install parsers.

### vimwok-completion

#### Completion / snippets (Insert / Select)

| Key | Mode | Action |
| --- | --- | --- |
| `<C-Space>` | i | Request completion suggestions |
| `<C-n> / <Down>` | i | Next completion suggestion |
| `<C-p> / <Up>` | i | Previous completion suggestion |
| `<Tab>` | i/s | Accept current / first suggestion, otherwise next snippet placeholder |
| `<S-Tab>` | i/s | Previous snippet placeholder |
| `<CR>` | i/s | Accept an explicitly selected suggestion, otherwise newline |
| `<C-y>` | i | Accept an explicitly selected completion suggestion |
| `<C-e>` | i | Close the completion menu |
| `<C-b> / <C-f>` | i | Scroll completion documentation up / down |

### vimwok-folding

| Key | Mode | Action |
| --- | --- | --- |
| `zR` | n | Open all folds |
| `zM` | n | Close all folds |
| `zr` | n | Reduce fold level |
| `zm` | n | Fold one more level |
| `zp` | n | Preview fold |

#### Fold preview (zp)

| Key | Mode | Action |
| --- | --- | --- |
| `<C-u> / <C-d>` | n | Scroll fold preview up / down |
| `[ / ]` | n | Jump to the top / bottom of the fold preview |

### vimwok-code-outline

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>cs` | n | Document symbols |
| `<leader>cS` | n | Grouped document symbols |
| `<leader>co` | n | Toggle code outline |
| `<leader>cO` | n | Outline navigation |
| `<F7>` | n | Document symbols |

#### Outline navigation (Space cO)

| Key | Mode | Action |
| --- | --- | --- |
| `h / l` | n | Go to the parent / child symbol |
| `<CR> / <2-LeftMouse>` | n | Jump to the selected symbol |
| `<C-v> / <C-s>` | n | Open the symbol in a vertical / horizontal split |
| `q / <Esc> / <C-c>` | n | Close outline navigation |

#### Code outline (Aerial / Space co)

| Key | Mode | Action |
| --- | --- | --- |
| `? / g?` | n | Show all active outline mappings |
| `<CR> / <2-LeftMouse>` | n | Jump to the selected symbol |
| `<C-v> / <C-s>` | n | Jump to symbol in a vertical / horizontal split |
| `p` | n | Preview the symbol in the source window |
| `<C-j> / <C-k>` | n | Next / previous symbol and preview it |
| `{ / }` | n | Previous / next symbol |
| `[[ / ]]` | n | Previous / next symbol at a higher level |
| `o / za` | n | Toggle symbol subtree |
| `O / zA` | n | Toggle symbol subtree recursively |
| `l / zo` | n | Expand symbol subtree |
| `L / zO` | n | Expand symbol subtree recursively |
| `h / zc` | n | Collapse symbol subtree |
| `H / zC` | n | Collapse symbol subtree recursively |
| `zr / zm` | n | Increase / decrease outline expansion depth |
| `zR / zM` | n | Expand / collapse all outline symbols |
| `q` | n | Close the code outline |

### vimwok-document-view

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>dr` | n | Toggle Markdown / RST rendering |

### vimwok-diagnostics

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>xb` | n | Buffer diagnostics |
| `<leader>xw` | n | Workspace diagnostics |
| `<leader>xq` | n | Quickfix list |
| `<leader>xl` | n | Location list |
| `<leader>xH` | n | Language tools and feature health |

#### IDE health (Space xH)

| Key | Mode | Action |
| --- | --- | --- |
| `/` | n | Filter features in both languages |
| `c` | n | Clear health filter |
| `r` | n | Refresh tools for the source project |
| `e / u` | n | Switch health language to English / Ukrainian |
| `[[ / ]]` | n | Previous / next health section |
| `g/` | n | Native search in health text |
| `<CR>` | n | Read health without running commands |
| `q / <Esc>` | n | Close IDE health |

### vimwok-jump

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>fj` | n/x/o | Flash jump |
| `<leader>fJ` | n/x/o | Flash syntax selection |

### vimwok-copilot

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>cpt` | n | Toggle Copilot |
| `<leader>cps` | n | Copilot status |
| `<leader>cpa` | n | Copilot setup |
| `<leader>cpx` | n | Copilot sign out |

#### Copilot (when enabled)

| Key | Mode | Action |
| --- | --- | --- |
| `<C-g><C-y>` | i | Accept (copy) the Copilot suggestion |
| `<C-g><C-n>` | i | Next Copilot suggestion |
| `<C-g><C-p>` | i | Previous Copilot suggestion |
| `<C-g><C-e>` | i | Dismiss the Copilot suggestion |

### vimwok-ai-mentor

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>cmh` | n | Mentor guiding question |
| `<leader>cmh` | x | Mentor question about selection |
| `<leader>cmr` | n | Mentor code review |
| `<leader>cmr` | x | Mentor review selection |
| `<leader>cme` | n | Mentor explain code |
| `<leader>cme` | x | Mentor explain selection |
| `<leader>cml` | n | Mentor local diagnostics |
| `<leader>mm` | n | Open or hide Mentor chat |
| `<leader>mf` | n | Explain the enclosing function and its callers |
| `<leader>mf` | x | Explain the selected lines in chat |
| `<leader>ms` | n | Explain the symbol under the cursor and its uses |
| `<leader>mr` | n | Review the enclosing function |
| `<leader>mr` | x | Review the selected lines in chat |
| `<leader>mt` | n | Suggest tests for the enclosing function |
| `<leader>mt` | x | Suggest tests for the selected lines |
| `<leader>mw` | n | Propose code for the current file |
| `<leader>mi` | n | Preview inserting proposed code |
| `<leader>mn` | n | Start a new Mentor conversation |
| `<leader>mx` | n | Cancel the pending Mentor request |

#### Mentor chat (Space mm)

| Key | Mode | Action |
| --- | --- | --- |
| `i` | n | From the transcript, write a question or follow-up |
| `<C-s>` | n/i | Submit your question from the composer |
| `<CR>` | n | Submit from the composer or jump from a citation to source |
| `p` | n | Preview inserting the code from the current reply |
| `<Tab>` | n | Move from the composer to the transcript or from transcript to code |
| `q` | n | Hide chat and keep the conversation |

#### Mentor preview and standalone hints

| Key | Mode | Action |
| --- | --- | --- |
| `y` | n | Send the exact context shown in the consent preview |
| `y` | n | Confirm a code insertion in its preview |
| `s / h / e` | n | Ask a guiding question / hint / explanation from the result |
| `x / p` | n | Request a learning example / diff for manual review |
| `<CR>` | n | Return to the cited line in the source |
| `q / <Esc>` | n | Close preview or standalone result and cancel its pending request |
<!-- /package-keys -->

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
- When installed in Custom, Copilot is disabled initially. `Space cpt` enables it;
  `Space cpa` configures authentication. Insert-mode `Ctrl-g Ctrl-y` accepts,
  `Ctrl-g Ctrl-n`/`Ctrl-g Ctrl-p` cycle, `Ctrl-g Ctrl-e` dismisses suggestions.
- With `ai-mentor` selected in Custom, `Space mm` opens the right-hand chat.
  From code, `Space mf` explains the enclosing function and its callers, while
  `Space ms` explains the symbol under the cursor. See the **Mentor** group
  in `Space h` for the other actions. In the preview, press `y` to send the
  displayed context or `q` to cancel. Press `i` in the transcript to compose a
  follow-up, `Ctrl-S` to submit it, or `Enter` on a citation to jump to code.
  The chat renders Markdown automatically. `Space dr` toggles its formatting.
  `Space mw` asks for code. `Space mi` or `p` on a write reply opens the
  insertion preview. `y` confirms the buffer edit. `u` undoes it.
  `q` hides the chat and keeps the conversation for that tab and project.
  The key is read from `OPENAI_API_KEY` or the explicitly configured plugin
  `.env`. Active mode (`:Mentor mode active`) adds local diagnostic indicators
  without background API requests. See the plugin README for prompts, privacy
  and budgets. `:checkhealth mentor` checks the local setup.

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
The installer’s Python group includes Ruff, Black and isort. A project environment can supply its own versions.
To use isort and Black by default, set `vim.g.nvim_ide_python_formatter = "black"`
before setup. Ruff is used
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
icon="$HOME/.local/share/icons/hicolor/256x256/apps/vimwok-ide.png"
install -Dm644 "$HOME/.config/nvim/extras/vimwok-ide.png" "$icon"
desktop-file-install --dir="$HOME/.local/share/applications" \
  --set-key=Icon --set-value="$icon" "$HOME/.config/nvim/extras/nvim-ide.desktop"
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
