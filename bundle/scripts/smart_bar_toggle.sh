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
        if pgrep -f '^([^ ]*/)?(quickshell|qs) .*quickshell/[sS]hell\.qml' >/dev/null 2>&1; then
            # Its own auto-hide: "stop" is gone since 2.7, and the whole shell would go with the bar.
            exec bash "$HOME/.config/quickshell/scripts/qs_manager.sh" bar autohide
        else
            exec setsid nohup serpantinumd start </dev/null >/dev/null 2>&1 &
        fi
        ;;
    inir*)
        exec inir bar toggle
        ;;
    vitreus)
        VITREUS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/pleamar/shells/vitreus"
        if pgrep -f "[v]itreus-keep $VITREUS_DIR/vitreus.plm" >/dev/null 2>&1; then
            # Its own auto-hide: with the shell stopped, notifications and the launcher would be gone too.
            exec "$HOME/.local/bin/pleamar" --say vitreus "emit bar_ah_toggle"
        else
            exec setsid nohup "$VITREUS_DIR/bin/vitreus-keep" "$VITREUS_DIR/vitreus.plm" \
                "${XDG_DATA_HOME:-$HOME/.local/share}/pleamar/vitreus/vitreus.log" </dev/null >/dev/null 2>&1 &
        fi
        ;;
    *)
        exec "$HOME/user_scripts/waybar/waybar_toggle.sh" "$@"
        ;;
esac
