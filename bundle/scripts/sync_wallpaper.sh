#!/usr/bin/env bash
# ==============================================================================
# Dusky Universal Two-Way Wallpaper Synchronizer
# Works across Dusky native, Serpantinum, and iNiR (Iris, Material II, Waffle)
# ==============================================================================

set -euo pipefail

WP_PATH="${1:-}"

# One at a time: switching twice in a row starts two of these, and both write the same files.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/dusky_sync_wallpaper.lock"
flock -w 30 9 || exit 0

# Sets one value in a JSON settings file, in one step and only if it differs. The shells watch these files: one that
# reads a half written file falls back to its defaults and saves those over the user's settings.
set_json() { # file value key...
    [[ -f "$1" ]] || return 0
    python3 - "$@" <<'PY' 2>/dev/null || true
import json, os, shutil, sys, tempfile
path, value, keys = os.path.realpath(sys.argv[1]), sys.argv[2], sys.argv[3:]
with open(path, encoding="utf-8") as f:
    text = f.read()
data = node = json.loads(text)
for key in keys[:-1]:
    node = node.setdefault(key, {})
if node.get(keys[-1]) == value:
    sys.exit()
node[keys[-1]] = value
indent = next((len(l) - len(l.lstrip(" ")) for l in text.splitlines()[1:] if l.startswith(" ")), 2)
fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".dusky-")
try:
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=indent, ensure_ascii=False)
        f.write("\n" if text.endswith("\n") else "")
    shutil.copymode(path, tmp)
    os.replace(tmp, path)
except BaseException:
    os.unlink(tmp)
    raise
PY
}

# The picture a running skwd-wall-still shows. Its arguments are read one by one: file names may contain spaces.
still_shows() {
    local pid arg
    local -a args
    for pid in $(pgrep -u "$UID" -f '^([^ ]*/)?skwd-wall-still ' || true); do
        mapfile -d '' -t args < "/proc/$pid/cmdline" 2>/dev/null || continue
        for arg in "${args[@]:1}"; do
            [[ "$arg" == /* && -f "$arg" ]] && { printf '%s\n' "$arg"; return 0; }
        done
    done
    return 0
}

first_line() { [[ -f "$1" ]] || return 0; IFS= read -r REPLY < "$1" || true; printf '%s\n' "${REPLY%$'\r'}"; }
# true while skwd-wall is playing a video or a Wallpaper Engine scene: WP_PATH is then only its still, for the palette
LIVE_WALLPAPER=false

# If no path provided, detect current wallpaper from system state
if [[ -z "$WP_PATH" ]]; then
    # 1. Check running skwd-wall-still instance
    CURRENT_RUNNING="$(still_shows)"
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

    # 4. Check skwd-wall-v2 config lastAppliedKey
    if [[ -z "$WP_PATH" || ! -f "$WP_PATH" ]]; then
        SKWD_KEY="$(python3 -c "import json; print(json.load(open('$HOME/.config/skwd-wall-v2/config.json')).get('components',{}).get('wallpaperSelector',{}).get('lastAppliedKey',''))" 2>/dev/null || true)"
        if [[ "$SKWD_KEY" == static:* ]]; then
            FNAME="${SKWD_KEY#static:}"
            if [[ -f "$HOME/Pictures/Wallpapers/$FNAME" ]]; then
                WP_PATH="$HOME/Pictures/Wallpapers/$FNAME"
            fi
        fi
    fi

    # 5. Check Dusky dark_wal fallback
    if [[ -z "$WP_PATH" || ! -f "$WP_PATH" ]]; then
        if [[ -f "$HOME/.config/dusky/settings/dusky_theme/dark_wal" ]]; then
            WP_PATH="$(first_line "$HOME/.config/dusky/settings/dusky_theme/dark_wal")"
        fi
    fi
fi

if [[ -z "$WP_PATH" || ! -f "$WP_PATH" ]]; then
    echo "Usage: $0 /path/to/wallpaper.png" >&2
    exit 1
fi

# 1. Apply wallpaper via skwd-wall-still if available (only if not already running with this image)
if [[ "$LIVE_WALLPAPER" == false ]] && command -v skwd-wall-still >/dev/null 2>&1; then
    if [[ "$(still_shows)" != "$WP_PATH" ]]; then
        MONITOR="$(hyprctl monitors -j 2>/dev/null | jq -r '.[0].name // empty' 2>/dev/null || echo "eDP-1")"
        [[ -z "$MONITOR" ]] && MONITOR="eDP-1"
        skwd-wall-still "$MONITOR" "$WP_PATH" --fill-mode fill --persist 9>&- </dev/null >/dev/null 2>&1 &
    fi
fi

# 2. Update skwd-wall-v2 config
if [[ "$LIVE_WALLPAPER" == false ]]; then
    set_json "$HOME/.config/skwd-wall-v2/config.json" "static:$(basename "$WP_PATH")" components wallpaperSelector lastAppliedKey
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

set_json "$HOME/.config/serpantinum/settings.json" "$WP_PATH" wallpaper

# 5. Update iNiR config & state
mkdir -p "$HOME/.local/state/quickshell/user/generated/wallpaper"
printf '%s\n' "$WP_PATH" > "$HOME/.local/state/quickshell/user/generated/wallpaper/path.txt"
set_json "$HOME/.config/inir/config.json" "$WP_PATH" background wallpaperPath

# 6. Run Matugen to re-generate theme palettes for all shells & apps
if [[ "$LIVE_WALLPAPER" == true ]]; then
    # skwd-wall runs matugen itself, with the scheme chosen in its settings
    skwd-helm retheme 9>&- >/dev/null 2>&1 || true
elif command -v matugen >/dev/null 2>&1; then
    matugen --source-color-index=0 --mode=dark image "$WP_PATH" 9>&- >/dev/null 2>&1 || true
fi

echo "[sync_wallpaper] Synchronized successfully with: $WP_PATH"
