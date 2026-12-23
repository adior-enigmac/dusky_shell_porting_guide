#!/usr/bin/env bash
ACTIVE_SHELL="$(cat "$HOME/.local/state/dusky/active_shell" 2>/dev/null || echo "dusky")"

case "$ACTIVE_SHELL" in
    serpantinum)
        exec bash "$HOME/.config/quickshell/scripts/qs_manager.sh" toggle clipboard
        ;;
    inir*)
        exec inir clipboard toggle
        ;;
    vitreus)
        # Its launcher is the clipboard once the search starts with ^ (hint 3). It empties the field as it opens, so wait for it.
        if [[ "$("$HOME/.local/bin/pleamar" --say vitreus "get panel" 2>/dev/null)" == "launch" ]]; then
            exec "$HOME/.local/bin/pleamar" --say vitreus "emit launch_toggle"
        fi
        exec "$HOME/.local/bin/pleamar" --say vitreus "emit launch_toggle" "wait panel == launch 2s" "emit launch_hint 3"
        ;;
    *)
        STATE_FILE="$HOME/.config/dusky/settings/clipboard_state"
        USE_TERMINAL=1
        if [[ -f "$STATE_FILE" ]]; then
            if grep -q "False" "$STATE_FILE"; then
                USE_TERMINAL=0
            fi
        fi
        if (( USE_TERMINAL )); then
            pkill -15 -f '^foot.*terminal_clipboard' 2>/dev/null && exit 0
            exec foot --app-id=terminal_clipboard.sh "$HOME/user_scripts/clipboard/terminal_clipboard.sh"
        else
            pkill -x rofi 2>/dev/null || true
            exec rofi -modi "clipboard:$HOME/user_scripts/rofi/rofi_clipboard.sh" -show clipboard
        fi
        ;;
esac
