#!/usr/bin/env bash
ACTIVE_SHELL="$(cat "$HOME/.local/state/dusky/active_shell" 2>/dev/null || echo "dusky")"

case "$ACTIVE_SHELL" in
    skwd-mini)
        exec "$HOME/.local/bin/skwd-mini" --panel --bar-socket "${XDG_RUNTIME_DIR:-/run/user/$UID}/skwd-mini-bar/control.sock"
        ;;
    serpantinum)
        exec bash "$HOME/.config/quickshell/scripts/qs_manager.sh" toggle syspanel
        ;;
    inir*)
        SUBSHELL="$(cat "$HOME/.local/state/dusky/active_subshell" 2>/dev/null || echo "")"
        if [[ "$SUBSHELL" == "inir-waffle" ]]; then
            exec inir wactionCenter toggle
        else
            exec inir controlPanel toggle
        fi
        ;;
    vitreus)
        exec "$HOME/.local/bin/pleamar" --say vitreus "emit ov_toggle"
        ;;
    *)
        # Dusky Center replaced the old control center, which was started over D-Bus.
        if command -v dusky_center >/dev/null 2>&1 || [[ -x "$HOME/.local/bin/dusky_center" ]]; then
            exec dusky-run "$(command -v dusky_center || echo "$HOME/.local/bin/dusky_center")"
        fi
        exec gdbus call --session --dest com.github.dusky.controlcenter --object-path /com/github/dusky/controlcenter --method org.freedesktop.Application.Activate "{}"
        ;;
esac
