#!/usr/bin/env bash
# ==============================================================================
# Dusky Universal Two-Way Wallpaper Synchronizer
# Works across Dusky native, Serpantinum, and iNiR (Iris, Material II, Waffle)
# ==============================================================================

set -euo pipefail

WP_PATH="${1:-}"
# true while skwd-wall is playing a video or a Wallpaper Engine scene: WP_PATH is then only its still, for the palette
LIVE_WALLPAPER=false

# If no path provided, detect current wallpaper from system state
if [[ -z "$WP_PATH" ]]; then
    # 1. Check running skwd-wall-still instance
    CURRENT_RUNNING="$(ps aux 2>/dev/null | grep "[s]kwd-wall-still" | grep -oP '/home/[^ "]+' | head -n 1 || true)"
    if [[ -n "$CURRENT_RUNNING" && -f "$CURRENT_RUNNING" ]]; then
        WP_PATH="$CURRENT_RUNNING"
    fi

    # 2. Ask skwd-wall what it shows. awww knows nothing of a video or a scene: its answer is the last picture it was
    #    given, and starting skwd-wall-still on that one would cover the wallpaper that is playing.
    if [[ -z "$WP_PATH" ]] && command -v skwd-helm >/dev/null 2>&1; then
        # Right after login skwd-walld has not restored the wallpaper yet: wait for it instead of guessing an old one.
        SKWD_DEADLINE=$(( SECONDS + 20 ))
        while :; do
            SKWD_CURRENT="$(timeout 3 skwd-helm current --json 2>/dev/null || true)"
            SKWD_TYPE="$(jq -r '.outputs[0].type // empty' <<<"$SKWD_CURRENT" 2>/dev/null || true)"
            [[ -n "$SKWD_TYPE" ]] && break
            (( SECONDS < SKWD_DEADLINE )) && systemctl --user is-active --quiet skwd-walld.service || break
            sleep 0.5
        done
        if [[ "$SKWD_TYPE" == "static" ]]; then
            WP_PATH="$(jq -r '.outputs[0].path // empty' <<<"$SKWD_CURRENT" 2>/dev/null || true)"
        elif [[ -n "$SKWD_TYPE" ]]; then
            WP_PATH="$(jq -r '.thumb // empty' "$HOME/.cache/skwd-wall-v2/last-wallpaper.json" 2>/dev/null || true)"
            [[ -f "$WP_PATH" ]] && LIVE_WALLPAPER=true || WP_PATH=""
        fi
    fi

    # 3. Check awww query if active
    if [[ -z "$WP_PATH" && $(command -v awww 2>/dev/null) ]]; then
        WP_PATH="$(awww query 2>/dev/null | grep -oP 'image: \K.*' | head -n 1 || true)"
    fi

    # 4. Check current_wallpaper cache
    if [[ -z "$WP_PATH" || ! -f "$WP_PATH" ]]; then
        if [[ -f "$HOME/.cache/current_wallpaper" ]]; then
            CACHED="$(head -n 1 "$HOME/.cache/current_wallpaper" 2>/dev/null | tr -d '[:space:]')"
            [[ -n "$CACHED" && -f "$CACHED" ]] && WP_PATH="$CACHED"
        fi
    fi

    # 5. Check skwd-wall-v2 config lastAppliedKey
    if [[ -z "$WP_PATH" || ! -f "$WP_PATH" ]]; then
        SKWD_KEY="$(python3 -c "import json; print(json.load(open('$HOME/.config/skwd-wall-v2/config.json')).get('components',{}).get('wallpaperSelector',{}).get('lastAppliedKey',''))" 2>/dev/null || true)"
        if [[ "$SKWD_KEY" == static:* ]]; then
            FNAME="${SKWD_KEY#static:}"
            if [[ -f "$HOME/Pictures/Wallpapers/$FNAME" ]]; then
                WP_PATH="$HOME/Pictures/Wallpapers/$FNAME"
            fi
        fi
    fi

    # 6. Check Dusky dark_wal fallback
    if [[ -z "$WP_PATH" || ! -f "$WP_PATH" ]]; then
        if [[ -f "$HOME/.config/dusky/settings/dusky_theme/dark_wal" ]]; then
            WP_PATH="$(head -n 1 "$HOME/.config/dusky/settings/dusky_theme/dark_wal" 2>/dev/null | tr -d '[:space:]')"
        fi
    fi
fi

if [[ -z "$WP_PATH" || ! -f "$WP_PATH" ]]; then
    echo "Usage: $0 /path/to/wallpaper.png" >&2
    exit 1
fi

# 1. Apply wallpaper via skwd-wall-still if available (only if not already running with this image)
if [[ "$LIVE_WALLPAPER" == false ]] && command -v skwd-wall-still >/dev/null 2>&1; then
    ALREADY_DISPLAYING="$(ps aux 2>/dev/null | grep "[s]kwd-wall-still" | grep -F "$WP_PATH" | head -n 1 || true)"
    if [[ -z "$ALREADY_DISPLAYING" ]]; then
        MONITOR="$(hyprctl monitors -j 2>/dev/null | jq -r '.[0].name // empty' 2>/dev/null || echo "eDP-1")"
        [[ -z "$MONITOR" ]] && MONITOR="eDP-1"
        skwd-wall-still "$MONITOR" "$WP_PATH" --fill-mode fill --persist >/dev/null 2>&1 &
    fi
fi

# 2. Update skwd-wall-v2 config
if [[ "$LIVE_WALLPAPER" == false && -f "$HOME/.config/skwd-wall-v2/config.json" ]]; then
    python3 -c "
import json
path = '$HOME/.config/skwd-wall-v2/config.json'
try:
    with open(path, 'r') as f:
        d = json.load(f)
    fname = '$(basename "$WP_PATH")'
    d.setdefault('components', {}).setdefault('wallpaperSelector', {})['lastAppliedKey'] = f'static:{fname}'
    with open(path, 'w') as f:
        json.dump(d, f, indent=2)
except Exception:
    pass
" 2>/dev/null || true
fi

# 3. Update Dusky state files
mkdir -p "$HOME/.config/dusky/settings/dusky_theme"
printf '%s\n' "$WP_PATH" > "$HOME/.config/dusky/settings/dusky_theme/dark_wal"
printf '%s %s\n' "$WP_PATH" "$WP_PATH" > "$HOME/.config/dusky/settings/dusky_theme/current_image"

# 4. Update Serpantinum state
mkdir -p "$HOME/.local/state/serpantinum"
printf '%s\n' "$WP_PATH" > "$HOME/.local/state/serpantinum/current_wallpaper"

# Update wallpaper cache files for Serpantinum, Dusky lockscreen, and blur engines
mkdir -p "$HOME/.cache/serpantinum/wallpaper"
cp -f "$WP_PATH" "$HOME/.cache/current_wallpaper" 2>/dev/null || true
cp -f "$WP_PATH" "$HOME/.cache/serpantinum/wallpaper/current_wallpaper.png" 2>/dev/null || true
if command -v hyprctl >/dev/null 2>&1; then
    for m in $(hyprctl monitors -j 2>/dev/null | jq -r '.[].name // empty' 2>/dev/null || echo "eDP-1"); do
        cp -f "$WP_PATH" "$HOME/.cache/serpantinum/wallpaper/current_wallpaper_${m}.png" 2>/dev/null || true
    done
else
    cp -f "$WP_PATH" "$HOME/.cache/serpantinum/wallpaper/current_wallpaper_eDP-1.png" 2>/dev/null || true
fi

if [[ -f "$HOME/.config/serpantinum/settings.json" ]]; then
    python3 -c "
import json
path = '$HOME/.config/serpantinum/settings.json'
try:
    with open(path, 'r') as f:
        d = json.load(f)
    d['wallpaper'] = '$WP_PATH'
    with open(path, 'w') as f:
        json.dump(d, f, indent=2)
except Exception:
    pass
" 2>/dev/null || true
fi

# 5. Update iNiR config & state
mkdir -p "$HOME/.local/state/quickshell/user/generated/wallpaper"
printf '%s\n' "$WP_PATH" > "$HOME/.local/state/quickshell/user/generated/wallpaper/path.txt"
if [[ -f "$HOME/.config/inir/config.json" ]]; then
    python3 -c "
import json
path = '$HOME/.config/inir/config.json'
try:
    with open(path, 'r') as f:
        d = json.load(f)
    d.setdefault('background', {})['wallpaperPath'] = '$WP_PATH'
    with open(path, 'w') as f:
        json.dump(d, f, indent=4)
except Exception:
    pass
" 2>/dev/null || true
fi

# 6. Run Matugen to re-generate theme palettes for all shells & apps
if [[ "$LIVE_WALLPAPER" == true ]]; then
    # skwd-wall runs matugen itself, with the scheme chosen in its settings
    skwd-helm retheme >/dev/null 2>&1 || true
elif command -v matugen >/dev/null 2>&1; then
    matugen --source-color-index=0 --mode=dark image "$WP_PATH" >/dev/null 2>&1 || true
fi

echo "[sync_wallpaper] Synchronized successfully with: $WP_PATH"
