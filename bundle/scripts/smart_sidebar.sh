#!/usr/bin/env bash
ACTIVE_SHELL="$(cat "$HOME/.local/state/dusky/active_shell" 2>/dev/null || echo "dusky")"

case "$ACTIVE_SHELL" in
    serpantinum)
        exec quickshell -p "$HOME/.config/quickshell/Shell.qml" ipc call floating toggle
        ;;
    inir*)
        # Waffle has no right sidebar: its notification center with the calendar is what Win+N opens on Windows.
        if [[ "$(cat "$HOME/.local/state/dusky/active_subshell" 2>/dev/null)" == "inir-waffle" ]]; then
            exec inir wnotificationCenter toggle
        fi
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
        # With a Lua config hyprctl takes Lua; older versions take the plain form.
        hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset" })' 2>/dev/null | grep -qx ok \
            || exec hyprctl dispatch fullscreen 0
        ;;
esac
