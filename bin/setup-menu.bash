# Interactive controls for the profile installer. The text version also works over SSH.
menu_program=
menu_buttons=()
menu_width=$(tput cols 2>/dev/null || echo 0)
menu_height=$(tput lines 2>/dev/null || echo 0)
if [[ -t 1 && ${TERM:-dumb} != dumb ]] && ((menu_width >= 60 && menu_height >= 16)); then
    for program in whiptail dialog; do
        if command -v "$program" >/dev/null; then menu_program=$program; break; fi
    done
fi

case "$menu_program" in
    whiptail) menu_buttons=(--ok-button Next --cancel-button Exit) ;;
    dialog) menu_buttons=(--ok-label Next --cancel-label Exit) ;;
esac

choose_profile() {
    local answer
    if [[ -n "$menu_program" ]]; then
        local hide_tags=--notags
        [[ "$menu_program" != dialog ]] || hide_tags=--no-tags
        "$menu_program" "${menu_buttons[@]}" "$hide_tags" --title 'Profiles' --menu 'Choose a Neovim profile' 0 0 3 \
            Dev    '  Dev     All development modules  ' \
            Server '  Server  Lightweight terminal editor  ' \
            Custom '  Custom  Select desktop modules  ' 3>&1 1>&2 2>&3
    else
        printf '\nProfiles\n  1. Dev\n  2. Server\n  3. Custom\n' >&2
        while read -r -p 'Select a profile [1], or q to exit: ' answer; do
            case "${answer:-1}" in
                1) echo Dev; return ;;
                2) echo Server; return ;;
                3) echo Custom; return ;;
                q) return 1 ;;
            esac
        done
        return 1
    fi
}

# Arguments after the prompt are triples: component ID, description and ON/OFF.
# Only the selected IDs go to stdout so both interfaces feed the same resolver.
checklist() {
    local title=$1 prompt=$2
    shift 2
    if [[ -n "$menu_program" ]]; then
        local rows=$(($# / 3))
        if ((rows > menu_height - 14)); then rows=$((menu_height - 14)); fi
        "$menu_program" "${menu_buttons[@]}" --title "$title" --separate-output --checklist "$prompt"$'\nSpace toggles an item. Enter continues.' \
            0 0 "$rows" "$@" 3>&1 1>&2 2>&3
        return
    fi
    local -a ids=() labels=() flags=()
    local i mark answer
    while (($#)); do ids+=("$1"); labels+=("$2"); flags+=("$3"); shift 3; done
    while true; do
        printf '\n%s\n%s\n' "$title" "$prompt" >&2
        for i in "${!ids[@]}"; do
            mark=' '; [[ "${flags[i]}" != ON ]] || mark=x
            printf '%2d [%s] %-18s %s\n' "$((i+1))" "$mark" "${ids[i]}" "${labels[i]}" >&2
        done
        read -r -p 'Type a number to toggle, Enter to continue, or q to exit: ' answer || return 1
        [[ -n "$answer" ]] || break
        [[ "$answer" != q ]] || return 1
        [[ "$answer" =~ ^[1-9][0-9]?$ ]] && ((answer <= ${#ids[@]})) || continue
        i=$((answer-1))
        if [[ "${flags[i]}" == ON ]]; then flags[i]=OFF; else flags[i]=ON; fi
    done
    for i in "${!ids[@]}"; do
        if [[ "${flags[i]}" == ON ]]; then printf '%s\n' "${ids[i]}"; fi
    done
}
