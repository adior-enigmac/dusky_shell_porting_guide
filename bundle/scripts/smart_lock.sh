#!/usr/bin/env bash
# Locks with the active shell's own lock screen. If that does not lock the session (the shell crashed, hangs or is not
# installed any more), hyprlock does: this script is also what locks before sleep.
ACTIVE_SHELL="$(cat "$HOME/.local/state/dusky/active_shell" 2>/dev/null || echo "dusky")"
export PATH="$HOME/.local/bin:$PATH"

is_locked() { [[ "$(timeout 2 hyprctl locked 2>/dev/null)" == "true" ]]; }

wait_locked() { # seconds
    local i
    for (( i = 0; i < $1 * 10; i++ )); do
        is_locked && return 0
        sleep 0.1
    done
    return 1
}

fallback() {
    pidof hyprlock >/dev/null 2>&1 && exit 0
    if [[ -f "$HOME/user_scripts/hyprlock/lock.sh" ]]; then
        exec bash "$HOME/user_scripts/hyprlock/lock.sh"
    fi
    exec hyprlock
}

pidof hyprlock >/dev/null 2>&1 && exit 0

case "$ACTIVE_SHELL" in
    serpantinum)
        timeout 4 bash "$HOME/.config/quickshell/scripts/lock.sh" "$@" >/dev/null 2>&1 && wait_locked 3 && exit 0
        fallback
        ;;
    inir*)
        # Called without a running shell, inir would start one and lose the request.
        pgrep -u "$UID" -f '^([^ ]*/)?inir-shell ' >/dev/null 2>&1 || fallback
        timeout 4 inir lock activate >/dev/null 2>&1 && wait_locked 3 && exit 0
        fallback
        ;;
    skwd-mini)
        pgrep -u "$UID" -x skwd-mini-lock >/dev/null 2>&1 && is_locked && exit 0
        [[ -x "$HOME/.local/bin/skwd-mini-lock" ]] || fallback
        setsid "$HOME/.local/bin/skwd-mini-lock" "$@" </dev/null >/dev/null 2>&1 &
        wait_locked 4 && exit 0
        fallback
        ;;
    vitreus)
        PLEAMAR="$HOME/.local/bin/pleamar"
        timeout 3 "$PLEAMAR" --say lockscreen "fact locked true" >/dev/null 2>&1
        [[ "$(timeout 3 "$PLEAMAR" --say lockscreen "get locked" 2>/dev/null)" == "true" ]] && wait_locked 3 && exit 0
        fallback
        ;;
    *)
        # Dusky native hyprlock
        if [ -f "$HOME/user_scripts/hyprlock/lock.sh" ]; then
            exec bash "$HOME/user_scripts/hyprlock/lock.sh" "$@"
        fi
        WALLPAPER=$(awww query 2>/dev/null | grep -oP 'image: \K.*' | head -1)
        [ -n "$WALLPAPER" ] && cp "$WALLPAPER" "$HOME/.cache/current_wallpaper" 2>/dev/null || true
        exec hyprlock "$@"
        ;;
esac
