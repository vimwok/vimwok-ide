#!/usr/bin/env bash
# Run under Bash even when started as `sh setup.sh` or `zsh setup.sh`.
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail
# Keep native character handling for paths, with English messages.
export LC_CTYPE="${LC_ALL:-${LC_CTYPE:-${LANG:-C}}}"
unset LC_ALL
export LC_MESSAGES=C LANGUAGE=C
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
bundle=
profile=
base=
app=
add=
remove=
theme=
dry=0
check=0
sync=0
assume_yes=0
keep_config_backup=1
offline=0
github_ssh=0
interactive=0
(($#)) || interactive=1

usage() {
    cat <<'EOF'
Usage: setup.sh [--profile server|developer|custom]
                [--add COMPONENTS] [--remove COMPONENTS] [--appname NAME]
                [--theme SCHEME] [--dry-run | --check] [--sync]
                [--offline | --bundle DIRECTORY | --github-ssh]
Server installs the native console configuration. Dev and Custom use the desktop configuration.
Copilot and AI Mentor can be selected in Custom.
Components can be supplied as a comma-separated list.
--yes approves the displayed system package installation for unattended use.
--sync reads the selection from this app's profile.conf.
Online setup fetches public VimWok modules from GitHub.
--github-ssh fetches all selected modules through GitHub SSH, including private ones.
--offline uses the bundled modules. --bundle uses local package checkouts for development.
EOF
}

legacy_components=
parse_options() {
    while (($#)); do
        case "$1" in
            --profile|--base|--appname|--add|--remove|--bundle|--theme|--install)
                (($# >= 2)) && [[ -n "$2" ]] || { usage >&2; exit 2; }
                case "$1" in
                    --install) legacy_components=$2 ;;
                    --profile) profile=$2 ;;
                    --base) base=$2 ;;
                    --appname) app=$2 ;;
                    --add) add=$2 ;;
                    --remove) remove=$2 ;;
                    --bundle) bundle=$2 ;;
                    --theme) theme=$2 ;;
                esac
                shift 2 ;;
            --dry-run) dry=1; shift ;;
            --check) check=1; shift ;;
            --sync) sync=1; shift ;;
            --yes) assume_yes=1; shift ;;
            --offline) offline=1; shift ;;
            --github-ssh) github_ssh=1; shift ;;
            -h|--help) usage; exit 0 ;;
            *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
        esac
    done
}
parse_options "$@"

# Going back in the menu restarts setup with the answers given so far.
# Steps before the resumed one reuse their answers; the resumed step shows
# them preselected.
resume_step=-1
resume_profile=${NVIM_SETUP_RESUME_PROFILE:-}
resume_modules=${NVIM_SETUP_RESUME_MODULES-}
resume_tools=${NVIM_SETUP_RESUME_TOOLS-}
resume_backup=${NVIM_SETUP_RESUME_BACKUP:-1}
case "${NVIM_SETUP_RESUME_STEP:-}" in
    profile) resume_step=0 ;;
    modules) resume_step=1 ;;
    dependencies) resume_step=2 ;;
    backup) resume_step=3 ;;
esac
have_resume_modules=${NVIM_SETUP_RESUME_MODULES+1}
have_resume_tools=${NVIM_SETUP_RESUME_TOOLS+1}
unset NVIM_SETUP_RESUME_STEP NVIM_SETUP_RESUME_PROFILE NVIM_SETUP_RESUME_MODULES NVIM_SETUP_RESUME_TOOLS NVIM_SETUP_RESUME_BACKUP
if ((interactive)); then
    [[ -t 0 ]] || { usage >&2; exit 2; }
    source "$root/bin/setup-menu.bash"
    case "$resume_profile" in developer|server|custom) ;; *) resume_profile= ;; esac
    if [[ -n "$resume_profile" ]] && ((resume_step != 0)); then
        # Also reuses the first selection when macOS restarts setup under Homebrew Bash.
        profile=$resume_profile
    else
        case "$resume_profile" in server) answer=Server ;; custom) answer=Custom ;; *) answer=Dev ;; esac
        answer=$(choose_profile "$answer") || exit 0
        case "$answer" in
            Dev) profile=developer ;;
            Server) profile=server ;;
            Custom) profile=custom ;;
            *) exit 2 ;;
        esac
    fi
    if [[ "$profile" == custom ]]; then MENU_STEPS=(Profile Modules Dependencies Backup Review Install); fi
fi

# Apple ships Bash 3.2. Use the Homebrew tools for the same array, digest
# and sorting semantics as Linux (including filenames with newlines).
if [[ "$(uname -s)" == Darwin ]]; then
    find_brew() {
        local prefix
        for prefix in /opt/homebrew /usr/local; do
            if [[ -x "$prefix/bin/brew" ]]; then export PATH="$prefix/bin:$PATH"; return 0; fi
        done
        command -v brew >/dev/null
    }
    install_homebrew() (
        local dir revision digest
        dir=$(mktemp -d)
        trap 'rm -rf -- "$dir"' EXIT
        revision=1ab2a262b99a9ad41ad610719358647902ede66a
        digest=1a3e980f037257256f665a6dd3a67091d6f760e62459ea73c1bbd2e454c6530b
        curl -fL --retry 3 "https://raw.githubusercontent.com/Homebrew/install/$revision/install.sh" -o "$dir/install.sh"
        (cd "$dir" && printf '%s  install.sh\n' "$digest" | shasum -a 256 -c -)
        if [[ ! -t 0 ]]; then export NONINTERACTIVE=1; fi
        /bin/bash "$dir/install.sh"
    )
    if ! find_brew; then
        printf 'macOS %s: setup requires Homebrew (https://brew.sh).\n' "$(sw_vers -productVersion)" >&2
        if ((dry || check || offline)); then exit 2; fi
        if ((!assume_yes)); then
            [[ -t 0 ]] && read -r -p 'Install Homebrew using its official installer? [y/N] ' answer && [[ "$answer" == [Yy]* ]] || exit 2
        fi
        install_homebrew
        find_brew || { echo 'Homebrew was not found after installation.' >&2; exit 2; }
    fi
    prefix=$(brew --prefix)
    missing=()
    [[ -x "$prefix/bin/bash" ]] || missing+=(bash)
    [[ -x "$prefix/opt/coreutils/libexec/gnubin/sha256sum" ]] || missing+=(coreutils)
    if ((${#missing[@]})); then
        printf 'Required command: brew install %s\n' "${missing[*]}" >&2
        if ((dry || check || offline)); then exit 2; fi
        if ((!assume_yes)); then
            [[ -t 0 ]] && read -r -p 'Run this command? [y/N] ' answer && [[ "$answer" == [Yy]* ]] || exit 2
        fi
        brew install "${missing[@]}"
    fi
    export PATH="$prefix/opt/coreutils/libexec/gnubin:$prefix/bin:$PATH"
    if ((BASH_VERSINFO[0] < 5)); then NVIM_SETUP_RESUME_PROFILE=$profile exec "$prefix/bin/bash" "$0" "$@"; fi
fi

fail() { printf '%s\n' "$*" >&2; exit 2; }
if [[ -n "$legacy_components" ]]; then
    [[ -z "$profile$base$bundle$add$remove$theme" ]] && ((!sync && !offline && !github_ssh)) || fail '--install accepts component options only.'
    NVIM_SETUP_SOURCE=$root NVIM_SETUP_YES=$assume_yes exec "$BASH" "$root/setup.bash" "$@"
fi
config_home=${XDG_CONFIG_HOME:-$HOME/.config}

valid_app() { [[ "$1" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]]; }
work=
lock=
cleanup() {
    if [[ -n "$work" ]]; then rm -rf -- "$work"; fi
    if [[ -n "$lock" ]]; then rmdir -- "$lock"; fi
}
trap cleanup EXIT
# Leave the menu: quit, or restart setup at an earlier step.
menu_leave() {
    local code=$1 step=$2
    if ((code != MENU_BACK)); then exit 0; fi
    cleanup
    trap - EXIT
    NVIM_SETUP_RESUME_STEP=$step NVIM_SETUP_RESUME_PROFILE=$profile \
        NVIM_SETUP_RESUME_MODULES=$resume_modules NVIM_SETUP_RESUME_TOOLS=$resume_tools \
        NVIM_SETUP_RESUME_BACKUP=$keep_config_backup exec "$BASH" "$root/setup.sh"
}
lock_install() {
    if ((dry || check)); then return; fi
    mkdir -p -- "$config_home"
    mkdir -- "$1.setup.lock" 2>/dev/null || fail "Cannot acquire install lock: $1.setup.lock"
    lock=$1.setup.lock
}
settings="$config_home/${app:-nvim-ide}/profile.conf"
saved_packages=
saved_tools=
saved_theme=
saved_schema=
if ((sync)); then
    app=${app:-nvim-ide}
    valid_app "$app" || fail 'Invalid app name.'
    [[ -z "$profile" && -z "$base" ]] || fail '--sync reads the profile and base from profile.conf.'
    [[ -f "$settings" ]] || fail "Missing $settings"
    lock_install "${settings%/profile.conf}"
    while IFS='=' read -r key value; do
        case "$key" in
            profile) profile=$value ;;
            base) base=$value ;;
            packages) saved_packages=$value ;;
            tools) saved_tools=$value ;;
            theme) saved_theme=$value ;;
            schema) saved_schema=$value ;;
        esac
    done < "$settings"
fi
if ((!sync)); then profile=${profile:-developer}; fi
if ((interactive)) && [[ "$profile" == custom ]]; then
    options=()
    offered=()
    core_count=0
    while read -r id scope preset introduced needs providers recommends description; do
        [[ -n "$id" && "$id" != \#* && "$scope" != server ]] || continue
        if [[ "$preset" == required ]]; then
            core_count=$((core_count + 1))
            continue
        fi
        flag=OFF
        if [[ -n "$have_resume_modules" && ",$resume_modules," == *",$id,"* ]]; then flag=ON; fi
        options+=("$id" "$description" "$flag")
        offered+=("$id")
    done < "$root/packages/catalog"
    if ((resume_step > 1)) && [[ -n "$have_resume_modules" ]]; then
        picked=
        for id in "${offered[@]}"; do
            if [[ ",$resume_modules," == *",$id,"* ]]; then picked+=" $id"; fi
        done
    else
        MENU_STEP=Modules
        picked=$(checklist 'MODULES' "$core_count core modules are always included. Select the optional modules to add." \
            "${options[@]}") || menu_leave $? profile
    fi
    resume_modules=
    for id in $picked; do
        add=${add:+$add,}$id
        resume_modules=${resume_modules:+$resume_modules,}$id
    done
fi
preset_profile=$profile
if ((sync)) && [[ "$profile" == custom && "$base" == server ]]; then
    # Keep the old app and its explicit module list on the native server runtime.
    profile=server
fi
case "$profile" in
    server|developer)
        [[ -z "$base" || "$base" == "$profile" ]] || fail 'The base must match the selected profile.'
        base=$profile ;;
    custom)
        [[ -z "$base" || "$base" == developer ]] || fail 'Custom uses the desktop configuration. Use --profile server for the console configuration.'
        base=developer ;;
    *) fail 'Select a profile with --profile or use --sync.' ;;
esac
case "$base" in
    server) default_app=nvim-ide-server; tools=(rg ruff font tmux) ;;
    developer) default_app=nvim-ide; tools=(plugins parsers python web lua shell go rust cpp node rg ruff font tmux terminal clipboard) ;;
    *) fail 'Base must be server or developer.' ;;
esac
if [[ "$profile" == custom ]]; then default_app=nvim-ide-custom; fi
app=${app:-$default_app}
valid_app "$app" || fail 'Invalid app name.'
target=$config_home/$app
schema=5
saved_schema=${saved_schema:-1}
[[ "$saved_schema" =~ ^[1-5]$ ]] || fail "Unsupported profile schema: $saved_schema"
required=()
packages=()
declare -A selected=([editor]=1 [config]=1) removed=() recommended_tools=() dependencies=() upstream=() custom_only=()
while read -r id availability default introduced needs providers recommends description; do
    [[ -n "$id" && "$id" != \#* ]] || continue
    # Record providers even when excluded so the plugin restore can skip them.
    if [[ "$providers" != - ]]; then upstream[$id]=$providers; fi
    if [[ "$availability" == custom ]]; then custom_only[$id]=1; fi
    [[ "$availability" == all || "$availability" == "$base" || "$availability" == "$profile" ]] || continue
    recommended_tools[$id]=$recommends
    packages+=("$id")
    if [[ "$needs" != - ]]; then dependencies[$id]=$needs; fi
    if [[ "$default" == required ]]; then
        required+=("$id")
        selected[$id]=1
    else
        if [[ "$preset_profile" != custom && ( "$default" == all || "$default" == "$base" ) ]] \
            && (( !sync || introduced > saved_schema )); then
            selected[$id]=1
        fi
    fi
done < "$root/packages/catalog"
if [[ "$base" == developer ]]; then selected[plugins]=1; fi
if ((!sync)) && [[ "$base" == developer ]] &&
    { [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]] || [[ "$(uname -s)" == Darwin && -z "${SSH_CONNECTION:-}" ]]; }; then
    selected[terminal]=1
    selected[clipboard]=1
fi
change_selection() {
    local values=$1 operation=$2 id
    local -a list
    [[ -z "$values" || "$values" =~ ^[a-z][a-z0-9-]*(,[a-z][a-z0-9-]*)*$ ]] || fail "Invalid component list: $values"
    IFS=, read -ra list <<< "$values"
    for id in "${list[@]}"; do
        if [[ "$profile" != custom && -n "${custom_only[$id]:-}" ]]; then
            case "$operation" in
                restore|remove) continue ;;
                *) fail "$id is only available with --profile custom." ;;
            esac
        fi
        [[ " ${packages[*]} ${tools[*]} " == *" $id "* ]] || fail "Unknown component for $base: $id"
        if [[ "$operation" == remove ]]; then
            if [[ " ${required[*]} " == *" $id "* || "$id" == plugins ]]; then fail "$id is required by the profile."; fi
            unset 'selected[$id]'
            removed[$id]=1
        else
            selected[$id]=1
            unset 'removed[$id]'
        fi
    done
}
if ((sync)); then
    change_selection "$saved_packages" restore
    change_selection "$saved_tools" add
fi
if [[ "$profile" == developer ]] && ((!sync)); then
    for id in parsers python web lua shell go rust cpp; do selected[$id]=1; done
fi
if [[ -n "$theme" ]]; then selected[skin-pack]=1; fi
change_selection "$add" add
change_selection "$remove" remove
explicit_language=0
if [[ "$base" == developer ]]; then
    dependencies[terminal]=font
    dependencies[parsers]=syntax
    # Explicit CLI language group additions also enable their editor integrations.
    for tool in python web lua shell go cpp rust; do
        if [[ ",$add," == *",$tool,"* ]]; then explicit_language=1; fi
        if [[ ",$add," == *",$tool,"* || ( "$profile" == developer && "$sync" == 0 ) ]]; then
            if [[ "$tool" == rust ]]; then dependencies[$tool]=formatters; else dependencies[$tool]=language-tools,formatters; fi
        fi
    done
fi
changed=1
while ((changed)); do
    changed=0
    for id in "${packages[@]}" "${tools[@]}"; do
        [[ -n "${selected[$id]:-}" ]] || continue
        needs=${dependencies[$id]:-}
        for dependency in ${needs//,/ }; do
            [[ -z "${removed[$dependency]:-}" ]] || fail "$id requires $dependency."
            if [[ -z "${selected[$dependency]:-}" ]]; then
                selected[$dependency]=1
                changed=1
            fi
        done
        # Match the menu defaults for new desktop modules. Sync keeps the saved
        # tool choices for modules that were already installed.
        if ((!interactive)) && [[ "$profile" == custom && -n "${recommended_tools[$id]:-}" ]] &&
            { ((!sync)) || [[ ",$saved_packages," != *",$id,"* ]]; }; then
            recommends=${recommended_tools[$id]}
            for tool in ${recommends//,/ }; do
                [[ "$tool" != - && "$tool" != rg && -z "${removed[$tool]:-}${selected[$tool]:-}" ]] || continue
                case "$tool" in python|web|lua|shell|go|rust|cpp|ruff) ((explicit_language == 0)) || continue ;; esac
                if [[ "$tool" == ruff && -n "${selected[python]:-}" ]]; then continue; fi
                selected[$tool]=1
                changed=1
            done
        fi
    done
done
if [[ -n "${selected[skin-pack]:-}" ]]; then
    theme=${theme:-$saved_theme}
    if [[ "$base" == server ]]; then theme=${theme:-smart-server}; fi
    case "$theme" in
        ''|smart-server|smart-mocha|smart-night|smart-gruvbox|smart-kanagawa) ;;
        *) fail "Unknown skin: $theme" ;;
    esac
elif [[ -n "$theme" ]]; then
    fail '--theme requires skin-pack.'
fi
if ((offline)); then
    [[ "$base" == server ]] || fail 'Offline installation currently supports the server base.'
    for id in "${tools[@]}"; do
        [[ -z "${selected[$id]:-}" ]] || fail "Offline server installation requires a bundle without the optional tool: $id"
    done
fi

csv() { local IFS=,; printf '%s' "$*"; }
chosen_packages=()
chosen_tools=()
skipped_plugins=()
declare -A used_plugins=() known_plugins=()
legacy=(editor config)
for id in "${packages[@]}"; do
    if [[ -n "${selected[$id]:-}" ]]; then chosen_packages+=("$id"); fi
done
if [[ "$base" == developer ]]; then
    for id in "${!upstream[@]}"; do
        providers=${upstream[$id]}
        for plugin in ${providers//,/ }; do
            known_plugins[$plugin]=1
            if [[ -n "${selected[$id]:-}" ]]; then used_plugins[$plugin]=1; fi
        done
    done
    while IFS= read -r plugin; do
        if [[ -z "${used_plugins[$plugin]:-}" ]]; then skipped_plugins+=("$plugin"); fi
    done < <(printf '%s\n' "${!known_plugins[@]}" | LC_ALL=C sort)
fi
assets=$root/packages
declare -A package_tags=() package_commits=() package_visibility=() sources=()
if [[ -z "$bundle" ]]; then
    while read -r id tag revision visibility extra; do
        [[ -n "$id" && "$id" != \#* ]] || continue
        [[ "$id" =~ ^[a-z][a-z0-9-]*$ && "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ &&
            "$revision" =~ ^[0-9a-f]{40}$ && ( "$visibility" == public || "$visibility" == private ) && -z "$extra" ]] \
            || fail "Invalid package revision entry: $id"
        [[ -z "${package_tags[$id]:-}" ]] || fail "Duplicate package revision entry: $id"
        package_tags[$id]=$tag
        package_commits[$id]=$revision
        package_visibility[$id]=$visibility
    done < "$assets/revisions"
fi

verify_asset() {
    local name=$1 expected actual
    expected=$(awk -v name="$name.tar.gz" '$2 == name { print $1 }' "$assets/SHA256SUMS")
    [[ "$expected" =~ ^[0-9a-f]{64}$ ]] || fail "No bundled checksum for $name"
    actual=$(sha256sum "$assets/$name.tar.gz")
    [[ "${actual%% *}" == "$expected" ]] || fail "Bundled package failed verification: $name"
}

package_digest() (
    local checksum
    cd -- "$1" || return
    checksum=$(find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum) || return
    printf '%s\n' "${checksum%% *}"
)

for id in "${chosen_packages[@]}"; do
    if [[ -n "$bundle" ]]; then
        source=$bundle/vimwok-$id
        if [[ ! -d "$source" && -d "$bundle/nvim-$id" ]]; then source=$bundle/nvim-$id; fi
        [[ -d "$source/lua" ]] || fail "Missing package vimwok-$id in $bundle"
        sources[$id]=$source
    else
        [[ -n "${package_tags[$id]:-}" ]] || fail "No GitHub revision for vimwok-$id"
        verify_asset "$id"
    fi
done
config_source=$root
if [[ "$base" == server ]]; then config_source=$root/profiles/server; fi
[[ -f "$config_source/init.lua" ]] || fail "Missing configuration: $config_source/init.lua"
if ((offline && !dry && !check)); then
    PATH="$HOME/.local/bin:$PATH" nvim --headless -u NONE -i NONE -n '+if !has("nvim-0.10") | cquit | endif' +qa \
        || fail 'Offline server installation requires Neovim 0.10 or newer in PATH.'
fi

backend="$root/setup.bash"
work=$(mktemp -d)
stage=$work/config
mkdir -p -- "$stage/lua" "$stage/pack/nvim-profile/opt"
for item in init.lua lua ftplugin after extras lazy-lock.json README.md README.UK.md SETUP_DEBIAN.md SETUP_DEBIAN.UK.md; do
    if [[ -e "$config_source/$item" ]]; then cp -R -- "$config_source/$item" "$stage/"; fi
done
if [[ "$base" == developer ]]; then
    mkdir -p -- "$stage/bin" "$stage/packages"
    cp -p -- "$root/bin/nvim-ide" "$stage/bin/"
    cp -- "$assets/README.md" "$assets/catalog" "$assets/revisions" "$stage/packages/"
fi
cp -- "$root/lua/nvim_profile.lua" "$stage/lua/"
if [[ "$base" == server ]]; then cp -R -- "$root/lua/nvim_profile" "$stage/lua/"; fi
{
    printf 'version=1\npackages=%s\n' "$(csv "${chosen_packages[@]}")"
    printf 'theme=%s\n' "$theme"
    release=$(sed -n 's/^local release_version = "\([^"]*\)".*/\1/p' "$root/lua/plugins/dashboard.lua")
    printf 'product=vimwok-ide\nrelease=%s\n' "$release"
    printf 'skip_plugins=%s\n' "$(csv "${skipped_plugins[@]}")"
    for id in "${chosen_packages[@]}"; do
        package=$stage/pack/nvim-profile/opt/nvim-$id
        mkdir -p -- "$package"
        if [[ -n "$bundle" ]]; then
            source=${sources[$id]}
            cp -- "$source/README.md" "$package/"
            for directory in lua colors licenses doc plugin; do
                if [[ -d "$source/$directory" ]]; then cp -R -- "$source/$directory" "$package/"; fi
            done
        else
            tar -xzf "$assets/$id.tar.gz" -C "$package"
        fi
        digest=$(package_digest "$package")
        printf 'package.%s=%s\n' "$id" "$digest"
        if [[ -z "$bundle" ]]; then
            printf 'tag.%s=%s\n' "$id" "${package_tags[$id]}"
            printf 'revision.%s=%s\n' "$id" "${package_commits[$id]}"
        fi
    done
} > "$stage/profile.lock"

fetch_packages() {
    command -v git >/dev/null || fail 'Online module installation requires Git.'
    local cache=$work/github id tag revision url candidate installed expected actual directory
    local -a paths=()
    git init -q "$cache"
    for id in "${chosen_packages[@]}"; do
        tag=${package_tags[$id]}
        if ((!github_ssh)) && [[ "${package_visibility[$id]}" == private ]]; then
            printf 'Using the bundled vimwok-%s %s snapshot.\n' "$id" "$tag"
            continue
        fi
        url="https://github.com/vimwok/vimwok-$id.git"
        if ((github_ssh)); then url="git@github.com:vimwok/vimwok-$id.git"; fi
        printf 'Fetching vimwok-%s %s from GitHub.\n' "$id" "$tag"
        GIT_TERMINAL_PROMPT=0 git -C "$cache" fetch --quiet --depth=1 --no-tags "$url" "refs/tags/$tag" \
            || fail "Could not fetch vimwok-$id $tag from GitHub."
        revision=$(git -C "$cache" rev-parse 'FETCH_HEAD^{commit}')
        [[ "$revision" == "${package_commits[$id]}" ]] || fail "GitHub revision mismatch for vimwok-$id $tag."
        paths=(README.md lua)
        for directory in colors licenses doc plugin; do
            if git -C "$cache" cat-file -e "$revision:$directory" 2>/dev/null; then paths+=("$directory"); fi
        done
        candidate=$work/fetched-$id
        mkdir -- "$candidate"
        git -C "$cache" archive "$revision" -- "${paths[@]}" | tar -xf - -C "$candidate"
        installed=$stage/pack/nvim-profile/opt/nvim-$id
        expected=$(package_digest "$installed")
        actual=$(package_digest "$candidate")
        [[ "$expected" == "$actual" ]] || fail "GitHub and bundled files differ for vimwok-$id $tag."
        mv -- "$installed" "$work/bundled-$id"
        mv -- "$candidate" "$installed"
    done
}
if ((interactive)); then
    declare -A recommended=()
    for id in "${chosen_packages[@]}"; do
        needs=${recommended_tools[$id]}
        if [[ "$needs" != - ]]; then
            for tool in ${needs//,/ }; do recommended[$tool]=1; done
        fi
    done
    probe=(editor)
    for id in "${tools[@]}"; do
        case "$id" in
            parsers|python|web|lua|shell|go|rust|cpp|node)
                [[ -n "${recommended[$id]:-}" ]] || continue ;;
            ruff) [[ "$base" == server || -z "${recommended[python]:-}" ]] || continue ;;
        esac
        probe+=("$id")
    done
    MENU_STEP=Dependencies
    menu_busy DEPENDENCIES 'Checking which tools are already installed...'
    NVIM_SETUP_SOURCE=$stage "$BASH" "$backend" --appname "$app" --dependency-status "$(csv "${probe[@]}")" > "$work/status"
    options=()
    offered=()
    case "$profile" in developer) name=Dev ;; server) name=Server ;; custom) name=Custom ;; esac
    included=
    while IFS=$'\t' read -r id status label; do
        case "$status" in
            OK) status=installed ;;
            old) status=outdated ;;
        esac
        if [[ "$id" == editor || "$id" == plugins || ( "$id" == rg && "$base" == developer ) ]]; then
            case "$id" in editor) label=Neovim ;; plugins) label=plugins ;; rg) label=rg ;; esac
            included+="${included:+, }$label [$status]"
            continue
        fi
        flag=OFF
        if ((resume_step == 2)) && [[ -n "$have_resume_tools" ]]; then
            if [[ ",$resume_tools," == *",$id,"* ]]; then flag=ON; fi
        elif [[ "$base" == developer ]] &&
            [[ -n "${recommended[$id]:-}" || -n "${selected[$id]:-}" ]]; then flag=ON; fi
        options+=("$id" "[$status] $label" "$flag")
        offered+=("$id")
    done < "$work/status"
    prompt="$name always includes $included."
    if [[ "$base" == developer ]]; then
        prompt+=$'\nTools recommended for the selected modules are preselected. Setup installs only what is missing.'
    else
        prompt+=$'\nSelect optional tools. Setup installs only what is missing.'
    fi
    if ((resume_step > 2)) && [[ -n "$have_resume_tools" ]]; then
        picked=
        for id in "${offered[@]}"; do
            if [[ ",$resume_tools," == *",$id,"* ]]; then picked+=" $id"; fi
        done
    else
        back=profile
        if [[ "$profile" == custom ]]; then back=modules; fi
        MENU_STEP=Dependencies
        picked=$(checklist 'DEPENDENCIES' "$prompt" "${options[@]}") || menu_leave $? "$back"
    fi
    resume_tools=
    for id in $picked; do resume_tools=${resume_tools:+$resume_tools,}$id; done
    for id in "${tools[@]}"; do [[ "$id" == plugins ]] || unset 'selected[$id]'; done
    for id in $picked; do selected[$id]=1; done
    if [[ -n "${selected[terminal]:-}" ]]; then selected[font]=1; fi
fi
for id in "${tools[@]}"; do
    if [[ -n "${selected[$id]:-}" ]]; then chosen_tools+=("$id"); legacy+=("$id"); fi
done
printf -v summary 'Profile %s (%s) for %s\nPackages: %s\nTools: %s\n' \
    "$profile" "$base" "$target" "${chosen_packages[*]}" "${chosen_tools[*]:-none}"
if [[ -n "$theme" ]]; then printf -v summary '%sDefault skin: %s\n' "$summary" "$theme"; fi
if ((!interactive)); then printf '%s' "$summary"; fi
{
    printf 'schema=%s\nprofile=%s\nbase=%s\n' "$schema" "$profile" "$base"
    printf 'packages=%s\n' "$(csv "${chosen_packages[@]}")"
    printf 'tools=%s\n' "$(csv "${chosen_tools[@]}")"
    printf 'theme=%s\n' "$theme"
} > "$stage/profile.conf"
args=(--appname "$app" --install "$(csv "${legacy[@]}")")
if ((check)); then args+=(--check); fi
if ((dry)); then args+=(--dry-run); fi
if ((!dry && !check)); then
    if ((interactive)); then
        answer=Keep
        if ((resume_step == 3 && resume_backup == 0)); then answer=Remove; fi
        MENU_STEP=Backup
        picked=$(choose_one 'BACKUP' "Choose what happens to an existing configuration in $target after a successful installation. If the install fails, setup restores it either way." \
            "$answer" \
            Keep 'Keep a timestamped backup copy next to the new configuration' \
            Remove 'Remove the previous configuration once the new one works') || menu_leave $? dependencies
        keep_config_backup=1
        if [[ "$picked" != Keep ]]; then keep_config_backup=0; fi
        {
            printf '%s' "$summary"
            NVIM_SETUP_KEEP_CONFIG_BACKUP=$keep_config_backup NVIM_SETUP_SOURCE=$stage \
                "$BASH" "$backend" "${args[@]}" --dry-run
        } > "$work/install-plan"
        MENU_STEP=Review
        review_install "$work/install-plan" || menu_leave $? backup
        assume_yes=1
        MENU_STEP=Install
        menu_install_start
    fi
    if [[ -z "$lock" ]]; then lock_install "$target"; fi
    if ((!offline)) && [[ -z "$bundle" ]]; then fetch_packages; fi
fi
status=0
NVIM_SETUP_YES=$assume_yes NVIM_SETUP_KEEP_CONFIG_BACKUP=$keep_config_backup \
    NVIM_SETUP_SOURCE=$stage NVIM_PROFILE_OFFLINE=$offline "$BASH" "$backend" "${args[@]}" || status=$?
if ((interactive && !dry && !check)); then menu_install_finish "$status"; fi
exit "$status"
