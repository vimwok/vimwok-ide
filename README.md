# Neovim IDE - Professional Tab-Focused Development Environment

A modern Neovim configuration for Python/Django, Go, C/C++ (PlatformIO), and web development. Tab-centric workflow, floating UI, Ukrainian keyboard support, 50+ plugins.

## Key Philosophy

- **Tab-based workflow** - every file opens in its own tab, LSP navigation opens in tabs
- **Floating windows** - file explorer, tabs list, project history as centered modals
- **Minimal noise** - diagnostics via signs only, no virtual text
- **Lazy loading** - plugins load on demand, themes load when selected
- **Ukrainian layout** - all keybindings work with Ukrainian keyboard via langmap

## Installation

### 1. System Dependencies

```bash
sudo apt update && sudo apt install -y \
  nodejs npm build-essential cmake gettext ninja-build unzip curl git \
  libtool libtool-bin autoconf automake pkg-config \
  clangd golang-go fd-find luarocks cargo composer xclip \
  python3-pip ripgrep codespell \
  libssl-dev libfreetype6-dev libfontconfig1-dev \
  libxcb-shape0-dev libxcb-xfixes0-dev \
  libxkbcommon-dev libxkbcommon-x11-dev libegl1-mesa-dev
```

### 2. Nerd Fonts

```bash
mkdir -p ~/.local/share/fonts && cd /tmp && \
for f in JetBrainsMono FiraCode UbuntuMono Hack CascadiaCode; do
  wget -q "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/${f}.zip"
  unzip -oq "${f}.zip" -d ~/.local/share/fonts/
  rm "${f}.zip"
done && fc-cache -fv
```

Set **UbuntuMono Nerd Font Mono** (or any installed Nerd Font) as your terminal font.

### 3. Neovim 0.11+

```bash
# x86_64
curl -LO https://github.com/neovim/neovim/releases/download/v0.11.5/nvim-linux-x86_64.tar.gz
tar xzf nvim-linux-x86_64.tar.gz && sudo mv nvim-linux-x86_64 /opt/nvim

# arm64
curl -LO https://github.com/neovim/neovim/releases/download/v0.11.5/nvim-linux-arm64.tar.gz
tar xzf nvim-linux-arm64.tar.gz && sudo mv nvim-linux-arm64 /opt/nvim

sudo ln -sf /opt/nvim/bin/nvim /usr/bin/nvim
```

### 4. Install Config

```bash
# Backup existing config
[ -d ~/.config/nvim ] && mv ~/.config/nvim ~/.config/nvim.bak.$(date +%s)
rm -rf ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim

# Clone and install
git clone --depth 1 https://github.com/orbisgloria/nvim-ide ~/.config/nvim
nvim --headless "+Lazy! sync" "+qa"
nvim  # First launch - plugins install automatically
```

### 5. External Tools

Most LSP servers are installed automatically via Mason (`:Mason` to manage).
Some tools require manual installation:

```bash
# Python
pip3 install ruff mypy
# Or inside project venv: pip install ruff mypy

# Django templates (requires pipx)
sudo apt install pipx
pipx install djlint
pipx ensurepath

# Go (requires Go 1.22+)
# If system Go is too old, install from backports:
#   sudo apt install -t oldstable-backports golang-go
go install golang.org/x/tools/gopls@latest    # Go LSP
go install mvdan.cc/sh/v3/cmd/shfmt@latest    # Bash formatter

# Node.js tools
npm install -g prettier    # JS/TS/Markdown formatter

# Lua
cargo install stylua        # Lua formatter (or: brew install stylua)

# C/C++ (ARM64 - Mason can't install, use system package)
sudo apt install clangd
# x86_64: installed automatically via Mason
```

**Auto-installed by Mason** (no action needed): pyright, ruff, ts_ls, html, cssls,
emmet_ls, dockerls, yamlls, jsonls, lua_ls, bashls, vue_ls.

### 6. NVimIDE — Desktop Entry (Alacritty + Neovim)

Install [Alacritty](https://alacritty.org/) terminal:

```bash
sudo apt install alacritty
```

Configure font (Nerd Fonts are already installed in step 2):

```bash
mkdir -p ~/.config/alacritty
cat > ~/.config/alacritty/alacritty.toml << 'EOF'
[font]
size = 13.0

[font.normal]
family = "UbuntuMono Nerd Font"
style = "Regular"

[font.bold]
family = "UbuntuMono Nerd Font"
style = "Bold"

[font.italic]
family = "UbuntuMono Nerd Font"
style = "Italic"

[font.bold_italic]
family = "UbuntuMono Nerd Font"
style = "Bold Italic"
EOF
```

> `startup_mode = "Maximized"` is a [known bug](https://github.com/alacritty/alacritty/issues/5920) in Alacritty on X11 — use the wrapper script below instead.

Create a wrapper that launches Alacritty and maximizes the window via `wmctrl`:

```bash
mkdir -p ~/.local/bin
cat > ~/.local/bin/nvim-ide << 'EOF'
#!/bin/bash
alacritty --class NVimIDE -e nvim "$@" &
PID=$!
for i in {1..20}; do
    WIN=$(wmctrl -lp | awk -v p=$PID '$3==p {print $1; exit}')
    [ -n "$WIN" ] && break
    sleep 0.1
done
[ -n "$WIN" ] && wmctrl -i -b add,maximized_vert,maximized_horz -r "$WIN"
EOF
chmod +x ~/.local/bin/nvim-ide
```

Copy Neovim icon to user icon directory:

```bash
mkdir -p ~/.local/share/icons/hicolor/128x128/apps && \
  cp /opt/nvim/share/icons/hicolor/128x128/apps/nvim.png \
     ~/.local/share/icons/hicolor/128x128/apps/
```

Create desktop entry:

```bash
mkdir -p ~/.local/share/applications
cat > ~/.local/share/applications/nvim-ide.desktop << 'EOF'
[Desktop Entry]
Version=1.0
Type=Application
Name=NVimIDE
GenericName=Text Editor
Comment=Professional code editor powered by Neovim
Exec=/home/vals/.local/bin/nvim-ide %F
Icon=nvim
Terminal=false
Categories=Utility;Development;TextEditor;
StartupNotify=true
StartupWMClass=NVimIDE
MimeType=text/plain;text/x-makefile;text/x-c++hdr;text/x-c++src;text/x-chdr;text/x-csrc;text/x-java;text/x-moc;text/x-pascal;text/x-tcl;text/x-tex;application/x-shellscript;text/x-c;text/x-c++;
Actions=NewWindow;

[Desktop Action NewWindow]
Name=New Window
Exec=/home/vals/.local/bin/nvim-ide
OnlyShowIn=Cinnamon;GNOME;KDE;XFCE;Unity;
EOF
```

Update desktop menu:

```bash
update-desktop-database ~/.local/share/applications
```

After this, **NVimIDE** appears in the application menu and can be set as the default text editor.

---

## Keybindings

Leader key: `Space`

### Function Keys

| Key | Action |
|-----|--------|
| `F2` | Save and format |
| `F5` / `F6` | Previous / Next tab |
| `F7` | Code Inspector (symbols) |
| `F8` | Tabs list |
| `F9` | File explorer |
| `F10` | Buffers list |

### Tab Navigation

| Key | Action |
|-----|--------|
| `Alt+Left/Right` | Previous / Next tab |
| `Alt+1..9` | Jump to tab 1-9 |
| `Alt+h/l` | Move tab left/right |
| `Ctrl+t` | New tab |
| `<leader>tq` | Smart close tab |
| `<leader>tc` | Close all saved tabs |
| `<leader>tO` | Close other tabs |
| `ZZ` | Save and smart close |

### LSP Navigation

| Key | Action |
|-----|--------|
| `gd` | Go to definition (new tab) |
| `gD` | Go to declaration (new tab) |
| `gi` | Go to implementation (new tab) |
| `gr` | Show references |
| `K` | Hover documentation |
| `Ctrl+k` | Signature help |
| `<leader>ca` | Code action |
| `<leader>cn` | Rename symbol |
| `<leader>f` | Format buffer |
| `Ctrl+LeftMouse` | Go to definition |

### Diagnostics

| Key | Action |
|-----|--------|
| `[d` / `]d` | Previous / Next diagnostic |
| `gl` | Line diagnostics |
| `gL` | Diagnostics quickfix |
| `<leader>cC` | Workspace diagnostics (Trouble) |

### File Explorer (`F9` / `<leader>ee`)

| Key | Action |
|-----|--------|
| `Enter` | Open file / toggle folder |
| `n` | New file/folder |
| `d` | Delete |
| `r` | Rename |
| `c` / `x` / `p` | Copy / Cut / Paste |
| `t` | Toggle folder (recursive) |
| `T` | Close all folders |
| `/` or `F` | Filter files |
| `X` | Clear filter |
| `H` | Toggle dotfiles |
| `C` | Set root to cursor |
| `P` | Go to parent |
| `Esc` | Close |

Footer hints are shown at the bottom of the window.

### Project History (`<leader>eh`)

| Key | Action |
|-----|--------|
| `/` or `i` | Enter filter mode |
| `Enter` | Open project |
| `d` | Delete entry |
| `C` | Clear all history |
| `j/k` | Navigate |
| `q` / `Esc` | Close |

Live search filters projects in real-time. Navigation works from filter mode via `Ctrl+j/k` or arrows.

### Tabs List (`F8` / `<leader>et`)

| Key | Action |
|-----|--------|
| `/` or `i` | Enter filter mode |
| `Enter` | Switch to tab |
| `d` | Close tab |
| `j/k` | Navigate |
| `q` / `Esc` | Close |

### Search (Telescope) `<leader>f`

| Key | Action |
|-----|--------|
| `<leader>ff` | Find files |
| `<leader>fg` | Live grep |
| `<leader>fG` | Live grep (include ignored) |
| `<leader>fb` | Buffers |
| `<leader>fo` | Recent files |
| `<leader>fd` | Document symbols |
| `<leader>fc` | Find & replace |
| `<leader>fx` | Replace current word |
| `<leader>fp` | Copy file path |

### Git `<leader>g`

| Key | Action |
|-----|--------|
| `]c` / `[c` | Next / Previous hunk |
| `<leader>gs` | Stage hunk |
| `<leader>gr` | Reset hunk |
| `<leader>gp` | Preview hunk |
| `<leader>gb` | Blame line |
| `<leader>gt` | Toggle line blame |
| `<leader>gd` | Diff this |

### Formatting `<leader>d`

| Key | Action |
|-----|--------|
| `<leader>df` | Format document (auto-detects language) |
| `<leader>xf` | Toggle format on save |
| `<leader>ci` | Organize imports (Python/ruff) |
| `<leader>cu` | Remove unused imports (Python/ruff) |
| `<leader>ds2` / `<leader>ds4` | Set 2/4 spaces |
| `<leader>dst` | Toggle tabs/spaces |
| `<leader>dc0` | Toggle colorcolumn |

### Terminal `<leader>xt`

| Key | Action |
|-----|--------|
| `Ctrl+\` | Toggle terminal |
| `<leader>xtf` | Float terminal |
| `<leader>xth` | Horizontal terminal |
| `<leader>xtv` | Vertical terminal |
| `<leader>xtp` | Python REPL (venv-aware) |
| `<leader>xtn` | Node.js REPL |

### Flash Navigation

| Key | Action |
|-----|--------|
| `<leader>fs` | Flash jump |
| `<leader>fS` | Flash treesitter |

### Theme `<leader>u`

| Key | Action |
|-----|--------|
| `<leader>ut` | Theme switcher (live preview) |
| `<leader>us` | Set permanent theme |
| `<leader>ui` | Theme info |
| `<leader>uI` | Toggle indent guides |

### Aerial (Code Outline) `<leader>a`

| Key | Action |
|-----|--------|
| `<leader>aa` | Toggle outline |
| `<leader>af` | Find symbols |

### Copilot `<leader>co`

| Key | Action |
|-----|--------|
| `<leader>cot` | Toggle Copilot |
| `<leader>cos` | Copilot status |
| `<leader>cose` | Setup (first-time) |
| `<leader>cosi` | Sign in |
| `<leader>coso` | Sign out |

When active (Insert mode): `Ctrl+J` accept, `Ctrl+H` dismiss, `Ctrl+N/P` next/prev suggestion.

### Command Palette

| Key | Action |
|-----|--------|
| `Space` | Leader menu |
| `<leader><leader>` | Search all commands |
| `<leader>?` | Browse by groups |

---

## Language Support

### Python
- **LSP:** pyright (types) + ruff (linting/formatting)
- **Formatter:** ruff via LSP (`<leader>df`)
- **Features:** auto venv detection, organize imports, remove unused imports, Django support
- **Settings:** 4 spaces, colorcolumn 79

### Go
- **LSP:** gopls (gofumpt, auto-import) - requires Go 1.22+ and `go install golang.org/x/tools/gopls@latest`
- **Auto-format on save:** organize imports + format
- **Settings:** tabs (width 4), colorcolumn 79

### C/C++ (PlatformIO)
- **LSP:** clangd (system-installed, with clang-tidy)
- **Formatter:** clangd or clang-format fallback
- **PlatformIO:** `platformio.ini` detected as project root, `.pio/` excluded from search
- **Settings:** 4 spaces, colorcolumn 79

### JavaScript / TypeScript
- **LSP:** ts_ls
- **Formatter:** prettier (`npm i -g prettier`)
- **Settings:** 2 spaces

### Vue.js
- **LSP:** vue_ls (Volar)
- **Settings:** 2 spaces

### Lua
- **LSP:** lua_ls (Neovim API aware)
- **Formatter:** stylua
- **Settings:** 2 spaces

### HTML / CSS / SCSS
- **LSP:** html + emmet_ls, cssls
- **Settings:** HTML 4 spaces, CSS 2 spaces

### Django Templates
- **Dual syntax engine:** treesitter + vim regex for `<script>`/`<style>` highlighting
- **Formatter:** djlint (`pipx install djlint`) - format via `<leader>df`
- **Settings:** 4 spaces

### Bash / Shell
- **LSP:** bashls
- **Formatter:** shfmt (`go install mvdan.cc/sh/v3/cmd/shfmt@latest`)
- **Settings:** 2 spaces

### Markdown
- **LSP:** marksman
- **Formatter:** prettier (`npm i -g prettier`)
- **Render:** render-markdown plugin (toggle with `<leader>dr`)
- **Settings:** dynamic wrapping at 80-120 chars

### Docker / YAML / JSON
- **LSP:** dockerls, yamlls, jsonls (with schemastore)

---

## PlatformIO Setup

This config supports PlatformIO out of the box:

1. **clangd** is configured with `--background-index`, `--clang-tidy`, `--header-insertion=iwyu`
2. **Project detection** recognizes `platformio.ini`
3. **Telescope** ignores `.pio/` and `.pioenvs/` build directories
4. **Formatting** via clangd LSP or clang-format fallback

For best results, generate `compile_commands.json`:

```bash
pio run -t compiledb
```

This gives clangd full knowledge of include paths and compiler flags.

---

## Copilot Setup

Copilot is **disabled by default** and lazy-loaded.

### First-Time Setup

1. Install Node.js 18+ (required by Copilot):
```bash
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt install -y nodejs
```

2. In Neovim: `<leader>cose` (Copilot Setup)
3. Open https://github.com/login/device and enter the code shown
4. Toggle on/off anytime with `<leader>cot`

### Usage

| Key | Action |
|-----|--------|
| `<leader>cot` | Toggle on/off |
| `Ctrl+J` | Accept suggestion (Insert mode) |
| `Ctrl+H` | Dismiss suggestion |
| `Ctrl+N/P` | Next/Previous suggestion |

---

## Themes

Available themes (switch with `<leader>ut`):

- **Catppuccin** (Mocha, Latte, Frappe, Macchiato) - default
- **TokyoNight** (Night, Storm, Day, Moon)
- **Gruvbox Material**
- **Kanagawa**
- **Nord**
- **OneDark**

Save permanently with `<leader>us`. Stored in `~/.config/nvim/.last_colorscheme`.

---

## Project Structure

```
~/.config/nvim/
├── init.lua                       # Entry point, basic settings
├── lua/
│   ├── config/                    # Core modules
│   │   ├── keymaps.lua            # Base keybindings
│   │   ├── langmap.lua            # Ukrainian keyboard support
│   │   ├── nvim-tabs.lua          # Smart tab management
│   │   ├── tabs-list.lua          # Tabs list floating window
│   │   ├── filetype-settings.lua  # Per-language settings
│   │   ├── auto-reload.lua        # Config hot-reload
│   │   ├── python-venv.lua        # Venv auto-detection
│   │   ├── project-detector.lua   # Project type detection
│   │   ├── floating-windows.lua   # Floating window utilities
│   │   └── highlights.lua         # Custom highlights
│   └── plugins/                   # Plugin specs (lazy.nvim)
│       ├── lsp.lua                # All LSP servers
│       ├── mason.lua              # LSP installer
│       ├── formatting.lua         # Formatters (ruff/stylua/shfmt/prettier/clangd)
│       ├── nvim-tree.lua          # File explorer + project history
│       ├── nvim-cmp.lua           # Autocompletion
│       ├── additional.lua         # Treesitter, Telescope, Git, Terminal
│       ├── legendary.lua          # Command palette
│       ├── theme.lua              # Theme switcher
│       ├── copilot.lua            # GitHub Copilot (lazy)
│       ├── aerial.lua             # Code outline
│       ├── trouble.lua            # Diagnostics list
│       └── ...
├── ftplugin/                      # Language-specific settings
│   ├── python.lua, go.lua, c.lua, cpp.lua, lua.lua
│   ├── javascript.lua, typescript.lua, vue.lua
│   ├── html.lua, htmldjango.lua, css.lua, scss.lua
│   ├── json.lua, yaml.lua, dockerfile.lua, sh.lua
│   └── markdown.lua, rst.lua, ini.lua, toml.lua
└── after/queries/                 # Custom treesitter queries
    └── htmldjango/injections.scm  # JS/CSS in Django templates
```

---

## Commands

| Command | Description |
|---------|-------------|
| `:InstallPythonTools` | Install ruff + mypy |
| `:PythonToolsStatus` | Check Python tools |
| `:CreatePyprojectToml` | Create pyproject.toml template |
| `:CreatePyrightConfig` | Create pyrightconfig.json |
| `:ThemeSwitcher` | Theme picker |
| `:NvimTreeModal` | File explorer |
| `:NvimTreeRootHistory` | Project history |
| `:TabsList` | Tabs list |
| `:CodeInspector` | Symbol browser |
| `:VenvActivate` / `:VenvStatus` | Python venv management |
| `:ReloadConfig` | Hot-reload config |

---

## Tips

1. Press `Space` to see all available command groups
2. Use `F7`-`F10` for instant access to panels
3. `gd` opens definitions in new tabs - use `Alt+Left/Right` to jump back
4. `/` works as filter in file explorer, tabs list, and project history
5. `:Mason` to manage LSP servers
6. Python venvs activate automatically when you open a project with `.venv/`
