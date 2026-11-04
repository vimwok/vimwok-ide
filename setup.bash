#!/usr/bin/env bash
# Inspect the host, choose components, and install only the selected ones.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
PROFILE=easy
[[ ! -f "$ROOT/lua/plugins/dashboard.lua" ]] || PROFILE=ide
APP=nvim-easy
[[ "$PROFILE" != ide ]] || APP=nvim
MODE=menu
SELECTION=
DRY=0
FONT='UbuntuMono Nerd Font'
declare -a IDS=(editor config)
declare -A LABEL=() DEFAULT=() CHOSEN=()
LABEL[editor]='Compatible Neovim (keeps a compatible version)'
LABEL[config]='Editor configuration (backs up the existing one)'
DEFAULT[editor]=ON; DEFAULT[config]=ON
if [[ "$PROFILE" == ide && -z "${SSH_CONNECTION:-}" && -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then DEFAULT[font]=ON; fi
if [[ "$PROFILE" == ide ]]; then
    IDS+=(plugins parsers python web lua shell go rust cpp terminal clipboard)
    LABEL[plugins]='Restore the editor plugins from lazy-lock.json'
    LABEL[parsers]='Tree-sitter syntax parsers (requires a C compiler)'
    LABEL[python]='Python: interpreter, venv, pyright and Ruff'
    LABEL[web]='Web: Node.js, JS/TS/HTML/CSS/JSON/YAML, prettierd'
    LABEL[lua]='Lua: language server and StyLua'
    LABEL[shell]='Shell: bash-language-server and shfmt'
    LABEL[go]='Go: Go toolchain, gofmt and gopls'
    LABEL[rust]='Rust: Cargo and rustfmt'
    LABEL[cpp]='C/C++: clangd and clang-format'
    LABEL[terminal]='Alacritty, font profile and desktop launcher'
    LABEL[clipboard]='Clipboard (wl-clipboard on Wayland, xclip on X11)'
    DEFAULT[plugins]=ON; DEFAULT[parsers]=ON
fi
IDS+=(font tmux)
LABEL[font]="Font: $FONT (where the terminal is)"
LABEL[tmux]='tmux and optional true-colour configuration'
usage() {
    cat <<EOF
Usage: bash setup.bash [--check | --install id,id,...] [--dry-run] [--appname NAME]
Without arguments: checklist (whiptail, or a plain terminal menu).
--check       Inspect only; do not change files, packages or configuration.
--install     Install this explicit selection without opening the menu.
--dry-run     Show the selected plan without performing it.
--appname     XDG configuration name (default: $APP).
Components: ${IDS[*]}
Easy installs no plugins, language runtimes or parsers and has no build steps.
Downloads are pinned and checked with SHA-256. OS packages use apt on Debian/Ubuntu.
EOF
}
while (($#)); do
    case "$1" in
        --check) MODE=check; shift ;;
        --install) [[ $# -ge 2 ]] || { usage >&2; exit 2; }; MODE=install; SELECTION=$2; shift 2 ;;
        --dry-run) DRY=1; shift ;;
        --appname) [[ $# -ge 2 ]] || { usage >&2; exit 2; }; APP=$2; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
    esac
done
[[ "$APP" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]] || { printf 'Invalid app name\n' >&2; exit 2; }
TARGET=${XDG_CONFIG_HOME:-$HOME/.config}/$APP
DATA=${XDG_DATA_HOME:-$HOME/.local/share}/$APP
MIN=0.10.0; [[ "$PROFILE" != ide ]] || MIN=0.11.3
CALLER_PATH=$PATH
export PATH="$HOME/.local/bin:$PATH"
available() { command -v "$1" >/dev/null 2>&1; }
# The same locations that lua/config/tools.lua adds to the editor's PATH.
declare -a TOOL_DIRS=("${CARGO_HOME:-$HOME/.cargo}/bin" "${GOROOT:-/usr/local/go}/bin" "$DATA/mason/bin")
IFS=: read -ra go_roots <<< "${GOPATH:-$HOME/go}"
for go_root in "${go_roots[@]}"; do TOOL_DIRS+=("$go_root/bin"); done
found() {
    available "$1" && return 0
    local dir
    for dir in "${TOOL_DIRS[@]}"; do [[ -x "$dir/$1" ]] && return 0; done
    return 1
}
tools_for() {
    case "$1" in
        python) printf '%s\n' pyright-langserver ruff ;;
        web) printf '%s\n' typescript-language-server vscode-html-language-server vscode-css-language-server \
            vscode-json-language-server yaml-language-server prettierd ;;
        lua) printf '%s\n' lua-language-server stylua ;;
        shell) printf '%s\n' bash-language-server shfmt ;;
        go) printf '%s\n' go gopls ;;
        rust) printf '%s\n' cargo rustfmt ;;
        cpp) printf '%s\n' clangd clang-format ;;
    esac
}
all_tools() {
    local tool
    while IFS= read -r tool; do found "$tool" || return 1; done < <(tools_for "$1")
}
any_tool() {
    local tool
    while IFS= read -r tool; do found "$tool" && return 0; done < <(tools_for "$1")
    return 1
}
# True colour may be set directly or in a file that the tmux configuration sources.
tmux_colour_ok() {
    local pattern='terminal-(overrides|features).*(Tc|RGB)' conf file
    for conf in "$HOME/.tmux.conf" "${XDG_CONFIG_HOME:-$HOME/.config}/tmux/tmux.conf"; do
        [[ -f "$conf" ]] || continue
        grep -Eq "$pattern" "$conf" && return 0
        while IFS= read -r file; do
            file=${file/#\~/$HOME}
            [[ -f "$file" ]] && grep -Eq "$pattern" "$file" && return 0
        done < <(sed -nE 's/^[[:space:]]*source-file[[:space:]]+(-q[[:space:]]+)?"?([^" ]+)"?.*/\2/p' "$conf")
    done
    return 1
}
version_ok() {
    local value minimum=$2
    value=$1
    [[ "$(printf '%s\n%s\n' "$minimum" "$value" | sort -V | head -n 1)" == "$minimum" ]]
}
editor_ok() {
    available nvim || return 1
    local version
    version=$(nvim --version | sed -n '1s/.*v\([0-9]*\.[0-9]*\.[0-9]*\).*/\1/p')
    [[ -n "$version" ]] && version_ok "$version" "$MIN"
}
font_ok() {
    available fc-match && [[ "$(fc-match -f '%{family}' "$FONT")" == *"$FONT"* ]]
}
config_ok() {
    [[ -f "$TARGET/init.lua" ]] && cmp -s "$ROOT/init.lua" "$TARGET/init.lua" || return 1
    local file dir
    for dir in lua ftplugin after; do
        [[ -d "$ROOT/$dir" ]] || continue
        while IFS= read -r -d '' file; do
            cmp -s "$file" "$TARGET/${file#"$ROOT/"}" || return 1
        done < <(find "$ROOT/$dir" -type f -print0)
    done
    if [[ -f "$ROOT/lazy-lock.json" ]]; then cmp -s "$ROOT/lazy-lock.json" "$TARGET/lazy-lock.json" || return 1; fi
    if [[ "$PROFILE" == easy && -f "$TARGET/lua/plugins.lua" ]]; then return 1; fi
}
status() {
    case "$1" in
        editor) editor_ok ;;
        config) config_ok ;;
        font) font_ok ;;
        plugins)
            [[ -f "$DATA/lazy/lazy.nvim/lua/lazy/init.lua" ]] || return 1
            while IFS= read -r plugin; do [[ -d "$DATA/lazy/$plugin" ]] || return 1; done \
                < <(sed -n 's/^  "\([^"]*\)".*/\1/p' "$ROOT/lazy-lock.json") ;;
        parsers) [[ -f "$DATA/lazy/nvim-treesitter/parser/lua.so" ]] ;;
        python) found python3 && all_tools python ;;
        web|lua|shell|go|rust|cpp) all_tools "$1" ;;
        terminal) found alacritty && [[ -x "$HOME/.local/bin/nvim-ide" ]] ;;
        clipboard)
            if [[ -n "${WAYLAND_DISPLAY:-}" ]] && found wl-copy; then return 0; fi
            [[ -n "${DISPLAY:-}" || -z "${WAYLAND_DISPLAY:-}" ]] && { found xclip || found xsel; } ;;
        tmux) found tmux && tmux_colour_ok ;;
        *) return 1 ;;
    esac
}
# Separates "present but incomplete" from "not present at all".
state() {
    if status "$1"; then printf 'OK'; return; fi
    case "$1" in
        editor) if available nvim; then printf 'old'; return; fi ;;
        config) if [[ -e "$TARGET" ]]; then printf 'differs'; return; fi ;;
        plugins) if [[ -d "$DATA/lazy" ]]; then printf 'partial'; return; fi ;;
        python|web|lua|shell|go|rust|cpp) if any_tool "$1"; then printf 'partial'; return; fi ;;
        terminal) if found alacritty; then printf 'partial'; return; fi ;;
        tmux) if found tmux; then printf 'partial'; return; fi ;;
        font) if available fc-list && fc-list : family | grep -qi 'nerd font'; then printf 'other'; return; fi ;;
    esac
    printf 'missing'
}
inspect() {
    printf 'nvim-%s setup | config: %s\n' "$PROFILE" "$TARGET"
    printf 'Recommended font: %s, size 13 (the local Alacritty/Kitty profile).\n' "$FONT"
    [[ -z "${SSH_CONNECTION:-}" ]] || printf 'SSH: fonts belong on the client computer displaying this terminal.\n'
    local id
    for id in "${IDS[@]}"; do
        printf '%-9s [%-7s] %s\n' "$id" "$(state "$id")" "${LABEL[$id]}"
    done
    printf 'partial: some parts are present; old: Neovim is too old; differs: another configuration;\nother: a different Nerd Font. Selecting a component installs only what it lacks.\n'
}
if [[ "$MODE" == check ]]; then inspect; exit 0; fi
if [[ "$MODE" == menu ]]; then
    if [[ ! -t 0 ]]; then usage >&2; exit 2; fi
    menu_columns=${COLUMNS:-$(tput cols 2>/dev/null || printf 80)}
    menu_lines=${LINES:-$(tput lines 2>/dev/null || printf 24)}
    [[ "$menu_columns" =~ ^[0-9]+$ ]] || menu_columns=80
    [[ "$menu_lines" =~ ^[0-9]+$ ]] || menu_lines=24
    if available whiptail && ((DRY == 0 && menu_columns >= 60 && menu_lines >= 16)); then
        options=()
        id_width=0; item_width=0
        for id in "${IDS[@]}"; do
            item="[$(state "$id")] ${LABEL[$id]}"
            options+=("$id" "$item" "${DEFAULT[$id]:-OFF}")
            if ((${#id} > id_width)); then id_width=${#id}; fi
            if ((${#item} > item_width)); then item_width=${#item}; fi
        done
        # Fit the dialog to its longest row and the prompt instead of a fixed size.
        dialog_width=$((id_width + item_width + 12))
        if ((dialog_width < 67)); then dialog_width=67; fi
        if ((dialog_width > menu_columns - 2)); then dialog_width=$((menu_columns - 2)); fi
        list_height=${#IDS[@]}
        if ((list_height > menu_lines - 10)); then list_height=$((menu_lines - 10)); fi
        if ! SELECTION=$(whiptail --title "nvim-$PROFILE setup" --separate-output --checklist \
            'Space marks components; Enter installs. Working tools are kept.' \
            "$((list_height + 8))" "$dialog_width" "$list_height" "${options[@]}" 3>&1 1>&2 2>&3); then exit 0; fi
    else
        for id in "${IDS[@]}"; do [[ "${DEFAULT[$id]:-OFF}" != ON ]] || CHOSEN[$id]=1; done
        while true; do
            inspect
            printf '\nSelection (toggle a number; i installs; q cancels):\n'
            for i in "${!IDS[@]}"; do
                id=${IDS[$i]}; marker=' '; [[ -z "${CHOSEN[$id]:-}" ]] || marker=x
                printf '%2d [%s] %s\n' "$((i+1))" "$marker" "$id"
            done
            read -r answer || exit 0
            case "$answer" in
                q|Q) exit 0 ;;
                i|I) break ;;
                *) if [[ "$answer" =~ ^[0-9]+$ ]] && ((10#$answer >= 1 && 10#$answer <= ${#IDS[@]})); then
                    id=${IDS[$((10#$answer-1))]}
                    if [[ -n "${CHOSEN[$id]:-}" ]]; then unset 'CHOSEN[$id]'; else CHOSEN[$id]=1; fi
                fi ;;
            esac
        done
        SELECTION=$(printf '%s\n' "${!CHOSEN[@]}")
    fi
fi
for id in ${SELECTION//,/ }; do
    [[ " ${IDS[*]} " == *" $id "* ]] || { printf 'Unknown component: %s\n' "$id" >&2; exit 2; }
    CHOSEN[$id]=1
done
has() { [[ -n "${CHOSEN[$1]:-}" ]]; }
if [[ "$PROFILE" == ide ]]; then
    for id in parsers python web lua shell go; do
        if has "$id"; then CHOSEN[plugins]=1; fi
    done
    if has terminal; then CHOSEN[font]=1; CHOSEN[plugins]=1; fi
    if has plugins; then CHOSEN[editor]=1; CHOSEN[config]=1; fi
fi
if ((${#CHOSEN[@]} == 0)); then printf 'Nothing selected.\n'; exit 0; fi
printf '\nInstall plan for %s:\n' "$TARGET"
for id in "${IDS[@]}"; do
    if has "$id"; then
        marker=install; status "$id" && marker='already present / check'
        printf '  [%s] %s: %s\n' "$marker" "$id" "${LABEL[$id]}"
    fi
done
printf 'Existing configuration, plugins of another configuration and replaced user executables get timestamped backups.\n'
printf 'System packages: apt (sudo if needed); binaries/fonts: ~/.local; no global pip/npm installs.\n'
if ((DRY)); then printf 'Dry run: no changes made.\n'; exit 0; fi
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
stamp=$(date +%Y%m%d-%H%M%S).$$
declare -a packages=()
need() { found "$1" || packages+=("$2"); }
need_package() {
    if ! available dpkg-query || [[ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null || true)" != 'install ok installed' ]]; then
        packages+=("$1")
    fi
}
if has editor && ! editor_ok; then need curl curl; need tar tar; need gzip gzip; need_package ca-certificates; fi
if has font && ! font_ok; then need curl curl; need unzip unzip; need fc-cache fontconfig; need_package ca-certificates; fi
if has tmux; then need tmux tmux; fi
if [[ "$PROFILE" == ide ]]; then
    if has plugins || has parsers; then
        need git git; need rg ripgrep; need make build-essential; need cc build-essential
        need curl curl; need unzip unzip; need tar tar; need gzip gzip; need_package ca-certificates
    fi
    if has python; then need_package python3; need_package python3-venv; fi
    if has go; then need go golang-go; fi
    if has rust; then need cargo cargo; need rustfmt rustfmt; fi
    if has cpp; then need clangd clangd; need clang-format clang-format; fi
    if has terminal; then need alacritty alacritty; need desktop-file-validate desktop-file-utils; fi
    if has clipboard; then
        if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then need wl-copy wl-clipboard; else need xclip xclip; fi
    fi
    if has python || has web || has shell; then need curl curl; need xz xz-utils; need_package ca-certificates; fi
fi
if ((${#packages[@]})); then
    available apt-get || { printf 'Install these packages with your OS package manager: %s\n' "${packages[*]}" >&2; exit 1; }
    mapfile -t packages < <(printf '%s\n' "${packages[@]}" | sort -u)
    if [[ "$MODE" == menu ]]; then
        printf 'Missing system packages: %s\n' "${packages[*]}"
        read -r -p 'Install them with apt? [Y/n] ' answer || answer=n
        case "$answer" in
            ''|[Yy]*) ;;
            *) printf 'Cancelled: these packages are required for the selection.\n' >&2; exit 1 ;;
        esac
    fi
    elevated=(); if ((EUID != 0)); then available sudo || { printf 'sudo is required for OS packages\n' >&2; exit 1; }; elevated=(sudo); fi
    "${elevated[@]}" apt-get update
    "${elevated[@]}" apt-get install -y --no-install-recommends "${packages[@]}"
fi
fetch() {
    curl -fL --retry 3 "$1" -o "$2"
    printf '%s  %s\n' "$3" "$2" | sha256sum -c -
}
backup() { if [[ -e "$1" || -L "$1" ]]; then mv -- "$1" "$1.backup.$stamp"; fi; }
link_user() {
    mkdir -p "$HOME/.local/bin"
    if [[ -L "$HOME/.local/bin/$2" && "$(readlink "$HOME/.local/bin/$2")" == "$1" ]]; then return; fi
    backup "$HOME/.local/bin/$2"; ln -s -- "$1" "$HOME/.local/bin/$2"
}
if has editor && ! editor_ok; then
    [[ "$(uname -s)" == Linux ]] || { printf 'Automatic binary installation is supported on Linux.\n' >&2; exit 1; }
    case "$(uname -m)" in
        x86_64) platform=linux-x86_64; digest=b2f91117be5b5ea39edd7297156dc2a4a8df4add6c95a90809a8df19e7ab6f52 ;;
        aarch64|arm64) platform=linux-arm64; digest=ea4f9a31b11cc1477ff014aebb7b207684e7280f94ffa97abdab6cacd9b98519 ;;
        *) printf 'Upstream Neovim binary installation supports AMD64 and ARM64 Linux.\n' >&2; exit 1 ;;
    esac
    prefix=$HOME/.local/opt/nvim-0.11.5
    if [[ ! -x "$prefix/bin/nvim" ]]; then
        [[ ! -e "$prefix" ]] || { printf 'Incomplete existing installation: %s\n' "$prefix" >&2; exit 1; }
        fetch "https://github.com/neovim/neovim/releases/download/v0.11.5/nvim-$platform.tar.gz" "$work/nvim.tar.gz" "$digest"
        tar -xzf "$work/nvim.tar.gz" -C "$work"
        mkdir -p "$HOME/.local/opt"; mv -- "$work/nvim-$platform" "$prefix"
    fi
    link_user "$prefix/bin/nvim" nvim
fi
if [[ "$PROFILE" == ide ]] && { has python || has web || has shell; }; then
    node_version=0
    if available node; then node_version=$(node --version | sed 's/^v//'); fi
    if ! version_ok "$node_version" 22.0.0; then
        case "$(uname -m)" in
            x86_64) platform=linux-x64; digest=6c172a9ab6718f7b801fb5a7bd486af2ee5e32758086a04b84fcce2aa77095e6 ;;
            aarch64|arm64) platform=linux-arm64; digest=dbabf7a1cbf947e6059ffad2c27b80041db97dea1e553b62afdee7f13fca336e ;;
            *) printf 'Install Node.js 22+ for this architecture first.\n' >&2; exit 1 ;;
        esac
        prefix=$HOME/.local/opt/node-v24.22.1
        if [[ ! -x "$prefix/bin/node" ]]; then
            [[ ! -e "$prefix" ]] || { printf 'Incomplete installation: %s\n' "$prefix" >&2; exit 1; }
            fetch "https://nodejs.org/dist/v24.22.1/node-v24.22.1-$platform.tar.xz" "$work/node.tar.xz" "$digest"
            tar -xJf "$work/node.tar.xz" -C "$work"
            mkdir -p "$HOME/.local/opt"; mv -- "$work/node-v24.22.1-$platform" "$prefix"
        fi
        for executable in node npm npx; do link_user "$prefix/bin/$executable" "$executable"; done
    fi
fi
if has editor || { [[ "$PROFILE" == ide ]] && { has python || has web || has shell; }; }; then
    if [[ ! -f "$HOME/.profile" ]] || ! grep -Fq '.local/bin' "$HOME/.profile"; then
        [[ ! -f "$HOME/.profile" ]] || cp -p "$HOME/.profile" "$HOME/.profile.backup.$stamp"
        printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$HOME/.profile"
    fi
fi
if has font && ! font_ok; then
    fetch 'https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/UbuntuMono.zip' "$work/font.zip" \
        5d040e67a5649e6c189cf62b3f1ab9c50adbfecbd341288d3a0558979319209e
    font_dir=$HOME/.local/share/fonts/UbuntuMonoNerdFont
    mkdir -p "$font_dir"; unzip -jnq "$work/font.zip" '*.ttf' -d "$font_dir"; fc-cache -f "$font_dir"
fi
if has config && ! config_ok; then
    if [[ "$ROOT" != "$(cd "$TARGET" 2>/dev/null && pwd -P || true)" ]]; then
        staging=$TARGET.install.$stamp
        mkdir -p "$staging"
        tar -C "$ROOT" --exclude=.git -cf - . | tar -C "$staging" -xf -
        # Plugins of another configuration can sit on incompatible branches and break startup.
        if [[ "$PROFILE" == ide && ! -f "$TARGET/lua/plugins/dashboard.lua" ]]; then backup "$DATA/lazy"; fi
        backup "$TARGET"
        if ! mv -- "$staging" "$TARGET"; then
            [[ ! -e "$TARGET.backup.$stamp" ]] || mv -- "$TARGET.backup.$stamp" "$TARGET"
            exit 1
        fi
    fi
fi
if has tmux && ! tmux_colour_ok; then
    tmux_dir=${XDG_CONFIG_HOME:-$HOME/.config}/tmux
    mkdir -p "$tmux_dir"
    snippet=$tmux_dir/$APP.conf
    printf "# True colour for Neovim in tmux.\nset -as terminal-overrides ',*:Tc'\n" > "$work/tmux.conf"
    if [[ ! -f "$snippet" ]] || ! cmp -s "$snippet" "$work/tmux.conf"; then backup "$snippet"; cp "$work/tmux.conf" "$snippet"; fi
    source_line="source-file \"$snippet\""
    if [[ ! -f "$HOME/.tmux.conf" ]] || ! grep -Fxq "$source_line" "$HOME/.tmux.conf"; then
        [[ ! -f "$HOME/.tmux.conf" ]] || cp -p "$HOME/.tmux.conf" "$HOME/.tmux.conf.backup.$stamp"
        printf '\n%s\n' "$source_line" >> "$HOME/.tmux.conf"
    fi
fi
if [[ "$PROFILE" == ide ]] && has terminal; then
    terminal_dir=${XDG_CONFIG_HOME:-$HOME/.config}/alacritty
    mkdir -p "$terminal_dir" "$HOME/.local/bin" "$HOME/.local/share/applications"
    terminal_config=$terminal_dir/nvim-ide.toml
    cat > "$work/alacritty.toml" <<EOF
[font]
size = 13.0
[font.normal]
family = "$FONT"
style = "Regular"
[font.bold]
family = "$FONT"
style = "Bold"
[font.italic]
family = "$FONT"
style = "Italic"
EOF
    if [[ ! -f "$terminal_config" ]] || ! cmp -s "$terminal_config" "$work/alacritty.toml"; then backup "$terminal_config"; cp "$work/alacritty.toml" "$terminal_config"; fi
    printf '#!/usr/bin/env bash\nexport PATH="$HOME/.local/bin:$PATH"\nexport NVIM_APPNAME=%q\nif [[ ${1:-} == --terminal ]]; then shift; exec nvim "$@"; fi\nexec alacritty --config-file %q --class NVimIDE -o %q -e nvim "$@"\n' \
        "$APP" "$terminal_config" 'window.startup_mode="Maximized"' > "$work/launcher"
    if [[ ! -f "$HOME/.local/bin/nvim-ide" ]] || ! cmp -s "$HOME/.local/bin/nvim-ide" "$work/launcher"; then backup "$HOME/.local/bin/nvim-ide"; install -m 755 "$work/launcher" "$HOME/.local/bin/nvim-ide"; fi
    desktop=$HOME/.local/share/applications/nvim-ide.desktop
    [[ ! -f "$desktop" ]] || cp -p "$desktop" "$desktop.backup.$stamp"
    printf '[Desktop Entry]\nType=Application\nName=Neovim IDE\nExec="%s" %%F\nIcon=nvim\nTerminal=false\nCategories=Development;TextEditor;\n' "$HOME/.local/bin/nvim-ide" > "$desktop"
    desktop-file-validate "$desktop"
fi
run_nvim() { NVIM_APPNAME="$APP" nvim --headless -i NONE -n "$@"; }
if [[ "$PROFILE" == ide ]] && has plugins; then
    cat > "$work/plugins.lua" <<'LUA'
local ok, err = xpcall(function()
    require("lazy").restore({ wait = true, show = false })
    local failed = {}
    for name, plugin in pairs(require("lazy.core.config").plugins) do
        if not plugin._.installed or require("lazy.core.plugin").has_errors(plugin) then
            failed[#failed + 1] = name
        end
    end
    table.sort(failed)
    assert(#failed == 0, "Plugin installation failed: " .. table.concat(failed, ", "))
end, debug.traceback)
if not ok then vim.api.nvim_err_writeln(err); vim.cmd("cquit 1") else vim.cmd("qa!") end
LUA
    # A second pass resumes plugins whose clones failed on an unreliable network.
    NVIM_SETUP_SCRIPT="$work/plugins.lua" run_nvim '+lua dofile(vim.env.NVIM_SETUP_SCRIPT)' \
        || NVIM_SETUP_SCRIPT="$work/plugins.lua" run_nvim '+lua dofile(vim.env.NVIM_SETUP_SCRIPT)'
fi
if [[ "$PROFILE" == ide ]] && has parsers; then
    run_nvim '+lua require("lazy").load({plugins={"nvim-treesitter"}})' \
        '+TSInstallSync! python javascript typescript tsx vue go c cpp dockerfile bash markdown markdown_inline gitignore htmldjango lua json yaml html css scss rst toml vim vimdoc' '+qa!'
fi
if [[ "$PROFILE" == ide ]]; then
    mason=()
    add_mason() { found "$2" || mason+=("$1"); }
    if has python; then add_mason pyright pyright-langserver; add_mason ruff ruff; fi
    if has web; then
        add_mason typescript-language-server typescript-language-server
        add_mason html-lsp vscode-html-language-server
        add_mason css-lsp vscode-css-language-server
        add_mason json-lsp vscode-json-language-server
        add_mason yaml-language-server yaml-language-server
        add_mason prettierd prettierd
    fi
    if has lua; then add_mason lua-language-server lua-language-server; add_mason stylua stylua; fi
    if has shell; then add_mason bash-language-server bash-language-server; add_mason shfmt shfmt; fi
    if has go; then add_mason gopls gopls; fi
    if ((${#mason[@]})); then
        cat > "$work/mason.lua" <<'LUA'
local ok, err = xpcall(function()
    require("lazy").load({ plugins = { "mason.nvim" } })
    local registry = require("mason-registry")
    local ready = false
    registry.refresh(function() ready = true end)
    assert(vim.wait(120000, function() return ready end, 100), "Mason registry refresh timed out")
    local packages, pending, failures = {}, 0, {}
    for name in vim.env.NVIM_SETUP_MASON:gmatch("%S+") do
        local package = registry.get_package(name)
        packages[#packages + 1] = package
        if not package:is_installed() then
            pending = pending + 1
            package:install({}, function(success, failure)
                pending = pending - 1
                if not success then failures[#failures + 1] = name .. ": " .. tostring(failure) end
            end)
        end
    end
    assert(vim.wait(600000, function()
        return pending == 0
    end, 100), "Language tool installation timed out")
    assert(#failures == 0, table.concat(failures, "\n"))
    for _, package in ipairs(packages) do assert(package:is_installed(), "Installation failed: " .. package.name) end
end, debug.traceback)
if not ok then vim.api.nvim_err_writeln(err); vim.cmd("cquit 1") else vim.cmd("qa!") end
LUA
        NVIM_SETUP_MASON="${mason[*]}" NVIM_SETUP_SCRIPT="$work/mason.lua" \
            run_nvim '+lua dofile(vim.env.NVIM_SETUP_SCRIPT)'
    fi
fi
start=nvim
[[ "$APP" == nvim ]] || start="NVIM_APPNAME=$(printf %q "$APP") nvim"
if [[ "$(PATH=$CALLER_PATH; command -v nvim || true)" != "$(command -v nvim)" ]]; then
    start="export PATH=\"\$HOME/.local/bin:\$PATH\"; $start"
fi
printf '\nReady. Start with: %s\n' "$start"
printf 'If ~/.local/bin was added, open a new login session for desktop launchers.\n'
if has font; then printf 'Select "%s", size 13, in your terminal profile.\n' "$FONT"; fi
