#!/usr/bin/env bash
ACTIVE_SHELL="$(cat "$HOME/.local/state/dusky/active_shell" 2>/dev/null || echo "dusky")"

case "$ACTIVE_SHELL" in
    serpantinum)
        exec quickshell -p "$HOME/.config/quickshell/Shell.qml" ipc call floating toggle
        ;;
    inir*)
        exec inir sidebarRight toggle
        ;;
    skwd-mini)
        exec "$HOME/.local/bin/skwd-mini" --socket "${XDG_RUNTIME_DIR:-/run/user/$UID}/skwd-mini-bar/control.sock" --send '{"popup":"power"}'
        ;;
    vitreus)
        exec "$HOME/.local/bin/pleamar" --say vitreus "emit desk_toggle"
        ;;
    *)
        # Dusky native: leave fullscreen
        exec hyprctl dispatch fullscreen 0
        ;;
esac
