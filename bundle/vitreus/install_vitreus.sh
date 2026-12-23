#!/usr/bin/env bash
# ==============================================================================
# install_vitreus.sh - puts Vitreus (and pleamar, the runtime it is written for) beside Dusky
# ==============================================================================
# Used instead of Vitreus's own install.sh, which would also edit hyprland.lua, hypridle.conf, SDDM, the terminal, the
# rc files and the mime defaults. No sudo, no keybinds, no autostart lines: Dusky starts, stops and binds everything.
# Both sources are pinned; to update, change the pins, run it again and test.
#
#   install_vitreus.sh             install or update
#   install_vitreus.sh --rebuild   build pleamar again even if the pinned version is installed
#   install_vitreus.sh --remove    take the shell, its helpers and the runtime away (settings are kept)
set -euo pipefail

VITREUS_REPO="https://github.com/natepayn3/Vitreus.git"
VITREUS_REV="3abe9fe"
PLEAMAR_REPO="https://github.com/k4ditano/pleamar.git"
PLEAMAR_REV="1214261"
PLEAMAR_VERSION="0.8.16"

HERE="$(dirname "$(readlink -f "$0")")"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}"
BUILD="${VITREUS_BUILD_DIR:-$CACHE/dusky-vitreus-build}"
DEST="$CONF/pleamar/shells/vitreus"
STATE="$DATA/pleamar/vitreus"
BIN="$HOME/.local/bin"
BACKUPS="$CONF/dusky_multishell_backups"

say()  { printf '\033[0;34m[vitreus]\033[0m %s\n' "$*"; }
fail() { printf '\033[0;31m[vitreus]\033[0m %s\n' "$*" >&2; exit 1; }

if pgrep -f "[p]leamar --scene $DEST/" >/dev/null 2>&1; then
    fail "Vitreus is running: switch to another shell first (dusky_shell_switch.sh --dusky)"
fi

# Only links that point into the shell's own folder are ours.
remove_links() {
    local l
    for l in "$BIN"/vitreus-* "$BIN"/vitfetch; do
        [[ -L "$l" && "$(readlink "$l")" == "$DEST"/* ]] && rm -f "$l"
    done
    return 0
}

if [[ "${1:-}" == "--remove" ]]; then
    remove_links
    if [[ -d "$DEST" ]]; then
        mkdir -p "$BACKUPS"
        mv "$DEST" "$BACKUPS/vitreus_removed_$(date +%Y%m%d_%H%M%S)"
    fi
    rm -f "$BIN/pleamar"
    say "removed (the shell's folder is in $BACKUPS, its settings in $STATE)"
    exit 0
fi

# ── 1. what it needs ──────────────────────────────────────────────────────────
missing=()
for c in git cargo rustc gcc wayland-scanner pkg-config jq curl python3 magick socat awww matugen skwd-helm skwd-wall-v2; do
    command -v "$c" >/dev/null 2>&1 || missing+=("$c")
done
(( ${#missing[@]} == 0 )) || fail "missing commands: ${missing[*]} (see vitreus/00_PREREQUISITES_AND_DEPENDENCIES.md)"
for c in cava playerctl cliphist brightnessctl nmcli bluetoothctl hypridle hyprsunset wf-recorder tesseract; do
    command -v "$c" >/dev/null 2>&1 || say "optional: $c is not installed, its feature stays off"
done

# ── 2. the sources, at their pins ─────────────────────────────────────────────
fetch() { # repo rev folder
    if [[ ! -d "$3/.git" ]]; then git clone --quiet "$1" "$3"; fi
    git -C "$3" cat-file -e "$2^{commit}" 2>/dev/null || git -C "$3" fetch --quiet origin
    git -C "$3" checkout --quiet --detach "$2"
}
mkdir -p "$BUILD" "$BIN"
say "fetching Vitreus $VITREUS_REV"
fetch "$VITREUS_REPO" "$VITREUS_REV" "$BUILD/vitreus"

# ── 3. pleamar ────────────────────────────────────────────────────────────────
have="$("$BIN/pleamar" --version 2>/dev/null | awk '{print $2}' || true)"
if [[ "$have" != "$PLEAMAR_VERSION" || "${1:-}" == "--rebuild" ]]; then
    say "building pleamar $PLEAMAR_VERSION (a few minutes)"
    fetch "$PLEAMAR_REPO" "$PLEAMAR_REV" "$BUILD/pleamar"
    (cd "$BUILD/pleamar" && CARGO_TARGET_DIR="$BUILD/target-pleamar" nice cargo build --release --locked)
    install -m 755 "$BUILD/target-pleamar/release/pleamar" "$BIN/pleamar"
fi

# ── 4. a patched copy, checked before it goes live ────────────────────────────
STAGE="$BUILD/stage"
rm -rf "$STAGE"; mkdir -p "$STAGE"
git -C "$BUILD/vitreus" archive "$VITREUS_REV" | tar -x -C "$STAGE"
python3 -I "$HERE/dusky_patches.py" "$STAGE"
cp -r "$HERE/dusky-bin" "$STAGE/dusky-bin"
chmod +x "$STAGE"/dusky-bin/*
for pal in palette wm-palette; do
    if [[ -f "$DEST/$pal.plm" ]]; then cp "$DEST/$pal.plm" "$STAGE/$pal.plm"
    else cp "$STAGE/$pal.default.plm" "$STAGE/$pal.plm"; fi
done

say "building the helpers"
rustc -O --edition 2021 -o "$STAGE/bin/vitreus-watch" "$STAGE/bin/vitreus-watch.rs"
CARGO_TARGET_DIR="$BUILD/target-wallscan" cargo build --quiet --release --locked --manifest-path "$STAGE/bin/vitreus-wallscan/Cargo.toml"
mv "$STAGE/bin/vitreus-wallscan" "$STAGE/bin/vitreus-wallscan.src"
install -m 755 "$BUILD/target-wallscan/release/vitreus-wallscan" "$STAGE/bin/vitreus-wallscan"
proto=/usr/share/wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml
wayland-scanner client-header "$proto" "$BUILD/idle-inhibit.h"
wayland-scanner private-code "$proto" "$BUILD/idle-inhibit.c"
# shellcheck disable=SC2046
gcc -O2 -I"$BUILD" -o "$STAGE/bin/vitreus-inhibit" "$STAGE/bin/vitreus-inhibit.c" "$BUILD/idle-inhibit.c" $(pkg-config --cflags --libs wayland-client)

say "checking the scenes"
for scene in vitreus.plm lockscreen/lockscreen.plm wptrans/wptrans.plm desktopclock/desktopclock.plm desktopsysmon/desktopsysmon.plm; do
    "$BIN/pleamar" --check "$STAGE/$scene" >"$BUILD/check.log" 2>&1 || { cat "$BUILD/check.log" >&2; fail "$scene does not load, nothing was installed"; }
done

# ── 5. in place, a physical copy (the one before is kept) ─────────────────────
mkdir -p "$(dirname "$DEST")" "$BACKUPS"
[[ -d "$DEST" ]] && mv "$DEST" "$BACKUPS/vitreus_$(date +%Y%m%d_%H%M%S)"
cp -r "$STAGE" "$DEST"

remove_links
for f in "$DEST"/bin/vitreus-* "$DEST/bin/vitfetch"; do
    [[ -f "$f" && -x "$f" ]] || continue
    l="$BIN/$(basename "$f")"
    [[ -e "$l" ]] && { say "left alone: $l is not ours"; continue; }
    ln -s "$f" "$l"
done

# ── 6. first-start settings that belong to a guest (never over existing ones) ─
mkdir -p "$STATE/logs" "$CACHE/dusky-vitreus" "$CACHE/pleamar/vitreus"
seed() { [[ -e "$STATE/$1" ]] || printf '%s\n' "$2" > "$STATE/$1"; }
seed tour.json          '{"pending": false}'
seed gtk-skin.json      '{"on": false}'
seed count-updates.json '{"on": false}'
seed iris.json          '{"enabled": true, "intensity": "medium", "ground": "tinted", "keep": true}'   # medium: matugen's accent as it is

# ── 7. the themes' typefaces (Google Fonts, OFL) ──────────────────────────────
gf="https://github.com/google/fonts/raw/main/ofl"
font() { # fontconfig name, folder, then the files under $gf
    local name="$1" dir="$DATA/fonts/$2" f; shift 2
    [[ -n "$(fc-list "$name" family)" ]] && return 0
    mkdir -p "$dir"
    for f in "$@"; do
        curl -fsSL -m 120 "$gf/$f" -o "$dir/$(basename "$f" | sed 's/%5B/[/;s/%5D/]/')" || say "could not download $f"
    done
}
font "Space Grotesk"   SpaceGrotesk  "spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf" spacegrotesk/OFL.txt
font "Space Mono"      SpaceMono     spacemono/SpaceMono-Regular.ttf spacemono/SpaceMono-Bold.ttf spacemono/OFL.txt
font "Audiowide"       Audiowide     audiowide/Audiowide-Regular.ttf audiowide/OFL.txt
font "Mochiy Pop One"  MochiyPopOne  mochiypopone/MochiyPopOne-Regular.ttf mochiypopone/OFL.txt
font "Orbitron"        Orbitron      "orbitron/Orbitron%5Bwght%5D.ttf" orbitron/OFL.txt
font "Zen Kurenaido"   ZenKurenaido  zenkurenaido/ZenKurenaido-Regular.ttf zenkurenaido/OFL.txt
font "Titan One"       TitanOne      titanone/TitanOne-Regular.ttf titanone/OFL.txt
font "Fuzzy Bubbles"   FuzzyBubbles  fuzzybubbles/FuzzyBubbles-Regular.ttf fuzzybubbles/FuzzyBubbles-Bold.ttf fuzzybubbles/OFL.txt
font "Kalam"           Kalam         kalam/Kalam-Light.ttf kalam/Kalam-Regular.ttf kalam/Kalam-Bold.ttf kalam/OFL.txt
fc-cache "$DATA/fonts" >/dev/null 2>&1 || true

say "installed in $DEST. Now: safe_config_merger.py --merge, then dusky_shell_switch.sh --vitreus"
