# Keep prompts on stderr so command substitutions capture selections only.
redraw_menu() {
    if [[ -t 2 && ${TERM:-dumb} != dumb ]] && tput clear >&2 2>/dev/null; then return; fi
    printf '\n' >&2
}

print_heading() {
    printf '%s\n%s\n\n' "$1" "${1//?/=}" >&2
}

choose_profile() {
    local answer
    redraw_menu
    printf '%s\n\n' 'VimWok IDE setup' >&2
    print_heading 'PROFILES'
    printf '%s\n' \
        '  1. Dev     Language tools, Git integration and project navigation' \
        '  2. Server  Lightweight editor for remote shells and local terminals' \
        '  3. Custom  Choose modules, including optional Copilot and AI Mentor' '' >&2
    while read -r -p 'Select a profile [1], or q to exit: ' answer; do
        case "${answer:-1}" in
            1) echo Dev; return ;;
            2) echo Server; return ;;
            3) echo Custom; return ;;
            q|Q) return 1 ;;
            *) printf 'Choose 1, 2, or 3.\n' >&2 ;;
        esac
    done
    return 1
}

# Arguments after the prompt are triples: component ID, description and ON/OFF.
checklist() {
    local title=$1 prompt=$2
    shift 2
    local -a ids=() labels=() flags=()
    local i mark answer count error=
    while (($#)); do ids+=("$1"); labels+=("$2"); flags+=("$3"); shift 3; done
    while true; do
        redraw_menu
        print_heading "$title"
        printf '%s\n\n' "$prompt" >&2
        count=0
        for i in "${!ids[@]}"; do
            mark=' '
            if [[ "${flags[i]}" == ON ]]; then
                mark=x
                count=$((count + 1))
            fi
            printf '%2d [%s] %-18s %s\n' "$((i+1))" "$mark" "${ids[i]}" "${labels[i]}" >&2
        done
        printf '\n%d of %d selected\n' "$count" "${#ids[@]}" >&2
        if [[ -n "$error" ]]; then printf '%s\n' "$error" >&2; fi
        read -r -p 'Type a number to toggle, Enter to continue, or q to exit: ' answer || return 1
        case "$answer" in
            '') break ;;
            q|Q) return 1 ;;
        esac
        if [[ ! "$answer" =~ ^[1-9][0-9]?$ ]] || ((answer > ${#ids[@]})); then
            error='Choose a number from the list.'
            continue
        fi
        error=
        i=$((answer-1))
        if [[ "${flags[i]}" == ON ]]; then flags[i]=OFF; else flags[i]=ON; fi
    done
    for i in "${!ids[@]}"; do
        if [[ "${flags[i]}" == ON ]]; then printf '%s\n' "${ids[i]}"; fi
    done
}

review_install() {
    local plan=$1 answer
    redraw_menu
    print_heading 'INSTALL PLAN'
    cat -- "$plan" >&2 || return
    printf '\n' >&2
    print_heading 'CONFIRM INSTALLATION'
    printf '%s\n\n' 'Starting the install also approves any system packages listed above.' >&2
    while read -r -p 'Press Enter to install, or q to cancel: ' answer; do
        case "$answer" in
            '') return 0 ;;
            q|Q) return 1 ;;
        esac
    done
    return 1
}
