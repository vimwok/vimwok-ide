# Text wizard for setup.sh.
#
# Screens go to stderr so command substitutions capture selections only.
# Keep this file compatible with Bash 3.2: macOS shows the profile screen
# before setup switches to Homebrew Bash. That also rules out associative
# arrays, namerefs and fractional read timeouts in the shared code paths.
#
# Two input modes share the same screens and the same typed answers:
# - key mode reads single keys (arrows, Space, Enter) and redraws in place;
# - line mode reads whole lines and works on dumb terminals and serial
#   consoles. NVIM_SETUP_PLAIN=1 selects it explicitly.
# In both modes a number followed by Enter picks or toggles that item.
# Colours follow the terminal's capabilities and NO_COLOR.

MENU_QUIT=1
MENU_BACK=3
# setup.sh keeps the visible steps in sync with the chosen profile.
MENU_STEPS=(Profile Dependencies Backup Review Install)
MENU_STEP=Profile

menu_init() {
    MENU_KEYS=0 MENU_COLOR=0
    MENU_CLEAR= MENU_HOME= MENU_EL= MENU_ED= MENU_HIDE= MENU_SHOW=
    MENU_BOLD= MENU_DIM= MENU_REV= MENU_OFF=
    MENU_ACCENT= MENU_GOOD= MENU_WARN= MENU_BAD=
    MENU_RULE=- MENU_SEP='>' MENU_MORE=... MENU_UPDOWN='Up/Down'
    MENU_ESC_WAIT=1
    if ((BASH_VERSINFO[0] >= 4)); then MENU_ESC_WAIT=0.2; fi
    case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
        *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*)
            # Box drawing is present in Linux console fonts; other symbols
            # are used only on terminal emulators.
            MENU_RULE='─'
            if [[ "${TERM:-}" != linux ]]; then MENU_SEP='›' MENU_MORE='…' MENU_UPDOWN='↑/↓'; fi ;;
    esac
    [[ -t 0 && -t 2 ]] || return 0
    case "${TERM:-dumb}" in dumb|unknown) return 0 ;; esac
    command -v tput >/dev/null 2>&1 || return 0
    MENU_CLEAR=$(tput clear 2>/dev/null) || MENU_CLEAR=
    MENU_HOME=$(tput home 2>/dev/null || tput cup 0 0 2>/dev/null) || MENU_HOME=
    MENU_EL=$(tput el 2>/dev/null) || MENU_EL=
    MENU_ED=$(tput ed 2>/dev/null) || MENU_ED=
    MENU_HIDE=$(tput civis 2>/dev/null) || MENU_HIDE=
    MENU_SHOW=$(tput cnorm 2>/dev/null) || MENU_SHOW=
    MENU_BOLD=$(tput bold 2>/dev/null) || MENU_BOLD=
    MENU_DIM=$(tput dim 2>/dev/null) || MENU_DIM=
    MENU_REV=$(tput rev 2>/dev/null) || MENU_REV=
    MENU_OFF=$(tput sgr0 2>/dev/null) || MENU_OFF=
    if [[ -z "$MENU_OFF" ]]; then MENU_BOLD= MENU_DIM= MENU_REV=; fi
    local colors
    colors=$(tput colors 2>/dev/null) || colors=0
    if [[ -z "${NO_COLOR:-}" && -n "$MENU_OFF" && "$colors" =~ ^[0-9]+$ ]] && ((colors >= 8)); then
        MENU_COLOR=1
        MENU_ACCENT=$(tput setaf 6 2>/dev/null) || MENU_ACCENT=
        MENU_GOOD=$(tput setaf 2 2>/dev/null) || MENU_GOOD=
        MENU_WARN=$(tput setaf 3 2>/dev/null) || MENU_WARN=
        MENU_BAD=$(tput setaf 1 2>/dev/null) || MENU_BAD=
    fi
    if [[ "${NVIM_SETUP_PLAIN:-0}" != 1 && -n "$MENU_HOME" && -n "$MENU_EL" && -n "$MENU_ED" ]]; then
        MENU_KEYS=1
    fi
}

menu_size() {
    local size rows= cols=
    size=$(stty size </dev/tty 2>/dev/null) || size=
    read -r rows cols <<< "$size" || true
    [[ "$rows" =~ ^[0-9]+$ ]] || rows=${LINES:-24}
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=${COLUMNS:-80}
    [[ "$rows" =~ ^[0-9]+$ ]] && ((rows >= 8)) || rows=24
    [[ "$cols" =~ ^[0-9]+$ ]] && ((cols >= 30)) || cols=80
    MENU_ROWS=$rows
    # Leave the last column free: some terminals wrap when it is written.
    MENU_COLS=$((cols - 1))
    if ((MENU_KEYS == 0 && MENU_COLS > 99)); then MENU_COLS=99; fi
}

# Cut text to a width and put the result in REPLY.
menu_fit() {
    local text=$1 width=$2
    if ((${#text} <= width)); then REPLY=$text; return; fi
    if ((width > ${#MENU_MORE})); then
        REPLY=${text:0:$((width - ${#MENU_MORE}))}$MENU_MORE
    else
        REPLY=${text:0:$width}
    fi
}

menu_pad() {
    REPLY=$1
    while ((${#REPLY} < $2)); do REPLY="$REPLY "; done
}

# Word-wrap text into MENU_WRAPPED. Continuation lines get the given indent.
menu_wrap() {
    local text=$1 width=$2 indent=${3:-} line= word lead=
    local -a words=()
    MENU_WRAPPED=()
    lead=${text%%[! ]*}
    read -ra words <<< "$text" || true
    if ((${#words[@]} == 0)); then MENU_WRAPPED=(''); return; fi
    line=$lead
    for word in "${words[@]}"; do
        if [[ -n "${line// /}" ]] && ((${#line} + 1 + ${#word} > width)); then
            MENU_WRAPPED+=("$line")
            line=$indent
        fi
        if [[ -n "${line// /}" ]]; then line="$line $word"; else line="$line$word"; fi
        while ((${#line} > width)); do
            MENU_WRAPPED+=("${line:0:$width}")
            line=$indent${line:$width}
        done
    done
    MENU_WRAPPED+=("$line")
}

# Colour status words and plan markers. Works on already wrapped lines.
menu_paint() {
    REPLY=$1
    ((MENU_COLOR)) || return 0
    local good=$MENU_GOOD warn=$MENU_WARN bad=$MENU_BAD off=$MENU_OFF
    REPLY=${REPLY//\[installed\]/$good[installed]$off}
    REPLY=${REPLY//\[OK\]/$good[OK]$off}
    REPLY=${REPLY//\[install\]/$good[install]$off}
    REPLY=${REPLY//\[missing\]/$bad[missing]$off}
    REPLY=${REPLY//\[outdated\]/$warn[outdated]$off}
    REPLY=${REPLY//\[old\]/$warn[old]$off}
    REPLY=${REPLY//\[partial\]/$warn[partial]$off}
    REPLY=${REPLY//\[differs\]/$warn[differs]$off}
    REPLY=${REPLY//\[other\]/$warn[other]$off}
    REPLY=${REPLY//\[present\]/$MENU_DIM[present]$off}
}

menu_add() { MENU_LINES+=("$1"); }

menu_rule() {
    local rule= i
    for ((i = 0; i < MENU_COLS; i++)); do rule=$rule$MENU_RULE; done
    menu_add "$MENU_DIM$rule$MENU_OFF"
}

# The product line, the step trail and the screen title.
menu_header() {
    local title=$1 description=$2 i n=0 total=${#MENU_STEPS[@]} step trail= plain= right paragraph
    for i in "${!MENU_STEPS[@]}"; do
        if [[ "${MENU_STEPS[i]}" == "$MENU_STEP" ]]; then n=$((i + 1)); fi
    done
    MENU_LINES=()
    right="Step $n of $total"
    ((n)) || right=
    menu_pad ' VimWok IDE setup' $((MENU_COLS - ${#right}))
    menu_add "$MENU_BOLD$MENU_ACCENT$REPLY$MENU_OFF$MENU_DIM$right$MENU_OFF"
    for i in "${!MENU_STEPS[@]}"; do
        step=${MENU_STEPS[i]}
        if ((i)); then trail="$trail $MENU_DIM$MENU_SEP$MENU_OFF "; plain="$plain $MENU_SEP "; fi
        if ((i + 1 == n)); then
            if [[ -n "$MENU_REV" ]]; then
                trail="$trail$MENU_REV$MENU_BOLD $step $MENU_OFF"
            else
                trail="$trail[$step]"
            fi
            plain="$plain[$step]"
        elif ((i + 1 < n)); then
            trail="$trail$MENU_GOOD$step$MENU_OFF"; plain="$plain$step"
        else
            trail="$trail$MENU_DIM$step$MENU_OFF"; plain="$plain$step"
        fi
    done
    if ((${#plain} + 1 > MENU_COLS)); then
        menu_add " $MENU_BOLD$MENU_STEP$MENU_OFF"
    else
        menu_add " $trail"
    fi
    menu_rule
    menu_add ''
    menu_add " $MENU_BOLD$MENU_ACCENT$title$MENU_OFF"
    MENU_DESCRIPTION=()
    while IFS= read -r paragraph; do
        menu_wrap "$paragraph" $((MENU_COLS - 1))
        for i in "${!MENU_WRAPPED[@]}"; do MENU_DESCRIPTION+=("${MENU_WRAPPED[i]}"); done
    done <<< "$description"
}

# Description lines, limited to what still leaves room for the body.
menu_description() {
    local limit=$1 i count=${#MENU_DESCRIPTION[@]}
    if ((count > limit)); then count=$limit; fi
    for ((i = 0; i < count; i++)); do
        REPLY=${MENU_DESCRIPTION[i]}
        if ((i + 1 == count && count < ${#MENU_DESCRIPTION[@]})); then
            menu_fit "$REPLY" $((MENU_COLS - 1 - ${#MENU_MORE}))
            REPLY=$REPLY$MENU_MORE
        fi
        menu_paint "$REPLY"
        menu_add " $REPLY"
    done
    menu_add ''
}

menu_footer() {
    local status=$1 hints=$2
    menu_rule
    if ((MENU_KEYS)) || [[ -n "$status" ]]; then menu_add " $status"; fi
    if ((MENU_KEYS)); then
        menu_fit "$hints" $((MENU_COLS - 1))
        menu_add " $MENU_DIM$REPLY$MENU_OFF"
    fi
}

# Text without the styles this file uses, in REPLY.
menu_plain() {
    local code
    REPLY=$1
    for code in "$MENU_BOLD" "$MENU_DIM" "$MENU_REV" "$MENU_OFF" "$MENU_ACCENT" "$MENU_GOOD" "$MENU_WARN" "$MENU_BAD"; do
        if [[ -n "$code" ]]; then REPLY=${REPLY//"$code"/}; fi
    done
}

menu_flush() {
    local out i n=${#MENU_LINES[@]} line
    if ((MENU_KEYS)); then
        out=$MENU_HOME
        for ((i = 0; i < n; i++)); do
            line=${MENU_LINES[i]}
            # A wrapped line would shift the whole screen; drop its styles and cut it.
            menu_plain "$line"
            if ((${#REPLY} > MENU_COLS)); then menu_fit "$REPLY" "$MENU_COLS"; line=$REPLY; fi
            out=$out$line$MENU_OFF$MENU_EL
            if ((i + 1 < n)); then out=$out$'\n'; fi
        done
        printf '%s' "$out$MENU_ED" >&2
    else
        printf '%s\n' "${MENU_LINES[@]}" >&2
    fi
}

menu_open() {
    if [[ -n "$MENU_CLEAR" ]]; then printf '%s' "$MENU_CLEAR" >&2; else printf '\n' >&2; fi
    if ((MENU_KEYS)); then
        printf '%s' "$MENU_HIDE" >&2
        trap 'menu_interrupted' INT TERM
    fi
}

menu_close() {
    if ((MENU_KEYS)); then
        trap - INT TERM
        printf '%s%s\n' "$MENU_SHOW" "$MENU_OFF" >&2
    fi
}

menu_interrupted() {
    stty echo icanon </dev/tty 2>/dev/null || true
    printf '%s%s\n' "$MENU_SHOW" "$MENU_OFF" >&2
    exit 130
}

menu_can_back() { [[ "${MENU_STEPS[0]}" != "$MENU_STEP" ]]; }

# Read one key into MENU_KEY: up, down, pgup, pgdn, home, end, left, right,
# enter, space, erase, esc, eof or the typed character.
menu_key() {
    local key next sequence=
    MENU_KEY=
    if ! IFS= read -rsn1 key; then MENU_KEY=eof; return; fi
    case "$key" in
        '') MENU_KEY=enter ;;
        ' ') MENU_KEY=space ;;
        $'\177'|$'\b') MENU_KEY=erase ;;
        $'\e')
            if ! IFS= read -rsn1 -t "$MENU_ESC_WAIT" next; then MENU_KEY=esc; return; fi
            if [[ "$next" != '[' && "$next" != O ]]; then MENU_KEY=none; return; fi
            while IFS= read -rsn1 -t "$MENU_ESC_WAIT" next; do
                sequence=$sequence$next
                case "$next" in [A-Za-z~]) break ;; esac
            done
            case "$sequence" in
                A) MENU_KEY=up ;;
                B) MENU_KEY=down ;;
                C) MENU_KEY=right ;;
                D) MENU_KEY=left ;;
                H|1~|7~) MENU_KEY=home ;;
                F|4~|8~) MENU_KEY=end ;;
                5~) MENU_KEY=pgup ;;
                6~) MENU_KEY=pgdn ;;
                *) MENU_KEY=none ;;
            esac ;;
        *) MENU_KEY=$key ;;
    esac
}

# Item rows. MENU_KIND is check or radio; MENU_FLAGS holds ON/OFF for check.
menu_row() {
    local i=$1 cursor=$2 width=$MENU_COLS number mark= box= label rest
    printf -v number "%${#MENU_COUNT}d" $((i + 1))
    menu_pad "${MENU_IDS[i]}" "$MENU_ID_WIDTH"
    local id=$REPLY
    if ((i == cursor)); then mark='> '; else mark='  '; fi
    if [[ "$MENU_KIND" == check ]]; then
        if [[ "${MENU_FLAGS[i]}" == ON ]]; then box='[x] '; else box='[ ] '; fi
    fi
    rest=$((width - ${#mark} - ${#box} - ${#number} - ${#id} - 4))
    if ((rest < 10)); then rest=10; fi
    local -a more=()
    if ((MENU_KEYS)); then
        menu_fit "${MENU_LABELS[i]}" "$rest"
        label=$REPLY
    else
        # Line mode has no fixed screen, so long labels wrap under themselves.
        local status=
        label=${MENU_LABELS[i]}
        if ((MENU_STATUS_WIDTH)) && [[ "$label" == \[* ]]; then
            status=${label:0:$((MENU_STATUS_WIDTH + 1))}
            label=${label:$((MENU_STATUS_WIDTH + 1))}
        fi
        menu_wrap "$label" $((rest - ${#status}))
        label=$status${MENU_WRAPPED[0]}
        more=("${MENU_WRAPPED[@]:1}")
        rest=$((rest - ${#status}))
    fi
    if ((i == cursor && MENU_KEYS)) && [[ -n "$MENU_REV" ]]; then
        menu_pad "$mark$box$number  $id  $label" "$width"
        menu_add "$MENU_REV$REPLY$MENU_OFF"
        return
    fi
    if [[ "$box" == '[x] ' ]]; then box="[$MENU_GOOD$MENU_BOLD"x"$MENU_OFF] "; fi
    menu_paint "$label"
    menu_add "$MENU_BOLD$mark$MENU_OFF$box$MENU_DIM$number$MENU_OFF  $MENU_BOLD$id$MENU_OFF  $REPLY"
    if ((${#more[@]})); then
        menu_pad '' $((width - rest))
        for label in "${more[@]}"; do menu_add "$REPLY$label"; done
    fi
}

menu_set_items() {
    local i
    MENU_IDS=() MENU_LABELS=() MENU_FLAGS=() MENU_ID_WIDTH=4
    while (($#)); do
        MENU_IDS+=("$1"); MENU_LABELS+=("$2")
        if [[ "$MENU_KIND" == check ]]; then MENU_FLAGS+=("$3"); shift; fi
        shift 2
    done
    MENU_COUNT=${#MENU_IDS[@]}
    # Labels may start with a detected status such as [missing]; align it as a column.
    MENU_STATUS_WIDTH=0
    for i in "${!MENU_IDS[@]}"; do
        if ((${#MENU_IDS[i]} > MENU_ID_WIDTH)); then MENU_ID_WIDTH=${#MENU_IDS[i]}; fi
        if [[ "${MENU_LABELS[i]}" == \[*\]\ * ]]; then
            REPLY=${MENU_LABELS[i]%%] *}
            if ((${#REPLY} + 1 > MENU_STATUS_WIDTH)); then MENU_STATUS_WIDTH=$((${#REPLY} + 1)); fi
        fi
    done
    if ((MENU_STATUS_WIDTH)); then
        for i in "${!MENU_LABELS[@]}"; do
            if [[ "${MENU_LABELS[i]}" == \[*\]\ * ]]; then
                menu_pad "${MENU_LABELS[i]%%] *}]" "$MENU_STATUS_WIDTH"
                MENU_LABELS[i]="$REPLY ${MENU_LABELS[i]#*] }"
            fi
        done
    fi
    if ((MENU_ID_WIDTH > 18)); then MENU_ID_WIDTH=18; fi
}

menu_selected_count() {
    local i
    REPLY=0
    for i in "${!MENU_FLAGS[@]}"; do
        if [[ "${MENU_FLAGS[i]}" == ON ]]; then REPLY=$((REPLY + 1)); fi
    done
}

menu_toggle() {
    if [[ "${MENU_FLAGS[$1]}" == ON ]]; then MENU_FLAGS[$1]=OFF; else MENU_FLAGS[$1]=ON; fi
}

menu_toggle_all() {
    local i value=ON
    menu_selected_count
    if ((REPLY == MENU_COUNT)); then value=OFF; fi
    for i in "${!MENU_FLAGS[@]}"; do MENU_FLAGS[i]=$value; done
}

# Draw a list screen with the cursor kept inside the visible rows.
menu_draw_list() {
    local title=$1 description=$2 cursor=$3 status=$4 hints=$5 i body limit last
    menu_size
    menu_header "$title" "$description"
    if ((MENU_KEYS)); then
        # Header (5) + blank + footer (3); keep at least four item rows.
        limit=$((MENU_ROWS - 9 - 4))
        if ((limit < 1)); then limit=1; fi
        menu_description "$limit"
        body=$((MENU_ROWS - ${#MENU_LINES[@]} - 3))
        if ((body < 1)); then body=1; fi
        if ((cursor < MENU_TOP)); then MENU_TOP=$cursor; fi
        if ((cursor >= MENU_TOP + body)); then MENU_TOP=$((cursor - body + 1)); fi
        if ((MENU_TOP > MENU_COUNT - body)); then MENU_TOP=$((MENU_COUNT - body)); fi
        if ((MENU_TOP < 0)); then MENU_TOP=0; fi
        MENU_BODY=$body
        last=$((MENU_TOP + body))
        if ((last > MENU_COUNT)); then last=$MENU_COUNT; fi
        for ((i = MENU_TOP; i < last; i++)); do menu_row "$i" "$cursor"; done
        for ((i = last - MENU_TOP; i < body; i++)); do menu_add ''; done
        if ((MENU_COUNT > body)); then
            status="$status$MENU_DIM  ·  items $((MENU_TOP + 1))-$last of $MENU_COUNT$MENU_OFF"
        fi
    else
        menu_description 1000
        for ((i = 0; i < MENU_COUNT; i++)); do menu_row "$i" -1; done
    fi
    menu_footer "$status" "$hints"
    menu_flush
}

menu_number_status() {
    REPLY="${MENU_BOLD}Item $1$MENU_OFF  $MENU_DIM(Enter confirms, Backspace edits)$MENU_OFF"
}

# Shared key loop for check and radio lists. Prints nothing; sets MENU_CURSOR.
# Returns 0 to continue, 1 to quit and 3 to go back.
menu_list_keys() {
    local title=$1 description=$2 hints=$3 summary=$4 cursor=$MENU_CURSOR pending= message= status n
    MENU_TOP=0
    menu_open
    while true; do
        if [[ -n "$pending" ]]; then
            menu_number_status "$pending"; status=$REPLY
        elif [[ -n "$message" ]]; then
            status=$message
        else
            MENU_CURSOR=$cursor
            status=$($summary)
        fi
        menu_draw_list "$title" "$description" "$cursor" "$status" "$hints"
        message=
        menu_key
        case "$MENU_KEY" in
            [0-9])
                n=$((10#$pending$MENU_KEY))
                # The cursor follows the number; Enter applies it as in line mode.
                if ((n >= 1 && n <= MENU_COUNT)); then
                    pending=$n; cursor=$((n - 1))
                else
                    pending=; message="$MENU_WARN""Choose a number from 1 to $MENU_COUNT.$MENU_OFF"
                fi
                continue ;;
            erase)
                if [[ -n "$pending" ]]; then
                    pending=${pending%?}
                    if [[ -n "$pending" ]]; then cursor=$((pending - 1)); fi
                    continue
                fi ;;
            enter|space)
                if [[ -n "$pending" ]]; then
                    cursor=$((pending - 1)); pending=
                    if [[ "$MENU_KIND" == check ]]; then menu_toggle "$cursor"; continue; fi
                    MENU_CURSOR=$cursor; menu_close; return 0
                fi ;;
        esac
        pending=
        case "$MENU_KEY" in
            up|k) cursor=$(((cursor + MENU_COUNT - 1) % MENU_COUNT)) ;;
            down|j) cursor=$(((cursor + 1) % MENU_COUNT)) ;;
            pgup) cursor=$((cursor - MENU_BODY)); ((cursor >= 0)) || cursor=0 ;;
            pgdn) cursor=$((cursor + MENU_BODY)); ((cursor < MENU_COUNT)) || cursor=$((MENU_COUNT - 1)) ;;
            home|g) cursor=0 ;;
            end|G) cursor=$((MENU_COUNT - 1)) ;;
            space)
                if [[ "$MENU_KIND" == check ]]; then menu_toggle "$cursor"; else MENU_CURSOR=$cursor; menu_close; return 0; fi ;;
            a|A) if [[ "$MENU_KIND" == check ]]; then menu_toggle_all; fi ;;
            enter|right) MENU_CURSOR=$cursor; menu_close; return 0 ;;
            b|B|left)
                if menu_can_back; then menu_close; return "$MENU_BACK"; fi
                message="$MENU_DIM""This is the first step.$MENU_OFF" ;;
            q|Q|esc|eof)
                [[ "$MENU_KEY" != eof ]] || { menu_close; return "$MENU_QUIT"; }
                if menu_confirm_quit "$title" "$description" "$cursor" "$hints"; then menu_close; return "$MENU_QUIT"; fi ;;
        esac
    done
}

menu_confirm_quit() {
    local status="$MENU_WARN$MENU_BOLD""Quit setup?$MENU_OFF Nothing is installed yet. y quits, any other key stays."
    if [[ "$MENU_STEP" == Review ]]; then
        menu_draw_review "$1" "$2" "$status" "$4"
    else
        menu_draw_list "$1" "$2" "$3" "$status" "$4"
    fi
    menu_key
    [[ "$MENU_KEY" == y || "$MENU_KEY" == Y ]]
}

menu_check_summary() {
    menu_selected_count
    printf '%s' "$MENU_BOLD$REPLY$MENU_OFF of $MENU_COUNT selected"
}

menu_radio_summary() {
    ((MENU_KEYS)) || return 0
    printf '%s' "Continue with $MENU_BOLD${MENU_IDS[MENU_CURSOR]}$MENU_OFF"
}

menu_back_hint() {
    REPLY=
    if menu_can_back; then REPLY=$1; fi
}

# Line mode: returns 0 to continue, 1 to quit, 3 to go back, 4 to redraw.
menu_line_answer() {
    local answer=$1 number
    local -a numbers=()
    case "$answer" in
        q|Q) return "$MENU_QUIT" ;;
        b|B)
            if menu_can_back; then return "$MENU_BACK"; fi
            MENU_ERROR='This is the first step.'; return 4 ;;
        a|A) if [[ "$MENU_KIND" == check ]]; then menu_toggle_all; return 4; fi ;;
    esac
    read -ra numbers <<< "${answer//,/ }" || true
    if ((${#numbers[@]} == 0)); then return 0; fi
    for number in "${numbers[@]}"; do
        if [[ ! "$number" =~ ^[0-9]+$ ]] || ((10#$number < 1 || 10#$number > MENU_COUNT)); then
            MENU_ERROR="Choose a number from 1 to $MENU_COUNT."
            return 4
        fi
    done
    if [[ "$MENU_KIND" == radio ]]; then
        if ((${#numbers[@]} > 1)); then MENU_ERROR='Choose one number.'; return 4; fi
        MENU_CURSOR=$((10#${numbers[0]} - 1))
        return 0
    fi
    for number in "${numbers[@]}"; do menu_toggle $((10#$number - 1)); done
    return 4
}

menu_list_lines() {
    local title=$1 description=$2 prompt=$3 summary=$4 answer status code
    MENU_ERROR=
    menu_open
    while true; do
        status=$($summary)
        if [[ -n "$MENU_ERROR" ]]; then status="$MENU_WARN$MENU_ERROR$MENU_OFF"; fi
        menu_draw_list "$title" "$description" -1 "$status" ''
        MENU_ERROR=
        read -r -p "$prompt" answer || return "$MENU_QUIT"
        code=0
        menu_line_answer "$answer" || code=$?
        if ((code != 4)); then return "$code"; fi
    done
}

# choose_one TITLE DESCRIPTION DEFAULT_ID ID LABEL ... prints the chosen ID.
choose_one() {
    local title=$1 description=$2 default=$3 i hints code=0
    shift 3
    MENU_KIND=radio
    menu_set_items "$@"
    MENU_CURSOR=0
    for i in "${!MENU_IDS[@]}"; do
        if [[ "${MENU_IDS[i]}" == "$default" ]]; then MENU_CURSOR=$i; fi
    done
    if ((MENU_KEYS)); then
        menu_back_hint '  b back'
        hints="$MENU_UPDOWN or number move  Enter select$REPLY  q quit"
        menu_list_keys "$title" "$description" "$hints" menu_radio_summary || code=$?
    else
        menu_back_hint ', b back'
        menu_list_lines "$title" "$description" \
            "Select 1-$MENU_COUNT [$((MENU_CURSOR + 1))]$REPLY, q quits: " menu_radio_summary || code=$?
    fi
    if ((code)); then return "$code"; fi
    printf '%s\n' "${MENU_IDS[MENU_CURSOR]}"
}

choose_profile() {
    choose_one PROFILES 'Choose how much of VimWok IDE to install. You can review every component before anything changes.' \
        "${1:-Dev}" \
        Dev 'Desktop editor with language tools, Git integration and project navigation' \
        Server 'Lightweight native editor for remote shells and local terminals, works offline' \
        Custom 'Desktop editor with the modules you pick, including Copilot and AI Mentor'
}

# checklist TITLE DESCRIPTION ID LABEL ON|OFF ... prints the selected IDs.
checklist() {
    local title=$1 description=$2 i hints code=0
    shift 2
    MENU_KIND=check
    menu_set_items "$@"
    MENU_CURSOR=0
    if ((MENU_KEYS)); then
        menu_back_hint '  b back'
        hints="$MENU_UPDOWN move  Space toggle  a all  Enter continue$REPLY  q quit"
        menu_list_keys "$title" "$description" "$hints" menu_check_summary || code=$?
    else
        menu_back_hint ', b back'
        menu_list_lines "$title" "$description" \
            "Numbers toggle, a all, Enter continues$REPLY, q quits: " menu_check_summary || code=$?
    fi
    if ((code)); then return "$code"; fi
    for i in "${!MENU_IDS[@]}"; do
        if [[ "${MENU_FLAGS[i]}" == ON ]]; then printf '%s\n' "${MENU_IDS[i]}"; fi
    done
}

# Wrapped and painted plan lines in MENU_PLAN.
menu_plan_lines() {
    local line lead i prefix extra style width=$((MENU_COLS - 1)) column=24
    local columns
    printf -v columns '%*s' "$column" ''
    MENU_PLAN=()
    while IFS= read -r line || [[ -n "$line" ]]; do
        if ((${#line} <= width)); then
            MENU_WRAPPED=("$line")
        elif [[ "$line" == '  ['*']  '* || "$line" == "$columns"[!\ ]* ]] && ((width > column + 20)); then
            # Plan items keep their marker and id columns; only the text wraps.
            prefix=${line:0:$column}
            extra=
            if [[ "${line:$column}" == Missing:* ]] && ((width - column >= 45)); then extra='         '; fi
            menu_wrap "${line:$column}" $((width - column)) "$extra"
            MENU_WRAPPED[0]=$prefix${MENU_WRAPPED[0]}
            for ((i = 1; i < ${#MENU_WRAPPED[@]}; i++)); do MENU_WRAPPED[i]=$columns${MENU_WRAPPED[i]}; done
        else
            lead=${line%%[! ]*}
            menu_wrap "$line" "$width" "$lead    "
        fi
        style=
        case "${MENU_WRAPPED[0]}" in
            Profile\ *|Install\ plan*) style=$MENU_BOLD ;;
            Required\ command:*|*Missing:*|Install\ *|Compiler\ tools:*) style=$MENU_WARN ;;
        esac
        for i in "${!MENU_WRAPPED[@]}"; do
            line=${MENU_WRAPPED[i]}
            if [[ -n "$style" ]]; then line="$style$line$MENU_OFF"; else menu_paint "$line"; line=$REPLY; fi
            MENU_PLAN+=(" $line")
        done
    done < "$MENU_PLAN_FILE"
}

menu_draw_review() {
    local title=$1 description=$2 status=$3 hints=$4 i body last
    menu_size
    menu_header "$title" "$description"
    menu_plan_lines
    if ((MENU_KEYS)); then
        menu_description $((MENU_ROWS - 13))
        body=$((MENU_ROWS - ${#MENU_LINES[@]} - 3))
        if ((body < 1)); then body=1; fi
        MENU_BODY=$body
        if ((MENU_TOP > ${#MENU_PLAN[@]} - body)); then MENU_TOP=$((${#MENU_PLAN[@]} - body)); fi
        if ((MENU_TOP < 0)); then MENU_TOP=0; fi
        last=$((MENU_TOP + body))
        if ((last > ${#MENU_PLAN[@]})); then last=${#MENU_PLAN[@]}; fi
        for ((i = MENU_TOP; i < last; i++)); do menu_add "${MENU_PLAN[i]}"; done
        for ((i = last - MENU_TOP; i < body; i++)); do menu_add ''; done
        if ((${#MENU_PLAN[@]} > body)); then
            status="$status$MENU_DIM  ·  lines $((MENU_TOP + 1))-$last of ${#MENU_PLAN[@]}$MENU_OFF"
        fi
    else
        menu_description 1000
        for i in "${!MENU_PLAN[@]}"; do menu_add "${MENU_PLAN[i]}"; done
    fi
    menu_footer "$status" "$hints"
    menu_flush
}

# Returns 0 to install, 1 to cancel and 3 to go back.
review_install() {
    local title='INSTALL PLAN' answer hints status message=
    local description='Check the plan below. Starting the install also approves any system packages it lists. Until then nothing on this computer changes.'
    MENU_PLAN_FILE=$1
    MENU_TOP=0
    menu_open
    if ((MENU_KEYS)); then
        hints="$MENU_UPDOWN scroll  Enter install  b back  q cancel"
        while true; do
            status=${message:-"${MENU_GOOD}${MENU_BOLD}Ready to install.$MENU_OFF Press Enter to start."}
            message=
            menu_draw_review "$title" "$description" "$status" "$hints"
            menu_key
            case "$MENU_KEY" in
                up|k) MENU_TOP=$((MENU_TOP - 1)) ;;
                down|j) MENU_TOP=$((MENU_TOP + 1)) ;;
                pgup|erase) MENU_TOP=$((MENU_TOP - MENU_BODY)) ;;
                pgdn|space) MENU_TOP=$((MENU_TOP + MENU_BODY)) ;;
                home|g) MENU_TOP=0 ;;
                end|G) MENU_TOP=${#MENU_PLAN[@]} ;;
                enter) menu_close; return 0 ;;
                b|B|left) menu_close; return "$MENU_BACK" ;;
                q|Q|esc) if menu_confirm_quit "$title" "$description" 0 "$hints"; then menu_close; return "$MENU_QUIT"; fi ;;
                eof) menu_close; return "$MENU_QUIT" ;;
            esac
        done
    fi
    while true; do
        menu_draw_review "$title" "$description" "${message:-Ready to install.}" ''
        read -r -p 'Press Enter to install, b to go back, or q to cancel: ' answer || return "$MENU_QUIT"
        case "$answer" in
            '') return 0 ;;
            b|B) return "$MENU_BACK" ;;
            q|Q) return "$MENU_QUIT" ;;
            *) message="${MENU_WARN}Press Enter, b or q.$MENU_OFF" ;;
        esac
    done
}

# A screen without input while setup inspects the computer.
menu_busy() {
    if [[ -n "$MENU_CLEAR" ]]; then printf '%s' "$MENU_CLEAR" >&2; fi
    menu_size
    menu_header "$1" "$2"
    menu_description 1000
    printf '%s\n' "${MENU_LINES[@]}" >&2
}

# Frame for the installer output that follows.
menu_install_start() {
    menu_open
    if ((MENU_KEYS)); then printf '%s' "$MENU_SHOW" >&2; trap - INT TERM; fi
    menu_size
    menu_header INSTALLING 'Setup output follows. Package managers may ask for your password.'
    menu_description 1000
    menu_rule
    printf '%s\n' "${MENU_LINES[@]}" >&2
}

menu_install_finish() {
    local code=$1
    MENU_LINES=()
    menu_size
    menu_add ''
    menu_rule
    if ((code == 0)); then
        menu_add " $MENU_GOOD$MENU_BOLD""Installation complete.$MENU_OFF The command to start the editor is shown above."
    else
        menu_add " $MENU_BAD$MENU_BOLD""Installation stopped (exit code $code).$MENU_OFF The messages above explain why."
    fi
    printf '%s\n' "${MENU_LINES[@]}" >&2
}

menu_init
