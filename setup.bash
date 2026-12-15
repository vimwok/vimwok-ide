#!/usr/bin/env bash
# Inspect the host, choose components, and install only the selected ones.
# Run under Bash even when started as `sh setup.sh` or `zsh setup.sh`.
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
if [[ -z "${NVIM_SETUP_SOURCE:-}" && -f "$ROOT/setup.sh" ]]; then
    exec "$BASH" "$ROOT/setup.sh" "$@"
fi
ROOT=${NVIM_SETUP_SOURCE:-$ROOT}
os=$(uname -s)
manager=manual
case "$os" in
    Darwin) host="macOS $(sw_vers -productVersion)"; manager=brew ;;
    Linux)
        host=$(uname -sr)
        if [[ -r /etc/os-release ]]; then host=$(. /etc/os-release; echo "${PRETTY_NAME:-Linux}"); fi
        for candidate in apt-get dnf pacman; do
            if command -v "$candidate" >/dev/null; then manager=$candidate; break; fi
        done ;;
    *) host=$(uname -sr) ;;
esac
PROFILE=ide-server
[[ ! -f "$ROOT/lua/plugins/dashboard.lua" ]] || PROFILE=ide
APP=nvim-ide-server
[[ "$PROFILE" != ide ]] || APP=nvim
MODE=menu
SELECTION=
DRY=0
keep_config_backup=${NVIM_SETUP_KEEP_CONFIG_BACKUP:-1}
FONT='UbuntuMono Nerd Font'
declare -a IDS=(editor config)
declare -A LABEL=() DEFAULT=() CHOSEN=()
LABEL[editor]='Compatible Neovim (keeps a compatible version)'
LABEL[config]='Editor configuration'
DEFAULT[editor]=ON; DEFAULT[config]=ON
if [[ "$PROFILE" == ide && -z "${SSH_CONNECTION:-}" && -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then DEFAULT[font]=ON; fi
PARSERS=(python javascript typescript tsx vue go c cpp dockerfile bash markdown markdown_inline gitignore htmldjango lua json yaml html css scss rst toml vim vimdoc)
if [[ "$PROFILE" == ide ]]; then
    IDS+=(plugins parsers python web lua shell go rust cpp node terminal clipboard)
    LABEL[plugins]='Restore the editor plugins from lazy-lock.json'
    LABEL[parsers]='Tree-sitter parsers (C compiler)'
    LABEL[python]='Python: interpreter, venv, Pyright, Ruff, Black and isort'
    LABEL[web]='Node.js, web language servers, prettierd'
    LABEL[lua]='Lua: language server and StyLua'
    LABEL[shell]='Shell: bash-language-server and shfmt'
    LABEL[go]='Go: Go toolchain, gofmt and gopls'
    LABEL[rust]='Rust: Cargo and rustfmt'
    LABEL[cpp]='C/C++: clangd and clang-format'
    LABEL[node]='Node.js 22+ runtime'
    LABEL[terminal]='Alacritty, font profile and desktop launcher'
    if [[ "$os" == Darwin ]]; then LABEL[terminal]='Desktop launcher for Terminal.app or existing Alacritty'; fi
    LABEL[clipboard]='Clipboard (wl-clipboard on Wayland, xclip on X11)'
    DEFAULT[plugins]=ON; DEFAULT[parsers]=ON
fi
IDS+=(rg ruff font tmux)
LABEL[rg]='ripgrep'
LABEL[ruff]='Ruff formatter and linter'
LABEL[font]="$FONT"
LABEL[tmux]='tmux and optional true-colour configuration'
usage() {
    cat <<EOF
Usage: bash setup.bash [--check | --install id,id,...] [--dry-run] [--appname NAME]
Without arguments: plain terminal menu.
--check       Inspect only; do not change files, packages or configuration.
--install     Install this explicit selection without opening the menu.
--dry-run     Show the selected plan without performing it.
--appname     XDG configuration name (default: $APP).
Components: ${IDS[*]}
Server installs no external plugins, language runtimes or parsers and has no build steps.
Downloads are pinned and checked with SHA-256. OS packages use apt on Debian/Ubuntu.
EOF
}
while (($#)); do
    case "$1" in
        --yes) NVIM_SETUP_YES=1; shift ;;
        --dependency-status) MODE=states; SELECTION=$2; shift 2 ;;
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
case "$APP" in
    nvim|nvim-ide) launcher_id=nvim-ide; launcher_title='VimWok IDE' ;;
    nvim-ide-custom) launcher_id=$APP; launcher_title='VimWok IDE (Custom)' ;;
    *) launcher_id=nvim-ide-profile-$APP-gui; launcher_title="VimWok IDE ($APP)" ;;
esac
launcher_app="$HOME/Applications/$launcher_title.app"
launcher_icon="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps/vimwok-ide.png"
if [[ "$os" != Darwin && -f "$ROOT/extras/vimwok-ide.png" ]]; then
    # Desktop shells can cache icons by path even after their file contents change.
    icon_hash=$(sha256sum < "$ROOT/extras/vimwok-ide.png")
    launcher_icon="${launcher_icon%.png}-${icon_hash:0:16}.png"
fi
if [[ "$os" == Darwin && ! -d "$launcher_app" ]]; then
    legacy_app="$HOME/Applications/${launcher_title/#VimWok IDE/Neovim IDE}.app"
    if [[ -d "$legacy_app" ]]; then launcher_app=$legacy_app; fi
fi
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
        python) printf '%s\n' pyright-langserver ruff black isort ;;
        web) printf '%s\n' typescript-language-server vscode-html-language-server vscode-css-language-server \
            vscode-json-language-server yaml-language-server vue-language-server emmet-ls docker-langserver marksman prettierd ;;
        lua) printf '%s\n' lua-language-server stylua ;;
        shell) printf '%s\n' bash-language-server shfmt ;;
        go) printf '%s\n' go gofmt gopls ;;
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
node_ok() {
    local version
    version=$({ "${1:-node}" -p 'process.versions.node'; } 2>/dev/null) || return 1
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && version_ok "$version" 22.0.0
}
python_venv_ok() {
    available python3 && python3 -c 'import ensurepip, venv' >/dev/null 2>&1
}
font_ok() {
    available fc-match && [[ "$(fc-match -f '%{family}' "$FONT")" == *"$FONT"* ]]
}
config_ok() {
    [[ -f "$TARGET/init.lua" ]] && cmp -s "$ROOT/init.lua" "$TARGET/init.lua" || return 1
    local file dir
    if [[ -f "$ROOT/profile.lock" ]]; then
        cmp -s "$ROOT/profile.lock" "$TARGET/profile.lock" || return 1
        cmp -s "$ROOT/profile.conf" "$TARGET/profile.conf" || return 1
    fi
    for dir in lua ftplugin after pack extras bin packages; do
        [[ -d "$ROOT/$dir" ]] || continue
        while IFS= read -r -d '' file; do
            cmp -s "$file" "$TARGET/${file#"$ROOT/"}" || return 1
        done < <(find "$ROOT/$dir" -type f -print0)
    done
    for file in lazy-lock.json README.md README.UK.md SETUP_DEBIAN.md SETUP_DEBIAN.UK.md; do
        [[ ! -f "$ROOT/$file" ]] || cmp -s "$ROOT/$file" "$TARGET/$file" || return 1
    done
    if [[ "$PROFILE" == ide-server && -f "$TARGET/lua/plugins.lua" ]]; then return 1; fi
}
plugin_required() {
    local lock=$ROOT/profile.lock
    [[ -f "$lock" ]] || lock=$TARGET/profile.lock
    [[ -f "$lock" ]] || return 0
    local skip
    skip=$(sed -n 's/^skip_plugins=//p' "$lock")
    [[ ",$skip," != *",$1,"* ]]
}
status() {
    case "$1" in
        editor) editor_ok ;;
        config) config_ok ;;
        font) font_ok ;;
        node) node_ok ;;
        rg|ruff) found "$1" ;;
        plugins)
            [[ -f "$DATA/lazy/lazy.nvim/lua/lazy/init.lua" ]] || return 1
            while IFS= read -r plugin; do
                if plugin_required "$plugin"; then [[ -d "$DATA/lazy/$plugin" ]] || return 1; fi
            done \
                < <(sed -n 's/^  "\([^"]*\)".*/\1/p' "$ROOT/lazy-lock.json") ;;
        parsers)
            local parser
            for parser in "${PARSERS[@]}"; do [[ -f "$DATA/lazy/nvim-treesitter/parser/$parser.so" ]] || return 1; done ;;
        python) node_ok && python_venv_ok && all_tools python ;;
        web|shell) node_ok && all_tools "$1" ;;
        lua|go|rust|cpp) all_tools "$1" ;;
        terminal)
            [[ -x "$HOME/.local/bin/$launcher_id" ]] || return 1
            if [[ "$os" == Darwin ]]; then
                [[ -f "$launcher_app/Contents/Info.plist" ]]
            else
                local data_home=${XDG_DATA_HOME:-$HOME/.local/share}
                found alacritty && [[ -f "$data_home/applications/$launcher_id.desktop"
                    && -f "$launcher_icon" ]]
            fi ;;
        clipboard)
            if [[ "$os" == Darwin ]]; then found pbcopy && found pbpaste; return; fi
            if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then found wl-copy && found wl-paste; else found xclip || found xsel; fi ;;
        tmux) found tmux && tmux_colour_ok ;;
        *) return 1 ;;
    esac
}
# Separates "present but incomplete" from "not present at all".
state() {
    if status "$1"; then printf 'OK'; return; fi
    case "$1" in
        node) if available node; then printf 'old'; return; fi ;;
        editor) if available nvim; then printf 'old'; return; fi ;;
        config) if [[ -e "$TARGET" ]]; then printf 'differs'; return; fi ;;
        plugins) if [[ -d "$DATA/lazy" ]]; then printf 'partial'; return; fi ;;
        python|web|lua|shell|go|rust|cpp) if any_tool "$1"; then printf 'partial'; return; fi ;;
        terminal) if [[ "$os" == Darwin ]] || found alacritty; then printf 'partial'; return; fi ;;
        tmux) if found tmux; then printf 'partial'; return; fi ;;
        font) if available fc-list && fc-list : family | grep -qi 'nerd font'; then printf 'other'; return; fi ;;
    esac
    printf 'missing'
}
inspect() {
    printf 'nvim-%s setup | config: %s\n' "$PROFILE" "$TARGET"
    printf 'Recommended font: %s, size 14 (the local Alacritty/Kitty profile).\n' "$FONT"
    [[ -z "${SSH_CONNECTION:-}" ]] || printf 'SSH: fonts belong on the client computer displaying this terminal.\n'
    local id
    for id in "${IDS[@]}"; do
        printf '%-9s [%-7s] %s\n' "$id" "$(state "$id")" "${LABEL[$id]}"
    done
    printf 'partial: some parts are present; old: Neovim is too old; differs: another configuration;\nother: a different Nerd Font. Selecting a component installs only what it lacks.\n'
}
if [[ "$MODE" == states ]]; then
    IFS=, read -ra requested <<< "$SELECTION"
    for id in "${requested[@]}"; do
        printf '%s\t%s\t%s\n' "$id" "$(state "$id")" "${LABEL[$id]}"
    done
    exit 0
fi
printf 'Host: %s (%s), package manager: %s\n' "$host" "$(uname -m)" "$manager"
if [[ "$MODE" == check ]]; then inspect; [[ -n "$SELECTION" ]] || exit 0; DRY=1; fi
if [[ "$MODE" == menu ]]; then
    if [[ ! -t 0 ]]; then usage >&2; exit 2; fi
    for id in "${IDS[@]}"; do [[ "${DEFAULT[$id]:-OFF}" != ON ]] || CHOSEN[$id]=1; done
    while true; do
        if [[ -t 1 && ${TERM:-dumb} != dumb ]]; then tput clear 2>/dev/null || true; fi
        inspect
        printf '\nCOMPONENTS\n==========\n\nToggle a number, i installs, q cancels.\n'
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
for id in ${SELECTION//,/ }; do
    [[ " ${IDS[*]} " == *" $id "* ]] || { printf 'Unknown component: %s\n' "$id" >&2; exit 2; }
    CHOSEN[$id]=1
done
has() { [[ -n "${CHOSEN[$1]:-}" ]]; }
needs_node() { has node || has python || has web || has shell; }
if [[ "$PROFILE" == ide ]]; then
    for id in parsers python web lua shell go; do
        if has "$id"; then CHOSEN[plugins]=1; fi
    done
    if has terminal; then CHOSEN[font]=1; CHOSEN[plugins]=1; fi
    if has plugins; then CHOSEN[editor]=1; CHOSEN[config]=1; fi
fi
if ((${#CHOSEN[@]} == 0)); then printf 'Nothing selected.\n'; exit 0; fi
printf '\nInstall plan for %s:\n' "$TARGET"
printf '  install: setup adds what is missing; present: setup only checks it.\n'
for id in "${IDS[@]}"; do
    if has "$id"; then
        # Equal-width markers and an id column keep the plan aligned.
        marker=install; status "$id" && marker=present
        printf '  [%s]  %-10s %s\n' "$marker" "$id" "${LABEL[$id]}"
        if [[ "$marker" == install ]]; then
            missing_tools=()
            while IFS= read -r tool; do found "$tool" || missing_tools+=("$tool"); done < <(tools_for "$id")
            if ((${#missing_tools[@]})); then printf '%24sMissing: %s\n' '' "${missing_tools[*]}"; fi
        fi
    fi
done
if [[ "$keep_config_backup" == 0 ]]; then
    printf 'The previous configuration is kept until setup succeeds.\n'
else
    printf 'If a previous configuration exists, setup keeps a timestamped backup.\n'
fi
printf 'Incompatible plugin data and replaced user executables are backed up separately.\n'
declare -a packages=()
queue_package() {
    local pkg=$1
    case "$manager:$pkg" in
        dnf:python) pkg=python3 ;;
        brew:build-essential) printf 'Compiler tools: xcode-select --install\n' >&2; clt_missing=1; return ;;
        brew:golang-go|dnf:golang-go|pacman:golang-go) pkg=go; [[ "$manager" != dnf ]] || pkg=golang ;;
        brew:cargo|brew:rustfmt|pacman:cargo|pacman:rustfmt) pkg=rust ;;
        brew:clangd|brew:clang-format) pkg=llvm ;;
        dnf:clangd|dnf:clang-format) pkg=clang-tools-extra ;;
        pacman:clangd|pacman:clang-format) pkg=clang ;;
        dnf:build-essential) packages+=(gcc make); return ;;
        pacman:build-essential) pkg=base-devel ;;
        dnf:xz-utils|pacman:xz-utils|brew:xz-utils) pkg=xz ;;
    esac
    packages+=("$pkg")
}
clt_missing=0
need() { found "$1" || queue_package "$2"; }
need_package() {
    if [[ "$manager" != apt-get ]]; then
        case "$1" in
            python3) need python3 python ;;
            python3-venv) python_venv_ok || queue_package python ;;
            ca-certificates) [[ -s /etc/ssl/cert.pem || -s /etc/ssl/certs/ca-certificates.crt || -s /etc/pki/tls/certs/ca-bundle.crt ]] || queue_package ca-certificates ;;
        esac
        return
    fi
    if ! available dpkg-query || [[ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null || true)" != 'install ok installed' ]]; then
        packages+=("$1")
    fi
}
if has editor && ! editor_ok; then need curl curl; need tar tar; need gzip gzip; need_package ca-certificates; fi
if has font && ! font_ok; then need curl curl; need unzip unzip; need fc-cache fontconfig; need_package ca-certificates; fi
if has tmux; then need tmux tmux; fi
if has rg; then need rg ripgrep; fi
if has ruff && ! has python; then need ruff ruff; fi
if [[ "$PROFILE" == ide ]]; then
    if has plugins || has parsers; then
        need git git; need rg ripgrep; need make build-essential; need cc build-essential
        need curl curl; need unzip unzip; need tar tar; need gzip gzip; need_package ca-certificates
    fi
    if has python; then need_package python3; need_package python3-venv; fi
    if has go; then need go golang-go; need gofmt golang-go; fi
    if has rust; then need cargo cargo; need rustfmt rustfmt; fi
    if has cpp; then need clangd clangd; need clang-format clang-format; fi
    if has terminal && [[ "$os" != Darwin ]]; then
        need alacritty alacritty
        need desktop-file-validate desktop-file-utils
    fi
    if has clipboard && [[ "$os" != Darwin ]] && ! status clipboard; then
        if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then queue_package wl-clipboard; else queue_package xclip; fi
    fi
    if needs_node; then need curl curl; [[ "$os" != Linux ]] || need xz xz-utils; need_package ca-certificates; fi
fi
if [[ "$os" == Darwin ]]; then
    if { has plugins || has parsers; } && ! xcode-select -p >/dev/null 2>&1; then clt_missing=1; fi
fi
install_cmd=()
if ((${#packages[@]})); then
    mapfile -t packages < <(printf '%s\n' "${packages[@]}" | LC_ALL=C sort -u)
    case "$manager" in
        apt-get) install_cmd=(apt-get install -y --no-install-recommends) ;;
        dnf) install_cmd=(dnf install -y) ;;
        pacman) install_cmd=(pacman -S --needed --noconfirm) ;;
        brew) install_cmd=(brew install) ;;
        manual) printf 'Install with your system package manager: %s\n' "${packages[*]}" ;;
    esac
    if [[ "$manager" != manual ]]; then
        if ((EUID != 0)) && [[ "$manager" != brew ]]; then install_cmd=(sudo "${install_cmd[@]}"); fi
        install_cmd+=("${packages[@]}")
        printf 'Required command: %s\n' "${install_cmd[*]}"
    fi
fi
if has editor && ! editor_ok; then printf 'Install Neovim 0.11.5 for %s %s in ~/.local/opt.\n' "$os" "$(uname -m)"; fi
if needs_node && ! node_ok; then
    printf 'Install Node.js 24.22.1 for %s %s in ~/.local/opt.\n' "$os" "$(uname -m)"
fi
if ((clt_missing)); then echo 'Install the Apple command line tools: xcode-select --install'; fi
if ((DRY)); then exit 0; fi
if ((clt_missing)); then
    [[ -t 0 ]] || { echo 'Complete xcode-select --install on the Mac before unattended setup.' >&2; exit 1; }
    if [[ "${NVIM_SETUP_YES:-0}" != 1 ]]; then
        read -r -p 'Open the Apple Command Line Tools installer? [y/N] ' answer && [[ "$answer" == [Yy]* ]] || exit 1
    fi
    xcode-select --install
    if ! xcode-select -p >/dev/null 2>&1; then
        read -r -p 'Finish the Apple installation, then press Enter to continue. ' answer || exit 1
        xcode-select -p >/dev/null || { echo 'Apple Command Line Tools are still missing.' >&2; exit 1; }
    fi
fi
if [[ "${NVIM_PROFILE_OFFLINE:-0}" == 1 ]] && ! editor_ok; then
    printf 'Offline installation requires a compatible Neovim.\n' >&2
    exit 1
fi
work=$(mktemp -d)
stamp=$(date +%Y%m%d-%H%M%S).$$
config_backup=$TARGET.backup.$stamp
if [[ "$keep_config_backup" == 0 ]]; then config_backup=$TARGET.rollback.$stamp; fi
config_saved=0
activated=0
lazy_moved=0
cleanup_setup() {
    local code=$?
    if ((code != 0)) && { ((!activated)) || [[ -f "$ROOT/profile.lock" ]]; }; then
        if ((activated)); then mv -- "$TARGET" "$TARGET.failed.$stamp"; fi
        if ((config_saved)); then mv -- "$config_backup" "$TARGET"; fi
        if ((lazy_moved)); then
            if [[ -e "$DATA/lazy" ]]; then mv -- "$DATA/lazy" "$DATA/lazy.failed.$stamp"; fi
            mv -- "$DATA/lazy.backup.$stamp" "$DATA/lazy"
        fi
    elif ((code == 0 && config_saved)) && [[ "$keep_config_backup" == 0 ]]; then
        rm -rf -- "$config_backup"
    fi
    rm -rf -- "$work"
}
trap cleanup_setup EXIT
if ((${#packages[@]})); then
    [[ "$manager" != manual ]] || exit 1
    if [[ "${NVIM_SETUP_YES:-0}" != 1 ]]; then
        [[ -t 0 ]] && read -r -p 'Install these system dependencies? [y/N] ' answer && [[ "$answer" == [Yy]* ]] || {
            echo 'Rerun with --yes to approve system packages in unattended setup.' >&2; exit 1;
        }
    fi
    if [[ "$manager" == apt-get ]]; then
        if ((EUID == 0)); then apt-get update; else sudo apt-get update; fi
    fi
    "${install_cmd[@]}"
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
if [[ "$os" == Darwin ]] && has cpp; then
    llvm_bin="$(brew --prefix)/opt/llvm/bin"
    for tool in clangd clang-format; do
        if ! found "$tool"; then
            [[ -x "$llvm_bin/$tool" ]] || { printf 'Missing LLVM tool: %s\n' "$tool" >&2; exit 1; }
            link_user "$llvm_bin/$tool" "$tool"
        fi
    done
fi
if has editor && ! editor_ok; then
    case "$os:$(uname -m)" in
        Darwin:x86_64) platform=macos-x86_64; digest=6612760a7037ca2518e456908baf5e43101fa79819d18979fc4d4e8441d9dfa5 ;;
        Darwin:arm64) platform=macos-arm64; digest=79143d3b408f7034f90b7cf59af2276de09ef8a4c2f1a28e4c99581b249d3107 ;;
        Linux:x86_64) platform=linux-x86_64; digest=b2f91117be5b5ea39edd7297156dc2a4a8df4add6c95a90809a8df19e7ab6f52 ;;
        Linux:aarch64|Linux:arm64) platform=linux-arm64; digest=ea4f9a31b11cc1477ff014aebb7b207684e7280f94ffa97abdab6cacd9b98519 ;;
        *) printf 'Upstream Neovim binary installation supports x86_64 and ARM64 on Linux and macOS.\n' >&2; exit 1 ;;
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
if needs_node; then
    if ! node_ok; then
        extension=tar.xz
        case "$os:$(uname -m)" in
            Darwin:x86_64) platform=darwin-x64; extension=tar.gz; digest=d132557e7ee2b85af08b0c8c34338e65c6430f2238d01f727728ef42dc83b035 ;;
            Darwin:arm64) platform=darwin-arm64; extension=tar.gz; digest=89c682593d76cd44233fa53b1563264e7de9cbb189cad169135c5b4fadfbc0a7 ;;
            Linux:x86_64) platform=linux-x64; digest=6c172a9ab6718f7b801fb5a7bd486af2ee5e32758086a04b84fcce2aa77095e6 ;;
            Linux:aarch64|Linux:arm64) platform=linux-arm64; digest=dbabf7a1cbf947e6059ffad2c27b80041db97dea1e553b62afdee7f13fca336e ;;
            *) printf 'Install Node.js 22+ for this architecture first.\n' >&2; exit 1 ;;
        esac
        prefix=$HOME/.local/opt/node-v24.22.1
        if ! node_ok "$prefix/bin/node"; then
            fetch "https://nodejs.org/dist/v24.22.1/node-v24.22.1-$platform.$extension" "$work/node.$extension" "$digest"
            tar -xf "$work/node.$extension" -C "$work"
            node_dir=$work/node-v24.22.1-$platform
            if ! node_ok "$node_dir/bin/node"; then
                printf 'The downloaded Node.js could not start on %s %s.\n' "$os" "$(uname -m)" >&2
                exit 1
            fi
            mkdir -p "$HOME/.local/opt"
            backup "$prefix"
            mv -- "$node_dir" "$prefix"
        fi
        for executable in node npm npx; do link_user "$prefix/bin/$executable" "$executable"; done
    fi
fi
if has editor || needs_node; then
    login_file=$HOME/.profile
    path_line='export PATH="$HOME/.local/bin:$PATH"'
    case "${SHELL:-}" in
        */zsh) login_file=${ZDOTDIR:-$HOME}/.zprofile ;;
        */fish)
            login_file=${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/nvim-ide-path.fish
            path_line='contains -- "$HOME/.local/bin" $PATH; or set -gx PATH "$HOME/.local/bin" $PATH' ;;
        */bash)
            for file in "$HOME/.bash_profile" "$HOME/.bash_login"; do
                if [[ -f "$file" ]]; then login_file=$file; break; fi
            done ;;
    esac
    if [[ ! -f "$login_file" ]] || ! grep -Fq '.local/bin' "$login_file"; then
        mkdir -p -- "$(dirname "$login_file")"
        [[ ! -f "$login_file" ]] || cp -p "$login_file" "$login_file.backup.$stamp"
        printf '\n%s\n' "$path_line" >> "$login_file"
    fi
fi
if has font && ! font_ok; then
    fetch 'https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/UbuntuMono.zip' "$work/font.zip" \
        5d040e67a5649e6c189cf62b3f1ab9c50adbfecbd341288d3a0558979319209e
    font_dir=${XDG_DATA_HOME:-$HOME/.local/share}/fonts/UbuntuMonoNerdFont
    if [[ "$os" == Darwin ]]; then font_dir="$HOME/Library/Fonts/UbuntuMonoNerdFont"; fi
    mkdir -p "$font_dir"; unzip -jnq "$work/font.zip" '*.ttf' -d "$font_dir"; fc-cache -f "$font_dir"
    font_ok || { printf 'Fontconfig could not resolve %s after installation in %s\n' "$FONT" "$font_dir" >&2; exit 1; }
fi
if has config && ! config_ok; then
    if [[ "$ROOT" != "$(cd "$TARGET" 2>/dev/null && pwd -P || true)" ]]; then
        staging=$TARGET.install.$stamp
        mkdir -p "$staging"
        tar -C "$ROOT" --exclude=.git -cf - . | tar -C "$staging" -xf -
        if [[ -f "$ROOT/profile.lock" && -f "$TARGET/local.lua" ]]; then cp -p -- "$TARGET/local.lua" "$staging/"; fi
        # Plugins of another configuration can sit on incompatible branches and break startup.
        if [[ "$PROFILE" == ide && -f "$TARGET/init.lua" && ! -f "$TARGET/lua/plugins/dashboard.lua" && -e "$DATA/lazy" ]]; then
            backup "$DATA/lazy"
            lazy_moved=1
        fi
        if [[ -e "$TARGET" || -L "$TARGET" ]]; then
            if [[ -e "$config_backup" || -L "$config_backup" ]]; then
                printf 'Cannot save the previous configuration: %s already exists.\n' "$config_backup" >&2
                exit 1
            fi
            mv -- "$TARGET" "$config_backup"
            config_saved=1
            if [[ "$keep_config_backup" != 0 ]]; then
                printf 'Previous configuration: %s\n' "$config_backup"
            fi
        fi
        mv -- "$staging" "$TARGET"
        activated=1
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

run_nvim() { NVIM_PROFILE_INSTALL=1 NVIM_APPNAME="$APP" nvim --headless -i NONE -n "$@"; }
plugins_at_lock() {
    local name revision count=0
    while read -r name revision; do
        plugin_required "$name" || continue
        [[ "$(git -C "$DATA/lazy/$name" rev-parse HEAD 2>/dev/null)" == "$revision" ]] || return 1
        count=$((count + 1))
    done < <(sed -nE 's/^  "([^"]+)".*"commit": "([[:xdigit:]]+)".*/\1 \2/p' "$ROOT/lazy-lock.json")
    ((count > 0))
}
if [[ "$PROFILE" == ide ]] && has plugins && { [[ ! -f "$ROOT/profile.lock" ]] || ! plugins_at_lock; }; then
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
    cat > "$work/parsers.lua" <<'LUA'
local ok, err = xpcall(function()
    require("lazy").load({ plugins = { "nvim-treesitter" } })
    local languages = vim.split(vim.env.NVIM_SETUP_PARSERS, " ")
    require("nvim-treesitter.install").ensure_installed_sync(languages)
    for _, lang in ipairs(languages) do
        assert(vim.treesitter.language.add(lang), "Cannot load installed parser: " .. lang)
    end
end, debug.traceback)
if not ok then vim.api.nvim_err_writeln(err); vim.cmd("cquit 1") else vim.cmd("qa!") end
LUA
    NVIM_SETUP_PARSERS="${PARSERS[*]}" NVIM_SETUP_SCRIPT="$work/parsers.lua" \
        run_nvim '+lua dofile(vim.env.NVIM_SETUP_SCRIPT)'
fi
if [[ "$PROFILE" == ide ]]; then
    # Mason installs gopls with `go install`. A Go cache left by `sudo go ...`
    # belongs to root and stops it, so use caches owned by this user instead.
    go_cache_ok() {
        local dir=$1 uid
        uid=$(id -u)
        if [[ -e "$dir" ]]; then
            [[ -w "$dir" ]] && [[ -z "$(find "$dir" -maxdepth 3 -type d ! -user "$uid" -print -quit 2>/dev/null)" ]]
        else
            mkdir -p -- "$dir" 2>/dev/null
        fi
    }
    go_caches() {
        local name dir fallback
        for name in GOMODCACHE GOCACHE; do
            dir=$(go env "$name" 2>/dev/null) || continue
            [[ -n "$dir" ]] && ! go_cache_ok "$dir" || continue
            fallback=${XDG_CACHE_HOME:-$HOME/.cache}/$APP/go/$name
            mkdir -p -- "$fallback"
            go_env+=("$name=$fallback")
            printf 'The Go cache %s is not writable by %s; gopls uses %s instead.\n' "$dir" "$(id -un)" "$fallback"
            printf 'To repair it: sudo chown -R %s %q\n' "$(id -un)" "$dir"
        done
    }
    mason=()
    add_mason() { found "$2" || mason+=("$1"); }
    if has python; then
        add_mason pyright pyright-langserver
        add_mason ruff ruff
        add_mason black black
        add_mason isort isort
    fi
    if has web; then
        add_mason typescript-language-server typescript-language-server
        add_mason html-lsp vscode-html-language-server
        add_mason css-lsp vscode-css-language-server
        add_mason json-lsp vscode-json-language-server
        add_mason yaml-language-server yaml-language-server
        add_mason vue-language-server vue-language-server
        add_mason emmet-ls emmet-ls
        add_mason dockerfile-language-server docker-langserver
        add_mason marksman marksman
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
        go_env=()
        if [[ " ${mason[*]} " == *" gopls "* ]]; then go_caches; fi
        (
            for setting in ${go_env[@]+"${go_env[@]}"}; do export "$setting"; done
            NVIM_SETUP_MASON="${mason[*]}" NVIM_SETUP_SCRIPT="$work/mason.lua" \
                run_nvim '+lua dofile(vim.env.NVIM_SETUP_SCRIPT)'
        )
    fi
fi
if [[ -f "$ROOT/profile.lock" ]]; then
    NVIM_APPNAME="$APP" nvim --headless -i NONE -n \
        '+lua if vim.v.errmsg ~= "" or not (package.loaded.nvim_profile and vim.fn.exists(":KeymapHelp") == 2 and vim.g.colors_name) then vim.cmd("cquit") end' +qa
fi
launcher_header() {
    local var
    printf '#!/bin/bash\nexport PATH="$HOME/.local/bin":%q:/usr/bin:/bin:"$PATH"\n' "$(dirname "$1")"
    printf 'export NVIM_APPNAME=%q\n' "$APP"
    for var in XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME; do
        if [[ -n "${!var:-}" ]]; then printf 'export %s=%q\n' "$var" "${!var}"; fi
    done
}
install_console_command() {
    local nvim command_path alias_path=$HOME/.local/bin/vimwok
    nvim=$(command -v nvim)
    case "$APP" in
        nvim-ide-server) start=nvim-ide-server; [[ "$PROFILE" != ide ]] || start=$APP-cli ;;
        nvim-ide|nvim-ide-custom) start=$APP-cli ;;
        *) start=nvim-ide-profile-$APP-cli ;;
    esac
    command_path=$HOME/.local/bin/$start
    mkdir -p -- "$HOME/.local/bin"
    {
        launcher_header "$nvim"
        printf 'exec %q "$@"\n' "$nvim"
    } > "$work/console"
    if ! cmp -s "$work/console" "$command_path" || [[ ! -x "$command_path" ]]; then
        backup "$command_path"
        install -m 755 "$work/console" "$command_path"
    fi
    if [[ "$APP" == nvim-ide && "$PROFILE" == ide ]]; then
        if [[ ! -e "$alias_path" && ! -L "$alias_path" ]]; then
            ln -s -- "$start" "$alias_path"
        fi
        if [[ -L "$alias_path" && "$alias_path" -ef "$command_path" ]]; then
            start=vimwok
            command_path=$alias_path
        fi
    fi
    if [[ "$(PATH=$CALLER_PATH; command -v "$start" || true)" != "$command_path" ]]; then
        start=$(printf %q "$command_path")
    fi
}
install_launcher() {
    local id=$launcher_id title=$launcher_title
    local terminal_dir=${XDG_CONFIG_HOME:-$HOME/.config}/alacritty
    local terminal_config=$terminal_dir/$id.toml
    local launcher=$HOME/.local/bin/$id
    local data_home=${XDG_DATA_HOME:-$HOME/.local/share}
    local nvim alacritty
    local -a window_args=()
    nvim=$(command -v nvim)
    if [[ "$os" == Darwin ]]; then
        alacritty=$(command -v alacritty || true)
    else
        alacritty=$(command -v alacritty)
        window_args=(--class "$id")
    fi
    mkdir -p -- "$HOME/.local/bin"
    if [[ -n "$alacritty" ]]; then
        mkdir -p -- "$terminal_dir"
        cat > "$work/alacritty.toml" <<EOF
[font]
size = 14.0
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
    fi
    {
        launcher_header "$nvim"
        printf 'if [[ ${1:-} == --terminal ]]; then shift; exec %q "$@"; fi\n' "$nvim"
        if [[ -n "$alacritty" ]]; then
            printf 'exec %q --config-file %q' "$alacritty" "$terminal_config"
            if (("${#window_args[@]}")); then printf ' %q' "${window_args[@]}"; fi
            printf ' -o %q -e %q "$@"\n' 'window.startup_mode="Maximized"' "$nvim"
        else
            printf 'launcher=%q\n' "$launcher"
            # A command file lets Terminal launch the editor with a TTY.
            cat <<'BASH'
set -e
launch_dir=$(mktemp -d "${TMPDIR:-/tmp}/vimwok.XXXXXXXX")
command_file=$launch_dir/VimWok-IDE.command
trap 'rm -f "$command_file"; rmdir "$launch_dir"' EXIT
{
    printf '#!/bin/bash\n'
    printf 'rm -f %q\nrmdir %q\n' "$command_file" "$launch_dir"
    printf 'cd -- %q || exit\n' "$PWD"
    printf 'exec %q --terminal' "$launcher"
    if (($#)); then printf ' %q' "$@"; fi
    printf '\n'
} > "$command_file"
chmod 700 "$command_file"
open -b com.apple.Terminal "$command_file"
trap - EXIT
BASH
        fi
    } > "$work/launcher"
    if [[ "$os" == Darwin ]]; then
        local app_dir=$launcher_app bundle="$work/$title.app"
        mkdir -p -- "$HOME/Applications" "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
        cat > "$bundle/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>io.orbisgloria.nvim-ide.$id</string>
<key>CFBundleName</key><string>$title</string>
<key>CFBundleDisplayName</key><string>$title</string>
<key>CFBundleExecutable</key><string>nvim-ide</string>
<key>CFBundleIconFile</key><string>nvim-ide.icns</string>
</dict></plist>
EOF
        install -m 755 "$work/launcher" "$bundle/Contents/MacOS/nvim-ide"
        cp -- "$ROOT/extras/nvim-ide.icns" "$bundle/Contents/Resources/"
        if [[ ! -d "$app_dir" ]] || ! diff -qr -- "$bundle" "$app_dir" >/dev/null; then
            backup "$app_dir"
            mv -- "$bundle" "$app_dir"
        fi
        printf 'Application shortcut: %s\n' "$app_dir"
    else
        local desktop="$data_home/applications/$id.desktop"
        local exec_path
        # Exec values have separate escaping rules for the desktop file and its argument parser.
        exec_path=$(printf '%s' "$launcher" | sed 's/\\/\\\\\\\\/g; s/["`$]/\\\\&/g; s/%/%%/g')
        sed -e "s/^Name=.*/Name=$title/" -e "s/^StartupWMClass=.*/StartupWMClass=$id/" \
            -e '/^Exec=/d' -e '/^TryExec=/d' -e '/^Icon=/d' \
            "$ROOT/extras/nvim-ide.desktop" > "$work/launcher.desktop"
        printf 'Exec="%s" %%F\nIcon=%s\n' "$exec_path" "${launcher_icon//\\/\\\\}" >> "$work/launcher.desktop"
        desktop-file-validate "$work/launcher.desktop"
        mkdir -p -- "$(dirname "$desktop")" "$(dirname "$launcher_icon")"
        if ! cmp -s "$ROOT/extras/vimwok-ide.png" "$launcher_icon"; then
            backup "$launcher_icon"
            install -m 644 "$ROOT/extras/vimwok-ide.png" "$launcher_icon"
        fi
        if ! cmp -s "$work/launcher.desktop" "$desktop"; then
            backup "$desktop"
            install -m 644 "$work/launcher.desktop" "$desktop"
        fi
        printf 'Application shortcut: %s\n' "$desktop"
    fi
    if [[ -n "$alacritty" ]] && ! cmp -s "$work/alacritty.toml" "$terminal_config"; then
        backup "$terminal_config"
        install -m 644 "$work/alacritty.toml" "$terminal_config"
    fi
    if ! cmp -s "$work/launcher" "$launcher" || [[ ! -x "$launcher" ]]; then
        backup "$launcher"
        install -m 755 "$work/launcher" "$launcher"
    fi
}
start=nvim
if [[ -f "$ROOT/profile.lock" ]] && has config; then
    install_console_command
else
    [[ "$APP" == nvim ]] || start="NVIM_APPNAME=$(printf %q "$APP") nvim"
    if [[ "$(PATH=$CALLER_PATH; command -v nvim || true)" != "$(command -v nvim)" ]]; then
        start="export PATH=\"\$HOME/.local/bin:\$PATH\"; $start"
    fi
fi
if [[ "$PROFILE" == ide ]] && has terminal; then install_launcher; fi
printf '\nReady. Start with: %s\n' "$start"
if has font && { ! has terminal || ! available alacritty; }; then
    printf 'Select "%s", size 14, in your terminal profile.\n' "$FONT"
fi
