#!/usr/bin/env bash
ACTIVE_SHELL="$(cat "$HOME/.local/state/dusky/active_shell" 2>/dev/null || echo "dusky")"

case "$ACTIVE_SHELL" in
    skwd-mini)
        if systemctl --user is-active --quiet skwd-mini.service 2>/dev/null; then
            exec systemctl --user stop skwd-mini.service
        else
            exec systemctl --user start skwd-mini.service
        fi
        ;;
    serpantinum)
        if pgrep -f "[q]uickshell.*[sS]hell\.qml" >/dev/null 2>&1; then
            exec bash "$HOME/.config/quickshell/scripts/qs_manager.sh" stop
        else
            exec setsid nohup serpantinumd start </dev/null >/dev/null 2>&1 &
        fi
        ;;
    inir*)
        exec inir bar toggle
        ;;
    *)
        exec "$HOME/user_scripts/waybar/waybar_toggle.sh" "$@"
        ;;
esac
