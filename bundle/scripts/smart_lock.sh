#!/usr/bin/env bash
ACTIVE_SHELL="$(cat "$HOME/.local/state/dusky/active_shell" 2>/dev/null || echo "dusky")"

case "$ACTIVE_SHELL" in
    serpantinum)
        exec bash "$HOME/.config/quickshell/scripts/lock.sh" "$@"
        ;;
    inir*)
        exec inir lock activate
        ;;
    skwd-mini)
        pgrep -x skwd-mini-lock >/dev/null 2>&1 && exit 0
        exec "$HOME/.local/bin/skwd-mini-lock" "$@"
        ;;
    vitreus)
        PLEAMAR="$HOME/.local/bin/pleamar"
        timeout 3 "$PLEAMAR" --say lockscreen "fact locked true" >/dev/null 2>&1
        [[ "$(timeout 3 "$PLEAMAR" --say lockscreen "get locked" 2>/dev/null)" == "true" ]] && exit 0
        # Its lock scene does not answer: never leave the session open.
        pidof hyprlock >/dev/null 2>&1 && exit 0
        exec hyprlock "$@"
        ;;
    *)
        # Dusky native hyprlock
        if [ -f "$HOME/user_scripts/hyprlock/lock.sh" ]; then
            exec bash "$HOME/user_scripts/hyprlock/lock.sh" "$@"
        fi
        pidof hyprlock >/dev/null 2>&1 && exit 0
        WALLPAPER=$(awww query 2>/dev/null | grep -oP 'image: \K.*' | head -1)
        [ -n "$WALLPAPER" ] && cp "$WALLPAPER" "$HOME/.cache/current_wallpaper" 2>/dev/null || true
        exec hyprlock "$@"
        ;;
esac
