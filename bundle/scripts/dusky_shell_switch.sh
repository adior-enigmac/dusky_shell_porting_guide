#!/usr/bin/env bash
# ==============================================================================
# DUSKY UNIVERSAL SHELL SWITCHER - CORE ENGINE
# ==============================================================================
# Seamless, clean switching between desktop shells:
# 1. Dusky Native (Waybar + Mako + Rofi)
# 2. Serpantinum (Quickshell Bar, Dock, Widgets)
# 3. iNiR Desktop Shell (iRiS Dynamic Island, Material ii, Waffle)
# 4. Skwd Mini (Rust)
# 5. Vitreus (pleamar scenes, Rust + Vulkan)
# Guarantees zero duplicate processes, zero service conflicts, zero lock leaks.
# ==============================================================================

set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"

# Names the running switch by its pid, so that one that was killed never blocks the next.
LOCK="${XDG_RUNTIME_DIR:-/tmp}/dusky_shell_switch.lock"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dusky"
STATE_FILE="${STATE_DIR}/active_shell"
SUBSHELL_FILE="${STATE_DIR}/active_subshell"
LEGACY_BAR_STATE="${STATE_DIR}/active_bar"

SERPANTINUM_SETTINGS="${XDG_CONFIG_HOME:-$HOME/.config}/serpantinum/settings.json"
QS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
INIR_DIR="$QS_DIR/inir"
SKWD_MINI_SETTINGS="${XDG_CONFIG_HOME:-$HOME/.config}/skwd-mini/settings.json"
INIR_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/inir/config.json"
VITREUS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/pleamar/shells/vitreus"
PLEAMAR="${HOME}/.local/bin/pleamar"
GUI_SWITCHER="${HOME}/user_scripts/hypr/dusky_shell_switcher.py"

# Capture target workspace upfront: passed as $2 or queried from Hyprland
TARGET_WS="${2:-}"
if [[ -z "$TARGET_WS" ]]; then
    TARGET_WS="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // empty' 2>/dev/null || true)"
fi

restore_workspace() {
    if [[ -n "${TARGET_WS:-}" && "$TARGET_WS" =~ ^[0-9]+$ ]]; then
        hyprctl dispatch "hl.dsp.focus({ workspace = \"${TARGET_WS}\" })" >/dev/null 2>&1 \
            || hyprctl dispatch workspace "$TARGET_WS" >/dev/null 2>&1 || true
        (
            sleep 0.15
            hyprctl dispatch "hl.dsp.focus({ workspace = \"${TARGET_WS}\" })" >/dev/null 2>&1 \
                || hyprctl dispatch workspace "$TARGET_WS" >/dev/null 2>&1 || true
            sleep 0.5
            hyprctl dispatch "hl.dsp.focus({ workspace = \"${TARGET_WS}\" })" >/dev/null 2>&1 \
                || hyprctl dispatch workspace "$TARGET_WS" >/dev/null 2>&1 || true
            sleep 1.0
            hyprctl dispatch "hl.dsp.focus({ workspace = \"${TARGET_WS}\" })" >/dev/null 2>&1 \
                || hyprctl dispatch workspace "$TARGET_WS" >/dev/null 2>&1 || true
        ) </dev/null >/dev/null 2>&1 &
        disown || true
    fi
}

mkdir -p "$STATE_DIR"

notify() {
    local title="$1"
    local msg="$2"
    local icon="${3:-preferences-desktop-theme}"
    if command -v notify-send &>/dev/null; then
        notify-send -a "Shell Switcher" -i "$icon" -r 9944 "$title" "$msg" 2>/dev/null || true
    fi
}

get_active_shell() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE" | tr -d '[:space:]'
    else
        echo "dusky"
    fi
}

save_active_shell() {
    local shell="$1"
    local subshell="${2:-$shell}"
    printf '%s\n' "$shell" > "$STATE_FILE"
    printf '%s\n' "$subshell" > "$SUBSHELL_FILE" 2>/dev/null || true
    if [[ "$shell" == "dusky" ]]; then
        printf 'waybar\n' > "$LEGACY_BAR_STATE" 2>/dev/null || true
    else
        printf '%s\n' "$shell" > "$LEGACY_BAR_STATE" 2>/dev/null || true
    fi
}

# ── processes ─────────────────────────────────────────────────────────────────
# pkill -f sees whole command lines. Every pattern is therefore tied to the program that runs: an editor, a terminal or
# a search that only mentions one of these names must survive a switch.
script_re() { # name of a script -> pattern for "bash /path/name ..." or "/path/name ..."
    printf '%s' "^([^ ]*/)?((ba|z|fi|da)?sh|python[0-9.]*)( -[^ ]+)* [^ ]*$1( |\$)|^[^ ]*/$1( |\$)"
}
program_re() { printf '%s' "^([^ ]*/)?$1( |\$)"; }
SERPANTINUM_RE='^([^ ]*/)?(quickshell|qs) .*quickshell/([^ ]*/)?[sS]hell\.qml'
INIR_RE='^([^ ]*/)?(inir-shell |(quickshell|qs) .*quickshell/inir)'

running() { pgrep -u "$UID" -f "$1" >/dev/null 2>&1; }
stop_all() { pkill "-$1" -u "$UID" -f "$2" 2>/dev/null || true; }

kill_serpantinum_all() {
    local name
    # The daemon first: it starts the shell again half a second after it is gone.
    stop_all KILL "$(script_re serpantinumd)"
    stop_all KILL "$SERPANTINUM_RE"
    timeout 3 serpantinum-audio stop >/dev/null 2>&1 || true
    stop_all KILL "$(program_re serpantinum-audio)"
    # Its core and the trackers it starts: left alone, every switch away added three more of them.
    timeout 3 serpantinum-core quit >/dev/null 2>&1 || true
    stop_all TERM "$(program_re serpantinum-core)"
    for name in hypr_event_stream.py focus_daemon.py sys_fetcher.sh current_focus.sh art_fetch.sh; do
        stop_all KILL "$(script_re "$name")"
    done
    stop_all KILL '^([^ ]*/)?cava .*quickshell'
    stop_all KILL '^([^ ]*/)?inotifywait .*(serpantinum|backlight)'
    rm -f /tmp/serpantinumd.pid /tmp/serpantinumd.lock 2>/dev/null || true
}

kill_inir_all() {
    local name
    if running "$INIR_RE"; then timeout 5 inir kill >/dev/null 2>&1 || true; fi
    stop_all KILL "$INIR_RE"
    # The scripts it runs
    stop_all KILL '^([^ ]*/)?((ba|z|fi|da)?sh|python[0-9.]*)( -[^ ]+)* [^ ]*quickshell/inir/'
    stop_all KILL '^[^ ]*quickshell/inir/'
    for name in dev_hot_reload.py keyboard_lock_state_daemon.py inir_super_overview applycolor.sh; do
        stop_all KILL "$(script_re "$name")"
    done
}

# Changes a settings file in one step: a shell that reads it meanwhile sees the old or the new file, never half of one.
edit_json() { # file, jq arguments...
    local file tmp
    [[ -f "$1" ]] && command -v jq >/dev/null 2>&1 || return 0
    file="$(realpath "$1")"; shift
    tmp="$(mktemp "$file.XXXXXX")" || return 0
    if jq "$@" "$file" > "$tmp" 2>/dev/null && [[ -s "$tmp" ]] && ! cmp -s "$tmp" "$file"; then
        chmod --reference="$file" "$tmp"
        mv -f "$tmp" "$file"
    fi
    rm -f "$tmp"
}

kill_dusky_all() {
    killall -9 waybar 2>/dev/null || true
    pkill -9 -x waybar 2>/dev/null || true

    systemctl --user mask mako.service 2>/dev/null || true
    systemctl --user stop mako.service 2>/dev/null || true
    killall -9 mako 2>/dev/null || true
    pkill -9 -x mako 2>/dev/null || true
}

kill_skwd_mini_all() {
    systemctl --user mask skwd-mini-notify.service 2>/dev/null || true
    systemctl --user stop skwd-mini.service skwd-mini-notify.service skwd-mini-tray.service skwd-mini-mail.service skwd-mini-clipboard.service skwd-mini-sound.service skwd-mini-player.service 2>/dev/null || true
    # Its weather timer went on every hour, whatever shell was running.
    systemctl --user stop 'skwd-mini-weather@*.timer' 'skwd-mini-weather@*.service' 2>/dev/null || true
    stop_all KILL '^([^ ]*/)?skwd-(mini|mini-[a-z-]+|[a-z]+-mini)( |$)'
}

vitreus_running() {
    pgrep -f "[p]leamar --scene ${VITREUS_DIR}/" >/dev/null 2>&1 || pgrep -f "[v]itreus-keep ${VITREUS_DIR}/" >/dev/null 2>&1
}

kill_vitreus_all() {
    vitreus_running || return 0

    # A locker that is killed while it holds the lock leaves the session locked with nothing to type into.
    if [[ "$(timeout 2 "$PLEAMAR" --say lockscreen "get locked" 2>/dev/null || true)" == "true" ]]; then
        echo "[dusky_shell_switch] Vitreus holds the screen lock: unlock first." >&2
        exit 1
    fi

    # Keepers first (or they start the scenes again), and with TERM: that is when they give Hyprland its gaps back.
    pkill -TERM -f "[v]itreus-keep ${VITREUS_DIR}/" 2>/dev/null || true
    pkill -TERM -f "[p]leamar --scene ${VITREUS_DIR}/" 2>/dev/null || true
    for _ in {1..20}; do
        vitreus_running || break
        sleep 0.1
    done
    pkill -9 -f "[v]itreus-keep ${VITREUS_DIR}/" 2>/dev/null || true
    pkill -9 -f "[p]leamar --scene ${VITREUS_DIR}/" 2>/dev/null || true
    stop_all TERM "^(([^ ]*/)?((ba)?sh|python[0-9.]*)( -[^ ]+)* )?${VITREUS_DIR}/bin/vitreus-"
    pkill -x "vitreus-watch" 2>/dev/null || true

    # Caffeine stops hypridle.service: without the shell nothing would ever start it again.
    if pkill -x "vitreus-inhibit" 2>/dev/null; then
        systemctl --user start hypridle.service 2>/dev/null || true
    fi

    # Whatever else it told Hyprland live (gaps, rounding) goes with a reload.
    hyprctl reload config-only >/dev/null 2>&1 || true
}

apply_dusky() {
    # 1. Terminate all foreign shells
    kill_vitreus_all
    kill_serpantinum_all
    kill_inir_all
    kill_skwd_mini_all

    # 2. Unmask and start Dusky Mako notification daemon
    systemctl --user unmask mako.service 2>/dev/null || true
    systemctl --user start mako.service --no-block 2>/dev/null || pgrep -x mako >/dev/null || setsid nohup mako </dev/null >/dev/null 2>&1 &
    disown || true

    # 3. Start Dusky Waybar
    if ! pgrep -x waybar >/dev/null; then
        setsid nohup waybar </dev/null >/dev/null 2>&1 &
        disown || true
    fi

    save_active_shell "dusky" "dusky"

    if [[ -x "$HOME/user_scripts/hypr/sync_wallpaper.sh" ]]; then
        setsid nohup "$HOME/user_scripts/hypr/sync_wallpaper.sh" </dev/null >/dev/null 2>&1 &
        disown || true
    fi

    restore_workspace

    notify "Dusky Native Active" "Waybar and Mako notifications active" "preferences-desktop-display"
}

apply_serpantinum() {
    # 1. Stop all Dusky and iNiR components; mask mako
    kill_vitreus_all
    kill_dusky_all
    kill_inir_all
    kill_skwd_mini_all
    kill_serpantinum_all

    # 2. Ensure Serpantinum components are enabled in settings.json
    edit_json "$SERPANTINUM_SETTINGS" '.bar.enabled = true | .dock.enabled = true | .widgets.enabled = true | .notifications.enabled = true | .launcher.enabled = true | .clipboard.enabled = true | .lock.enabled = true | .general.focusDaemonEnabled = true | if (.wallpaper | type) == "object" then .wallpaper = "" else . end'

    save_active_shell "serpantinum" "serpantinum"

    if [[ -x "$HOME/user_scripts/hypr/sync_wallpaper.sh" ]]; then
        setsid nohup "$HOME/user_scripts/hypr/sync_wallpaper.sh" </dev/null >/dev/null 2>&1 &
        disown || true
    fi

    # 3. Launch serpantinumd fully detached. It starts the screen time tracker itself: a second one counted everything twice.
    setsid nohup serpantinumd start </dev/null >/dev/null 2>&1 &
    disown || true

    restore_workspace

    # 4. Notify
    (
        sleep 1.2
        notify "Serpantinum Active" "Serpantinum Bar, Dock & Widgets active" "preferences-desktop-theme"
    ) </dev/null >/dev/null 2>&1 &
    disown || true
}

apply_inir() {
    local family="${1:-iris}"

    # 1. Stop Dusky and Serpantinum components; mask mako
    kill_vitreus_all
    kill_dusky_all
    kill_serpantinum_all
    kill_skwd_mini_all

    # 2. Ensure iNiR config uses desired panelFamily and skwd-wall background
    edit_json "$INIR_CONFIG" --arg fam "$family" '.panelFamily = $fam | .modules.background = true'

    save_active_shell "inir" "inir-${family}"

    if [[ -x "$HOME/user_scripts/hypr/sync_wallpaper.sh" ]]; then
        setsid nohup "$HOME/user_scripts/hypr/sync_wallpaper.sh" </dev/null >/dev/null 2>&1 &
        disown || true
    fi

    # 3. Check if iNiR is already running
    if running "$INIR_RE"; then
        # Dynamically switch family via IPC
        timeout 5 inir panelFamily set "$family" >/dev/null 2>&1 || true
    else
        # Launch iNiR detached via inir run --daemon
        setsid nohup inir run --daemon </dev/null >/dev/null 2>&1 &
        disown || true
    fi

    restore_workspace

    local pretty_family="iRiS Island"
    case "$family" in
        ii) pretty_family="Material ii" ;;
        waffle) pretty_family="Waffle (Win11)" ;;
        iris) pretty_family="iRiS (Dynamic Island)" ;;
    esac

    (
        sleep 1.2
        notify "iNiR Shell Active" "Panel Family: ${pretty_family}" "preferences-desktop-wallpaper"
    ) </dev/null >/dev/null 2>&1 &
    disown || true
}

apply_skwd_mini() {
    # 1. Stop Dusky, Serpantinum, and iNiR components; mask mako
    kill_vitreus_all
    kill_dusky_all
    kill_serpantinum_all
    kill_inir_all
    kill_skwd_mini_all

    # 2. Unmask skwd-mini-notify so it can claim org.freedesktop.Notifications
    systemctl --user unmask skwd-mini-notify.service 2>/dev/null || true

    save_active_shell "skwd-mini" "skwd-mini"

    if [[ -x "$HOME/user_scripts/hypr/sync_wallpaper.sh" ]]; then
        setsid nohup "$HOME/user_scripts/hypr/sync_wallpaper.sh" </dev/null >/dev/null 2>&1 &
        disown || true
    fi

    # 3. Start skwd-mini systemd user services
    systemctl --user start skwd-mini.service skwd-mini-notify.service skwd-mini-tray.service skwd-mini-mail.service 2>/dev/null || true
    # Without a city its weather service only fails.
    if jq -e '[.weather.city, .weather.location, .weather.latitude] | map(select(. != null and . != "")) | length > 0' "$SKWD_MINI_SETTINGS" >/dev/null 2>&1; then
        systemctl --user start "skwd-mini-weather@$(systemd-escape --path "$SKWD_MINI_SETTINGS").timer" 2>/dev/null || true
    fi

    restore_workspace

    (
        sleep 1.2
        notify "Skwd Mini Active" "Skwd Mini Bar & Notifications active" "preferences-desktop-theme"
    ) </dev/null >/dev/null 2>&1 &
    disown || true
}

start_vitreus_scene() {
    # Each scene runs under its keeper, which starts it again if it stops.
    setsid nohup "$VITREUS_DIR/bin/vitreus-keep" "$VITREUS_DIR/$1" ${2:+"$2"} </dev/null >/dev/null 2>&1 &
    disown || true
}

start_vitreus_missing() {
    # The wallpaper's layer (right click on the desktop), the shell, the lock, the desktop widgets.
    local scene
    for scene in wptrans/wptrans.plm vitreus.plm lockscreen/lockscreen.plm desktopclock/desktopclock.plm desktopsysmon/desktopsysmon.plm; do
        running "[v]itreus-keep ${VITREUS_DIR}/${scene}" && continue
        case "$scene" in
            vitreus.plm) start_vitreus_scene "$scene" "${XDG_DATA_HOME:-$HOME/.local/share}/pleamar/vitreus/vitreus.log" ;;
            # Without its own swapchain Hyprland ends the lock screen.
            lockscreen/*) PLEAMAR_SWAPCHAIN=1 start_vitreus_scene "$scene" ;;
            *) start_vitreus_scene "$scene" ;;
        esac
    done
}

apply_vitreus() {
    # 1. Stop every other shell; mask mako (Vitreus owns org.freedesktop.Notifications)
    kill_vitreus_all
    kill_dusky_all
    kill_serpantinum_all
    kill_inir_all
    kill_skwd_mini_all

    save_active_shell "vitreus" "vitreus"

    if [[ -x "$HOME/user_scripts/hypr/sync_wallpaper.sh" ]]; then
        setsid nohup "$HOME/user_scripts/hypr/sync_wallpaper.sh" </dev/null >/dev/null 2>&1 &
        disown || true
    fi

    start_vitreus_missing

    restore_workspace

    (
        sleep 2.5
        notify "Vitreus Active" "Vitreus Island, Dock & Widgets active" "preferences-desktop-theme"
    ) </dev/null >/dev/null 2>&1 &
    disown || true
}

ACTION="${1:-}"

# GUI menu doesn't need the execution lock
if [[ "$ACTION" == "--menu" || "$ACTION" == "menu" || "$ACTION" == "" ]]; then
    if [[ -x "$GUI_SWITCHER" ]]; then
        exec python3 "$GUI_SWITCHER"
    fi
    echo "[dusky_shell_switch] $GUI_SWITCHER is missing." >&2
    exit 1
fi

if [[ "$ACTION" == "--status" || "$ACTION" == "status" ]]; then
    get_active_shell
    exit 0
fi

shell_installed() { # shell or subshell
    case "$1" in
        dusky)       command -v waybar >/dev/null 2>&1 ;;
        serpantinum) command -v serpantinumd >/dev/null 2>&1 && [[ -f "$QS_DIR/Shell.qml" ]] ;;
        inir*)       command -v inir >/dev/null 2>&1 && [[ -f "$INIR_DIR/shell.qml" ]] ;;
        skwd-mini)   command -v skwd-mini >/dev/null 2>&1 && systemctl --user cat skwd-mini.service >/dev/null 2>&1 ;;
        vitreus)     [[ -x "$PLEAMAR" && -f "$VITREUS_DIR/vitreus.plm" ]] ;;
        *)           return 1 ;;
    esac
}

apply() { # subshell name, as in active_subshell
    case "$1" in
        serpantinum) apply_serpantinum ;;
        inir-ii)     apply_inir "ii" ;;
        inir-waffle) apply_inir "waffle" ;;
        inir*)       apply_inir "iris" ;;
        skwd-mini)   apply_skwd_mini ;;
        vitreus)     apply_vitreus ;;
        *)           apply_dusky ;;
    esac
}

switch_to() { # asked for by name: say so when it cannot be done, and leave the running shell alone
    if ! shell_installed "$1"; then
        echo "[dusky_shell_switch] $1 is not installed." >&2
        notify "$1 is not installed" "See the porting guide" "dialog-error"
        exit 1
    fi
    apply "$1"
}

restore() { # after a login or a crash: any shell is better than none
    if ! shell_installed "$1"; then
        echo "[dusky_shell_switch] $1 is not installed: starting Dusky." >&2
        apply dusky
    else
        apply "$1"
    fi
}

saved_subshell() {
    local sub=""
    [[ -f "$SUBSHELL_FILE" ]] && sub="$(tr -d '[:space:]' < "$SUBSHELL_FILE")"
    printf '%s\n' "${sub:-$(get_active_shell)}"
}

case "$ACTION" in
    --dusky|dusky|--serpantinum|serpantinum|--inir|inir|--inir-iris|inir-iris|iris|--inir-ii|inir-ii|ii|--inir-waffle|inir-waffle|waffle|\
    --skwd-mini|skwd-mini|skwd|--vitreus|vitreus|--toggle|toggle|--autostart|autostart|--ensure-running|ensure-running) ;;
    *)
        echo "Usage: $(basename "$0") [--dusky|--serpantinum|--inir|--inir-iris|--inir-ii|--inir-waffle|--skwd-mini|--vitreus|--toggle|--autostart|--ensure-running|--status|--menu]"
        exit 1
        ;;
esac

# One switch at a time. A second one is dropped (shortcuts pressed twice), and says so with exit code 75.
if ! ln -s "$$" "$LOCK" 2>/dev/null; then
    holder="$(readlink "$LOCK" 2>/dev/null || true)"
    if [[ "$holder" =~ ^[0-9]+$ && "$(tr '\0' ' ' 2>/dev/null < "/proc/$holder/cmdline" || true)" == *dusky_shell_switch* ]]; then
        echo "[dusky_shell_switch] Another switch is running." >&2
        exit 75
    fi
    ln -sfn "$$" "$LOCK"
fi
trap 'rm -f "$LOCK" 2>/dev/null || true' EXIT
trap 'exit 130' INT TERM

# A shell that is stopped while it holds the screen lock leaves the session locked with nothing to type into.
# hyprlock is no part of any shell and survives a switch.
if [[ "$(timeout 2 hyprctl locked 2>/dev/null || true)" == "true" ]] && ! pidof hyprlock >/dev/null 2>&1; then
    if running "$SERPANTINUM_RE" || running "$INIR_RE" || running "$(program_re skwd-mini-lock)" || running "[p]leamar --scene ${VITREUS_DIR}/lockscreen/"; then
        echo "[dusky_shell_switch] The screen is locked by the running shell: unlock first." >&2
        exit 1
    fi
fi

case "$ACTION" in
    --dusky|dusky)                          switch_to dusky ;;
    --serpantinum|serpantinum)              switch_to serpantinum ;;
    --inir|inir|--inir-iris|inir-iris|iris) switch_to inir-iris ;;
    --inir-ii|inir-ii|ii)                   switch_to inir-ii ;;
    --inir-waffle|inir-waffle|waffle)       switch_to inir-waffle ;;
    --skwd-mini|skwd-mini|skwd)             switch_to skwd-mini ;;
    --vitreus|vitreus)                      switch_to vitreus ;;
    --toggle|toggle)
        # The next one that is installed
        ORDER=(dusky serpantinum inir skwd-mini vitreus)
        CURRENT="$(get_active_shell)"; START=0
        for i in "${!ORDER[@]}"; do [[ "${ORDER[$i]}" == "$CURRENT" ]] && START=$i; done
        for (( n = 1; n < ${#ORDER[@]}; n++ )); do
            NEXT="${ORDER[$(( (START + n) % ${#ORDER[@]} ))]}"
            shell_installed "$NEXT" && break
        done
        switch_to "$NEXT"
        ;;
    --autostart|autostart)
        restore "$(saved_subshell)"
        ;;
    --ensure-running|ensure-running)
        SUBSHELL="$(saved_subshell)"
        IS_RUNNING=false
        case "$SUBSHELL" in
            # Its daemon starts the shell again by itself.
            serpantinum) { running "$SERPANTINUM_RE" || running "$(script_re serpantinumd)"; } && IS_RUNNING=true ;;
            inir*)       running "$INIR_RE" && IS_RUNNING=true ;;
            skwd-mini)   { systemctl --user is-active --quiet skwd-mini.service || pgrep -x skwd-mini >/dev/null; } && IS_RUNNING=true ;;
            vitreus)
                if running "[v]itreus-keep ${VITREUS_DIR}/vitreus.plm"; then
                    IS_RUNNING=true
                    start_vitreus_missing       # a missing lock scene would be noticed too late
                fi
                ;;
            *)           pgrep -x waybar >/dev/null 2>&1 && IS_RUNNING=true ;;
        esac
        if [[ "$IS_RUNNING" == false ]]; then
            echo "[dusky_shell_switch] Active shell ($SUBSHELL) is not running. Respawning..."
            restore "$SUBSHELL"
        fi
        ;;
esac
