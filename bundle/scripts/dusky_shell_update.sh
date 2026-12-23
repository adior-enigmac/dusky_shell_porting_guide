#!/usr/bin/env bash
# ==============================================================================
# dusky_shell_update.sh - updates Serpantinum and iNiR without losing Dusky's patches
# ==============================================================================
# For each shell it keeps a private git repository with two branches: `upstream` (untouched releases, laid out as they
# are on disk) and `dusky` (your live files). An update is a three-way merge of the two, done outside the live folders.
# Only a clean, checked result is copied into place, after a backup. If the shell then does not start, everything goes
# back. A conflict stops before anything live is touched.
#
#   dusky_shell_update.sh --check [serpantinum|inir]      what is installed, what is new, which files are patched
#   dusky_shell_update.sh serpantinum|inir|all [options]  update
#       --dry-run     merge and show the result, change nothing live
#       --to REF      a tag or commit instead of the newest upstream (one shell only)
#       --yes         do not ask before going live
#       --no-test     do not start the shell afterwards
#   dusky_shell_update.sh --continue SHELL [--yes] [--no-test]   go on after you resolved a conflict
#   dusky_shell_update.sh --abort SHELL       forget an unfinished merge
#   dusky_shell_update.sh --rollback SHELL    back to the version before the last update
#   dusky_shell_update.sh --patches SHELL     Dusky's patches as one diff
#
# Vitreus is updated with bundle/vitreus/install_vitreus.sh from the porting guide.
set -euo pipefail
OWN_LC_ALL="${LC_ALL-}"
export LC_ALL=C.UTF-8 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
RUN="${XDG_RUNTIME_DIR:-/run/user/$UID}"
QS="$CONF/quickshell"
BIN="$HOME/.local/bin"
INIR_DATA="$DATA/inir"
INIR_HUB="https://inir.space/hub/index.json"
ROOT="$DATA/dusky-shell-update"
BACKUPS="$CONF/dusky_multishell_backups"
SWITCH="$HOME/user_scripts/hypr/dusky_shell_switch.sh"

DRY=false YES=false TEST=true TO="" PHASE="" BEFORE="" SH="" W="" G="" T="" MERGED=""

say()  { printf '\033[0;34m[update]\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33m[update]\033[0m %s\n' "$*" >&2; }
fail() { printf '\033[0;31m[update]\033[0m %s\n' "$*" >&2; exit 1; }

# ── the private repository ────────────────────────────────────────────────────
g() { git -C "$G" -c core.hooksPath=/dev/null -c commit.gpgsign=false "$@"; }

use() { # shell
    SH="$1"; W="$ROOT/$SH"; G="$W/repo"; T="$W/target.json"
    case "$SH" in
        serpantinum) URL="https://github.com/ilyamiro/serpantinum.git" ;;
        inir)        URL="https://github.com/snowarch/iNiR.git" ;;
        *) fail "unknown shell: $SH (serpantinum or inir; Vitreus has install_vitreus.sh)" ;;
    esac
    mkdir -p "$W"
}

tree_of() { # folder -> tree id
    local idx="$W/index.$$" t
    rm -f "$idx"
    GIT_INDEX_FILE="$idx" g --work-tree="$1" add -A -f . >/dev/null
    t="$(GIT_INDEX_FILE="$idx" g write-tree)"
    rm -f "$idx"
    printf '%s\n' "$t"
}

commit_tree() { # tree message [parent...] -> commit id
    local tree="$1" msg="$2" args=() p; shift 2
    for p in "$@"; do args+=(-p "$p"); done
    g commit-tree "$tree" "${args[@]}" -m "$msg"
}

live_path() { # path in the repository -> path on disk
    case "$SH:$1" in
        serpantinum:shell/*) printf '%s\n' "$QS/${1#shell/}" ;;
        inir:base/*)         printf '%s\n' "$QS/inir/${1#base/}" ;;
        inir:plugins/*)      printf '%s\n' "$INIR_DATA/$1" ;;
        serpantinum:bin/*)   printf '%s\n' "$BIN/${1#bin/}" ;;
        *) return 1 ;;
    esac
}

JUNK=(--exclude=__pycache__ --exclude='*.pyc' --exclude='*.qmlc' --exclude='*.jsc' --exclude=.git --exclude='.dusky-new.*')

snapshot() { # folder: the live files, in the repository's layout
    rm -rf "$1"; mkdir -p "$1"
    if [[ "$SH" == serpantinum ]]; then
        mkdir -p "$1/shell" "$1/bin"
        rsync -a "${JUNK[@]}" --exclude=/inir "$QS/" "$1/shell/"
        cp -a "$BIN/serpantinum" "$BIN/serpantinumd" "$1/bin/"
    else
        local id ex=()
        for id in $(plugin_ids); do ex+=("--exclude=/modules/$id"); done
        mkdir -p "$1/base" "$1/plugins"
        rsync -a "${JUNK[@]}" "${ex[@]}" --exclude=/plugins.list "$QS/inir/" "$1/base/"
        rsync -a "${JUNK[@]}" "$INIR_DATA/plugins/" "$1/plugins/"
    fi
}

# ── upstream ──────────────────────────────────────────────────────────────────
plugin_ids() { local d; for d in "$INIR_DATA"/plugins/*/; do [[ -f "$d/plugin.json" ]] && basename "$d"; done; return 0; }
newer() { [[ "$1" != "$2" && "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n 1)" == "$1" ]]; }

fetch_upstream() {
    local ref=()
    if [[ ! -d "$W/upstream/.git" ]]; then
        say "$SH: cloning the upstream history (once)"
        local own="$HOME/Public/$([[ "$SH" == inir ]] && echo iNiR || echo serpantinum)/.git"       # saves a download
        [[ -d "$own" && ! -f "$own/shallow" ]] && ref=(--reference-if-able "$own" --dissociate)
        rm -rf "$W/upstream.new"
        git clone --quiet --no-checkout "${ref[@]}" "$URL" "$W/upstream.new"
        mv "$W/upstream.new" "$W/upstream"
    else
        git -C "$W/upstream" fetch --quiet --tags --force --prune origin
        git -C "$W/upstream" remote set-head origin -a >/dev/null
    fi
    [[ "$SH" == inir ]] && { get "$INIR_HUB" "$W/hub.json"; jq -e '.items | length > 0' "$W/hub.json" >/dev/null || fail "the iNiR hub list is not readable"; }
    return 0
}

up() { git -C "$W/upstream" "$@"; }
version_at() { if [[ "$SH" == serpantinum ]]; then up show "$1:version.txt"; else up show "$1:VERSION"; fi | tr -d '[:space:]'; }

get() { # url file
    curl -fsSL --connect-timeout 15 --retry 3 -m 600 "$1" -o "$2.part" && mv "$2.part" "$2" || { rm -f "$2.part"; fail "could not download $1"; }
}
get_checked() { # url file sha256
    if [[ -f "$2" ]] && printf '%s  %s\n' "$3" "$2" | sha256sum -c --status -; then return 0; fi
    [[ "$3" =~ ^[0-9a-f]{64}$ ]] || fail "upstream gives no checksum for $1 yet: not released, try later or use --to"
    get "$1" "$2"
    printf '%s  %s\n' "$3" "$2" | sha256sum -c --status - || { rm -f "$2"; fail "wrong checksum: $1"; }
}

hub() { jq -r --arg id "$1" ".items[] | select(.id == \$id) | .$2 // empty" "$W/hub.json"; }

plugin_package() { # id version sha256 url -> file
    local f="$W/packages/$1-$2.tar.gz" c="$CACHE/inir/hub/packages/$1-$2.tar.gz"
    mkdir -p "$W/packages"
    if [[ ! -f "$f" && -f "$c" ]] && printf '%s  %s\n' "$3" "$c" | sha256sum -c --status -; then cp "$c" "$f"; fi
    get_checked "$4" "$f" "$3"
    printf '%s\n' "$f"
}

# target.json: the commit, the version and, for iNiR, the plugin packages of what is being installed
make_target() { # commit
    local v id pv ps pu min have
    v="$(version_at "$1")"
    jq -n --arg c "$1" --arg v "$v" '{commit: $c, version: $v, plugins: {}}' > "$T"
    [[ "$SH" == inir ]] || return 0
    for id in $(plugin_ids); do
        have="$(jq -c --arg id "$id" '.plugins[$id] // empty' "$W/state.json")"
        pv="$(hub "$id" version)"; ps="$(hub "$id" sha256)"; pu="$(hub "$id" download)"; min="$(hub "$id" minInir)"
        if [[ -z "$pv" ]] || jq -e --arg id "$id" '(.blocked // []) | tostring | contains("\"" + $id + "\"")' "$W/hub.json" >/dev/null; then
            warn "plugin $id is not offered by the hub any more: kept as it is"
        elif [[ -n "$min" ]] && newer "$min" "$v"; then
            warn "plugin $id $pv needs iNiR $min: kept as it is"
        elif [[ -n "$have" ]] && newer "$(jq -r .version <<<"$have")" "$pv"; then :
        else have="$(jq -nc --arg v "$pv" --arg s "$ps" --arg u "$pu" '{version: $v, sha256: $s, url: $u}')"; fi
        [[ -n "$have" ]] || continue
        jq --arg id "$id" --argjson p "$have" '.plugins[$id] = $p' "$T" > "$T.tmp" && mv "$T.tmp" "$T"
    done
}

layout() { # target file, folder: that upstream version, in the repository's layout
    local commit src="$W/src" id line f known d
    commit="$(jq -r .commit "$1")"
    rm -rf "$src" "$2"; mkdir -p "$src" "$2"
    up archive "$commit" | tar -x -C "$src"
    if [[ "$SH" == serpantinum ]]; then
        cp -a "$src/src/quickshell" "$2/shell"
        cp -a "$src/src/assets" "$src/src/scripts" "$2/shell/"
        cp -L "$src/src/version.txt" "$2/shell/version.txt"
        mkdir -p "$2/bin"; cp -a "$src/bin/serpantinum" "$src/bin/serpantinumd" "$2/bin/"
        known=" quickshell assets scripts version.txt "
        for d in "$src"/src/*; do [[ "$known" == *" $(basename "$d") "* ]] || warn "new in upstream and not installed by this script: src/$(basename "$d")"; done
        for d in "$src"/bin/*; do [[ " serpantinum serpantinumd " == *" $(basename "$d") "* ]] || warn "new in upstream and not installed by this script: bin/$(basename "$d")"; done
    else
        "$3" cli runtime-payload copy --root "$src" --target "$2/base" >/dev/null || fail "iNiR's payload tool failed"
        cp "$src/qmldir" "$2/base/qmldir"
        while IFS=$'\t' read -r id line; do
            f="$(plugin_package "$id" "$(jq -r .version <<<"$line")" "$(jq -r .sha256 <<<"$line")" "$(jq -r .url <<<"$line")")"
            mkdir -p "$2/plugins/$id"; tar -xzf "$f" -C "$2/plugins/$id"
        done < <(jq -r '.plugins | to_entries[] | [.key, (.value | tojson)] | join("\t")' "$1")
    fi
    find "$2" \( -name __pycache__ -o -name '*.pyc' \) -prune -exec rm -rf {} +
    rm -rf "$src"
}

# ── first run: which upstream commit do the live files come from? ─────────────
find_base() { # snapshot folder -> commit
    local live="$W/live.lst" c m t best="" score top=-999999 total=1 match=0
    ( cd "$1"
      find . -type f | sed 's|^\./||' > "$W/paths.lst"
      paste <(git hash-object --no-filters --stdin-paths < "$W/paths.lst") "$W/paths.lst" ) | {
        if [[ "$SH" == serpantinum ]]; then
            sed -E 's#\tshell/(assets|scripts)/#\tsrc/\1/#; s#\tshell/#\tsrc/quickshell/#'
        else sed -n 's#\tbase/#\t#p'; fi; } | sort > "$live"
    while read -r c; do
        up ls-tree -r "$c" -- $([[ "$SH" == serpantinum ]] && echo "src bin") | awk '{h = $3; sub(/^[^\t]*\t/, ""); print h "\t" $0}' | sort > "$W/up.lst"
        t="$(wc -l < "$W/up.lst")"; m="$(comm -12 "$W/up.lst" "$live" | wc -l)"; score=$(( 2 * m - t ))
        if (( score > top )); then top=$score best="$c" match=$m total=$t; fi
    done < <(up rev-list --max-count=400 origin/HEAD)
    rm -f "$live" "$W/up.lst" "$W/paths.lst"
    (( match * 100 >= total * 80 )) || fail "$SH: the installed files match no upstream version of the last 400 commits (best: ${best:0:9}, $match of $total)"
    printf '%s\n' "$best"
}

init_repo() {
    [[ -f "$W/state.json" ]] && return 0
    local snap="$W/snap" base id ver sha url tree upc
    say "$SH: first run, looking for the upstream version your files come from"
    rm -rf "$G"; git init --quiet --bare "$G"
    g config user.name "Dusky shell update"; g config user.email "dusky@localhost"
    g config core.autocrlf false; g config core.quotePath false; g config gc.auto 0
    mkdir -p "$G/info"; echo "* -text -ident -filter" > "$G/info/attributes"       # bytes stay as they are
    snapshot "$snap"
    base="$(find_base "$snap")"
    jq -n --arg c "$base" --arg v "$(version_at "$base")" '{commit: $c, version: $v, plugins: {}}' > "$W/first.json"
    if [[ "$SH" == inir ]]; then
        for id in $(plugin_ids); do
            ver="$(jq -r .version "$INIR_DATA/plugins/$id/plugin.json")"
            sha="$(jq -r --arg id "$id" '.items[$id].sha256 // empty' "$STATE/inir/hub/installed.json" 2>/dev/null || true)"
            url="https://github.com/snowarch/inir-hub/releases/download/packages/$id-$ver.tar.gz"
            [[ -n "$sha" ]] || fail "plugin $id is not in the hub's installed list: cannot tell its original"
            jq --arg id "$id" --arg v "$ver" --arg s "$sha" --arg u "$url" '.plugins[$id] = {version: $v, sha256: $s, url: $u}' "$W/first.json" > "$W/first.tmp" && mv "$W/first.tmp" "$W/first.json"
        done
    fi
    layout "$W/first.json" "$W/tree" "$INIR_DATA/cli/inir"
    tree="$(tree_of "$W/tree")"; upc="$(commit_tree "$tree" "$SH $(jq -r '.version + " " + .commit[0:9]' "$W/first.json")")"
    g update-ref refs/heads/upstream "$upc"
    tree="$(tree_of "$snap")"; upc="$(commit_tree "$tree" "Dusky's live files" "$upc")"
    g update-ref refs/heads/dusky "$upc"
    rm -rf "$W/tree" "$snap"
    mv "$W/first.json" "$W/state.json"
    say "$SH: based on $(jq -r '.version + " (" + .commit[0:9] + ")"' "$W/state.json"), $(patched | wc -l) files patched or added by Dusky"
}

upstream_base() { g merge-base dusky upstream; }
patched() { g diff --no-renames --name-only "$(upstream_base)" dusky; }

record_live() { # edits made since the last run become part of `dusky`
    local t
    snapshot "$W/snap"; t="$(tree_of "$W/snap")"; rm -rf "$W/snap"
    if [[ "$t" != "$(g rev-parse 'dusky^{tree}')" ]]; then
        if [[ "${1:-}" != quiet ]]; then
            say "$SH: recording the edits you made since the last run"
            g diff --no-renames --stat dusky "$t" | tail -n 8
        fi
        t="$(commit_tree "$t" "Live edits" dusky)"; g update-ref refs/heads/dusky "$t"
    fi
}

# ── the programs that belong to a version ─────────────────────────────────────
stage_cli() { # iNiR's own binary, needed to lay its files out -> path
    local pin v sha have
    pin="$(up show "$(jq -r .commit "$W/target.json"):sdata/prebuilt.json")"
    v="$(jq -r .cli.version <<<"$pin")"; sha="$(jq -r .cli.sha256.amd64 <<<"$pin")"
    have="$("$INIR_DATA/cli/inir" cli version 2>/dev/null | sed -n 's/^inir-cli \([0-9][0-9.]*\).*/\1/p')"
    if ! newer "$v" "$have"; then printf '%s\n' "$INIR_DATA/cli/inir"; return 0; fi
    mkdir -p "$W/stage/cli"
    get_checked "https://github.com/snowarch/inir-cli/releases/download/v$v/inir_linux_amd64.tar.gz" "$W/stage/inir-cli-$v.tar.gz" "$sha"
    tar -xzf "$W/stage/inir-cli-$v.tar.gz" -C "$W/stage/cli" --no-same-owner inir
    chmod 755 "$W/stage/cli/inir"; "$W/stage/cli/inir" cli version >/dev/null || fail "the new inir binary does not run here"
    printf '%s\n' "$W/stage/cli/inir"
}

stage_binaries() {
    local commit n v have f sum pin part repo dest file sha
    commit="$(jq -r .commit "$W/target.json")"
    [[ "$(uname -m)" == x86_64 ]] || fail "only x86_64 is supported"
    if [[ "$SH" == serpantinum ]]; then
        for n in core audio gamma; do
            v="$(up show "$commit:nix/$n.nix" | sed -nE 's/^[[:space:]]*version[[:space:]]*=[[:space:]]*"([0-9.]+)".*/\1/p' | head -n 1)"
            [[ -n "$v" ]] || fail "no version for serpantinum-$n in upstream's nix/$n.nix"
            have="$("$BIN/serpantinum-$n" --version 2>/dev/null | awk '{print $NF}' || true)"
            [[ "$v" == "$have" ]] && continue
            say "serpantinum-$n ${have:-none} -> $v"
            mkdir -p "$W/stage/$n"; f="serpantinum-$n-$v-x86_64-linux.tar.gz"
            repo="https://github.com/ilyamiro/serpantinum-$n/releases/download/v$v"
            get "$repo/SHA256SUMS" "$W/stage/$n/SHA256SUMS"
            sum="$(awk -v f="$f" '$2 == f || $2 == "*" f {print $1}' "$W/stage/$n/SHA256SUMS")"
            get_checked "$repo/$f" "$W/stage/$n/$f" "$sum"
            tar -xzf "$W/stage/$n/$f" -C "$W/stage/$n"
            mkdir -p "$W/stage/bin"; cp "$W/stage/$n/usr/bin/serpantinum-$n" "$W/stage/bin/"
            "$W/stage/bin/serpantinum-$n" --version >/dev/null || fail "the new serpantinum-$n does not run here"
        done
    else
        pin="$(up show "$commit:sdata/prebuilt.json")"
        for part in qs-rs inir-accel; do
            IFS=$'\t' read -r repo dest v file sha < <(jq -r --arg p "$part" '.parts[$p] | [.repo, .dest, .version, .file, .sha256] | @tsv' <<<"$pin")
            [[ "$(readlink "$INIR_DATA/$dest/current" || true)" == "$v" ]] && continue
            say "$part $(readlink "$INIR_DATA/$dest/current" || echo none) -> $v"
            mkdir -p "$W/stage/$dest/$v"
            get_checked "https://github.com/snowarch/$repo/releases/download/v$v/$file" "$W/stage/$file" "$sha"
            tar -xzf "$W/stage/$file" -C "$W/stage/$dest/$v" --strip-components=1     # one top folder in each archive
            printf '%s\n' "$sha" > "$W/stage/$dest/$v/.sha256"
        done
        [[ -x "$W/stage/runtime" || -x "$INIR_DATA/runtime/current/bin/qs" ]] || fail "no qs-rs runtime"
    fi
}

swap_link() { ln -s "$2" "$1.new.$$" && mv -T "$1.new.$$" "$1"; }

swap_binaries() { # the old ones are kept in rollback/
    local f d v
    if [[ -d "$W/stage/bin" ]]; then
        mkdir -p "$W/rollback/bin"
        for f in "$W"/stage/bin/*; do
            [[ -e "$BIN/$(basename "$f")" ]] && cp -a "$BIN/$(basename "$f")" "$W/rollback/bin/"
            install -m 755 "$f" "$BIN/.$(basename "$f").new"; mv "$BIN/.$(basename "$f").new" "$BIN/$(basename "$f")"
        done
    fi
    for d in runtime accel; do
        [[ -d "$W/stage/$d" ]] || continue
        v="$(ls "$W/stage/$d")"
        readlink "$INIR_DATA/$d/current" > "$W/rollback/$d.link" || true
        rm -rf "${INIR_DATA:?}/$d/$v"; mv "$W/stage/$d/$v" "$INIR_DATA/$d/$v"
        swap_link "$INIR_DATA/$d/current" "$v"
    done
    if [[ -x "$W/stage/cli/inir" ]]; then
        cp -a "$INIR_DATA/cli/inir" "$W/rollback/cli"
        cp "$W/stage/cli/inir" "$INIR_DATA/cli/.inir.new"; mv "$INIR_DATA/cli/.inir.new" "$INIR_DATA/cli/inir"
    fi
    return 0
}

restore_binaries() {
    local f d
    for f in "$W"/rollback/bin/*; do [[ -f "$f" ]] && { cp -a "$f" "$BIN/.$(basename "$f").new"; mv "$BIN/.$(basename "$f").new" "$BIN/$(basename "$f")"; }; done
    for d in runtime accel; do [[ -s "$W/rollback/$d.link" ]] && swap_link "$INIR_DATA/$d/current" "$(cat "$W/rollback/$d.link")"; done
    [[ -f "$W/rollback/cli" ]] && { cp -a "$W/rollback/cli" "$INIR_DATA/cli/.inir.new"; mv "$INIR_DATA/cli/.inir.new" "$INIR_DATA/cli/inir"; }
    return 0
}

# ── files in place ────────────────────────────────────────────────────────────
checkout_changed() { # from to folder: the files `to` has and `from` has not, or has differently
    local idx="$W/index.co"
    rm -rf "$3" "$idx"; mkdir -p "$3"
    GIT_INDEX_FILE="$idx" g read-tree "$2"
    g diff --no-renames --diff-filter=d --name-only -z "$1" "$2" | (cd "$3" && GIT_INDEX_FILE="$idx" git --git-dir="$G" --work-tree="$3" checkout-index -z --stdin)
    rm -f "$idx"
}

deploy() { # from to
    local s p d t="$W/out"
    checkout_changed "$1" "$2" "$t"
    while IFS= read -r -d '' s && IFS= read -r -d '' p; do
        d="$(live_path "$p")"
        if [[ "$s" == D ]]; then
            rm -f "$d"; rmdir --ignore-fail-on-non-empty -p "$(dirname "$d")" 2>/dev/null || true
        else
            mkdir -p "$(dirname "$d")"
            [[ -d "$d" && ! -L "$d" ]] && rmdir "$d"
            cp -P --preserve=mode "$t/$p" "$(dirname "$d")/.dusky-new.$$"
            mv -T "$(dirname "$d")/.dusky-new.$$" "$d"
        fi
    done < <(g diff --no-renames --name-status -z "$1" "$2")
    rm -rf "$t"
    snapshot "$W/snap"; s="$(tree_of "$W/snap")"; rm -rf "$W/snap"
    [[ "$s" == "$(g rev-parse "$2^{tree}")" ]] || { warn "the files in place are not the ones expected:"; g diff --no-renames --stat "$2" "$s" | tail -n 8 >&2; return 1; }
}

lint() { # from to: syntax of what changes
    local t="$W/lint" p bad=0 ok first
    checkout_changed "$1" "$2" "$t"
    while IFS= read -r -d '' p; do
        [[ -f "$t/$p" && ! -L "$t/$p" ]] || continue
        ok=true; first="$(head -c 64 "$t/$p" | tr -d '\0' | sed -n 1p)"
        if grep -qE '^(<<<<<<< |>>>>>>> )' "$t/$p" 2>/dev/null; then ok=false
        elif [[ "$p" == *.sh ]] || [[ "$first" == '#!'*bash* ]]; then bash -n "$t/$p" 2>/dev/null || ok=false
        elif [[ "$p" == *.py ]]; then python3 -I -c 'import sys; compile(open(sys.argv[1], encoding="utf-8").read(), sys.argv[1], "exec")' "$t/$p" 2>/dev/null || ok=false
        elif [[ "$p" == *.json ]]; then jq empty "$t/$p" 2>/dev/null || ok=false; fi
        $ok && continue
        if g diff --quiet upstream "$2" -- "$p"; then warn "upstream's own file has a syntax problem: $p"
        else warn "broken after the merge: $p"; bad=1; fi
    done < <(g diff --no-renames --diff-filter=d --name-only -z "$1" "$2")
    rm -rf "$t"
    return $bad
}

metadata() { # version and plugin records, and the theming lock (I-05) for switches that are new in this version
    [[ "$SH" == inir ]] || return 0
    local f="$CONF/inir/version.json" h="$STATE/inir/hub/installed.json" c="$CONF/inir/config.json" t; t="$(mktemp)"
    jq --slurpfile n "$W/target.json" '.version = $n[0].version | .commit = $n[0].commit[0:9]' "$f" > "$t" && cat "$t" > "$f"
    jq --slurpfile n "$W/target.json" 'reduce ($n[0].plugins | to_entries[]) as $p (.; if .items[$p.key] then .items[$p.key].version = $p.value.version | .items[$p.key].sha256 = $p.value.sha256 else . end)' "$h" > "$t" && cat "$t" > "$h"
    jq --slurpfile d "$QS/inir/defaults/config.json" '
        reduce (($d[0].appearance.wallpaperTheming // {}) | to_entries[] | select((.key | startswith("enable")) and .value == true)) as $e
            (.; if (.appearance.wallpaperTheming | has($e.key)) then . else .appearance.wallpaperTheming[$e.key] = false end)' "$c" > "$t" && ! cmp -s <(jq -S . "$t") <(jq -S . "$c") && { cat "$t" > "$c"; say "new iNiR theming switches set to off (I-05)"; }
    rm -f "$t"
}

backup() {
    local b; b="$BACKUPS/${SH}_update_$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$b"
    if [[ "$SH" == serpantinum ]]; then
        mkdir -p "$b/quickshell"          # cp shares the data with the original where the file system can (btrfs, xfs)
        find "$QS" -mindepth 1 -maxdepth 1 ! -name inir -exec cp -a --reflink=auto -t "$b/quickshell" {} +
        mkdir -p "$b/bin"; cp -a "$BIN"/serpantinum* "$b/bin/"
        [[ -d "$CONF/serpantinum" ]] && cp -a "$CONF/serpantinum" "$b/config"
    else
        cp -a --reflink=auto "$QS/inir" "$b/quickshell_inir"; cp -a --reflink=auto "$INIR_DATA/plugins" "$b/plugins"
        mkdir -p "$b/cli"; cp -a "$INIR_DATA/cli/inir" "$b/cli/"
        cp -a "$CONF/inir" "$b/config"; mkdir -p "$b/hub"; cp -a "$STATE/inir/hub/." "$b/hub/"
    fi
    rm -rf "$W/rollback.prev"             # the one before stays: a failed update must not cost the last good way back
    [[ -d "$W/rollback" ]] && mv "$W/rollback" "$W/rollback.prev"
    mkdir -p "$W/rollback"
    printf '%s\n' "$b" > "$W/rollback/backup"
    g rev-parse dusky > "$W/rollback/dusky"; cp "$W/state.json" "$W/rollback/state.json"
    [[ "$SH" == inir ]] && cp "$STATE/inir/hub/installed.json" "$CONF/inir/version.json" "$W/rollback/"
    say "backup: $b"
}

# ── starting and stopping ─────────────────────────────────────────────────────
switch_to() { # the shell lives on after this script: it gets neither our environment nor our lock
    ( unset GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM LC_ALL
      [[ -z "$OWN_LC_ALL" ]] || export LC_ALL="$OWN_LC_ALL"
      cd "$HOME"
      for _ in {1..20}; do                  # 75: another switch is running
          rc=0; "$SWITCH" "--$1" 9>&- >/dev/null || rc=$?
          (( rc == 75 )) || exit "$rc"
          sleep 0.5
      done
      exit 75 )
}
draws() { [[ "$(hyprctl layers)"$'\n' == *"pid: $1"$'\n'* ]]; }
active_sub() { tr -d '[:space:]' < "$STATE/dusky/active_subshell" 2>/dev/null || echo dusky; }
shell_pid() { if [[ "$SH" == serpantinum ]]; then pgrep -u "$UID" -f 'quickshell .*-p [^ ]*/quickshell/Shell\.qml$'; else pgrep -u "$UID" -f '^[^ ]*inir-shell .*quickshell/inir'; fi | tail -n 1; }
log_lines() { sed -E 's/^[0-9: .-]+//; s/\x1b\[[0-9;]*m//g' "$@" 2>/dev/null | grep -aE '^(ERROR|CRITICAL|FATAL)|^ *(WARN|ERROR).*(scene|qml)' | sed -E 's/0x[0-9a-f]+/0x/g; s/\[[0-9]+:-?[0-9]+\]//g; s/[0-9]+/N/g' | sort -u; }

stop_shell() {
    if [[ -n "$(shell_pid || true)" ]]; then
        [[ -x "$SWITCH" ]] || fail "$SH is running and $SWITCH is missing"
        say "$SH is running: switching to Dusky meanwhile"
        switch_to dusky || fail "could not leave $SH"
        sleep 1.5
        [[ -z "$(shell_pid || true)" ]] || fail "$SH is still running"
    fi
}

load_error() { # what quickshell said last
    local f
    for f in $(ls -t "$RUN"/quickshell/by-id/*/log.log 2>/dev/null | head -n 4); do
        grep -aA3 'Failed to load configuration' "$f" | sed 's/^/         /' && return 0
    done
    return 0
}

start_and_watch() { # subshell
    local pid="" log i seen=""
    switch_to "$1" || return 1
    for i in {1..40}; do
        : "$i"; sleep 0.5; pid="$(shell_pid || true)"
        [[ -n "$pid" ]] || continue
        draws "$pid" && break
        [[ " $seen" == *" $pid "* ]] || seen+="$pid "
        [[ "$(wc -w <<<"$seen")" -lt 4 ]] || { warn "$1: the shell keeps restarting:"; load_error >&2; return 1; }
    done
    [[ -n "$pid" ]] || { warn "$1: the shell did not start"; return 1; }
    sleep 5
    [[ "$(shell_pid || true)" == "$pid" ]] || { warn "$1: the shell stopped or keeps restarting"; return 1; }
    draws "$pid" || { warn "$1: the shell runs but draws nothing"; return 1; }
    log="$RUN/quickshell/by-pid/$pid/log.log"
    if [[ -f "$log" ]] && grep -aq 'Failed to load configuration' "$log"; then warn "$1: the configuration does not load"; return 1; fi
    if [[ -f "$log" ]]; then
        log_lines "$log" | comm -13 "$W/known-warnings" - > "$W/new-warnings"
        if [[ -s "$W/new-warnings" ]]; then warn "$1: starts, with log messages not seen before:"; head -n 8 "$W/new-warnings" | cut -c1-200 >&2; sort -u -o "$W/known-warnings" "$W/known-warnings" "$W/new-warnings"; fi
    fi
    say "$1: starts, draws and stays up"
}

test_shell() { # returns 1 when it does not work
    local subs=(serpantinum) s
    [[ "$SH" == inir ]] && subs=(inir-iris inir-ii inir-waffle)
    for s in "${subs[@]}"; do start_and_watch "$s" || return 1; done
}

can_test() {
    [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" && -x "$SWITCH" ]] || { warn "no Hyprland session or no switcher: not tested"; return 1; }
    if pidof hyprlock >/dev/null 2>&1 || [[ "$(hyprctl locked 2>/dev/null || true)" == true ]]; then fail "the screen is locked: unlock it first"; fi
}

go_back_to() { # subshell that was active before
    [[ -x "$SWITCH" && -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] || return 0
    [[ "$(active_sub)" == "$1" ]] || switch_to "$1" || true
}

# ── back ──────────────────────────────────────────────────────────────────────
roll_back() { # full: the settings as well
    local prev now b
    PHASE=""
    [[ -f "$W/rollback/dusky" ]] || fail "$SH: no update to go back from"
    prev="$(cat "$W/rollback/dusky")"; b="$(cat "$W/rollback/backup")"
    stop_shell
    if [[ "$SH" == serpantinum ]]; then find "$QS" -path "$QS/inir" -prune -o -name '.dusky-new.*' -exec rm -f {} +
    else find "$QS/inir" "$INIR_DATA/plugins" -name '.dusky-new.*' -exec rm -f {} +; fi
    record_live quiet; now="$(g rev-parse dusky)"
    deploy "$now" "$prev" || fail "going back failed: the full copy is in $b"
    restore_binaries
    if [[ "$SH" == inir ]]; then
        cat "$W/rollback/installed.json" > "$STATE/inir/hub/installed.json"; cat "$W/rollback/version.json" > "$CONF/inir/version.json"
    fi
    if [[ "${1:-}" == full && -d "$b/config" ]]; then cp -a "$b/config/." "$CONF/$SH/"; fi
    g update-ref refs/heads/undone "$now"                       # nothing is lost: the version left behind stays here
    g update-ref refs/heads/dusky "$prev"; cp "$W/rollback/state.json" "$W/state.json"
    rm -rf "$W/rollback" "$W/half-way"
    [[ -d "$W/rollback.prev" ]] && mv "$W/rollback.prev" "$W/rollback"
    say "$SH is back on $(jq -r '.version + " (" + .commit[0:9] + ")"' "$W/state.json")"
}

on_exit() {
    local rc=$?
    if [[ "$PHASE" == live ]]; then
        warn "stopped half way: going back"
        roll_back full || true
    fi
    (( rc == 0 )) || [[ -z "$BEFORE" ]] || go_back_to "$BEFORE"
    exit "$rc"
}

# ── the update ────────────────────────────────────────────────────────────────
summary() { # merged commit
    local base; base="$(g merge-base dusky upstream)"
    say "$SH $(jq -r '.version + " " + .commit[0:9]' "$W/state.json") -> $(jq -r '.version + " " + .commit[0:9]' "$W/target.json")"
    if [[ "$SH" == inir ]]; then
        jq -rn --slurpfile a "$W/state.json" --slurpfile b "$W/target.json" '$b[0].plugins | to_entries[] | select($a[0].plugins[.key].version != .value.version) | "         plugin \(.key) \($a[0].plugins[.key].version // "none") -> \(.value.version)"'
    fi
    g diff --no-renames --shortstat dusky "$1" | sed 's/^/        /'
    comm -12 <(g diff --no-renames --name-only "$base" dusky | sort) <(g diff --no-renames --name-only "$base" upstream | sort) > "$W/both.lst"
    if [[ -s "$W/both.lst" ]]; then say "patched by Dusky and changed upstream as well, now merged:"; sed 's/^/         /' "$W/both.lst"; fi
    say "$(g diff --no-renames --name-only upstream "$1" | wc -l) files stay patched"
}

merge() { # -> sets MERGED, or stops at a conflict
    local tree out
    if out="$(g merge-tree --write-tree --name-only --messages dusky upstream)"; then
        MERGED="$(commit_tree "$(head -n 1 <<<"$out")" "Update to $(jq -r '.version + " " + .commit[0:9]' "$W/target.json")" dusky upstream)"
        return 0
    fi
    g worktree remove --force "$W/merge" 2>/dev/null || true; rm -rf "$W/merge"; g worktree prune
    if $DRY; then
        warn "$SH: these files need you:"; sed -n '2,/^$/p' <<<"$out" | sed '/^$/d; s/^/         /' >&2
        exit 3
    fi
    g worktree add --quiet --detach "$W/merge" dusky
    git -C "$W/merge" -c core.hooksPath=/dev/null merge --quiet --no-commit upstream >/dev/null 2>&1 || true
    git -C "$W/merge" diff --name-only --diff-filter=U > "$W/conflicts"
    g rev-parse dusky upstream > "$W/pending"
    warn "$SH: upstream changed the same lines as Dusky in:"
    sed "s|^|         $W/merge/|" "$W/conflicts" >&2
    warn "nothing live was changed. Resolve the <<<<<<< marks in those files, then:"
    warn "    $(basename "$0") --continue $SH      (or --abort $SH)"
    exit 3
}

go_live() { # merged commit
    local a b
    lint dusky "$1" || fail "$SH: the merge gives broken files, nothing live was changed"
    summary "$1"
    if $DRY; then say "dry run: nothing changed"; return 0; fi
    if ! $YES; then
        [[ -t 0 ]] || fail "no terminal to ask on: use --yes"
        read -rp "Install this$($TEST && echo ' and test it (your screen will switch shells for a moment)')? [y/N] " a
        [[ "$a" == [yY]* ]] || { say "nothing changed"; return 0; }
    fi
    if $TEST; then can_test || TEST=false; fi
    stage_binaries
    BEFORE="$(active_sub)"
    cat "$RUN"/quickshell/by-id/*/log.log 2>/dev/null | log_lines - > "$W/known-warnings" || true
    stop_shell
    backup
    PHASE=live; : > "$W/half-way"          # still there after a power cut: see the end of this script
    deploy dusky "$1"
    swap_binaries
    metadata
    if $TEST && ! test_shell; then
        PHASE=""; warn "$SH does not work after the update: going back"
        b="$(cat "$W/rollback/backup")"; roll_back full
        [[ "$b" == "$BACKUPS/${SH}_update_"* ]] && rm -rf "$b"        # everything is back in place, checked
        go_back_to "$BEFORE"
        fail "$SH: update undone, you are where you were"
    fi
    g update-ref refs/heads/dusky "$1"
    mv "$W/target.json" "$W/state.json"
    rm -f "$W/half-way"; PHASE=""
    rm -rf "$W/stage" "$W/pending" "$W/conflicts"; g worktree remove --force "$W/merge" 2>/dev/null || true
    go_back_to "$BEFORE"
    say "$SH is updated. To undo: $(basename "$0") --rollback $SH"
}

update() {
    local ref commit cli="" tree base
    [[ -f "$W/pending" ]] && fail "$SH: a merge is unfinished: --continue $SH or --abort $SH"
    fetch_upstream; init_repo; record_live
    ref="${TO:-origin/HEAD}"
    commit="$(up rev-parse --verify --quiet "$ref^{commit}" || up rev-parse --verify --quiet "origin/$ref^{commit}")" || fail "upstream has no $ref"
    rm -rf "$W/stage"; mkdir -p "$W/stage"
    make_target "$commit"
    if [[ "$(jq -cS '[.commit, (.plugins | map_values(.version))]' "$W/target.json")" == "$(jq -cS '[.commit, (.plugins | map_values(.version))]' "$W/state.json")" ]]; then
        say "$SH is up to date: $(jq -r '.version + " (" + .commit[0:9] + ")"' "$W/state.json")"; return 0
    fi
    [[ "$SH" == inir ]] && cli="$(stage_cli)"
    layout "$W/target.json" "$W/tree" "$cli"
    # its parent is what the live files are based on, so that --to an older version works as well
    tree="$(tree_of "$W/tree")"; base="$(upstream_base)"
    tree="$(commit_tree "$tree" "$SH $(jq -r '.version + " " + .commit[0:9]' "$W/target.json")" "$base")"
    g update-ref refs/heads/upstream "$tree"
    rm -rf "$W/tree"
    merge
    go_live "$MERGED"
}

resume() {
    [[ -f "$W/pending" ]] || fail "$SH: nothing to continue"
    local p; p="$(head -n 1 "$W/pending")"
    [[ "$(g rev-parse dusky)" == "$p" ]] || fail "$SH: the live files were recorded again since: --abort $SH and start over"
    record_live
    [[ "$(g rev-parse dusky)" == "$p" ]] || { fail "$SH: you edited live files since the merge began: --abort $SH and start over"; }
    local f left=0
    while IFS= read -r f; do
        if [[ -f "$W/merge/$f" ]] && grep -qE '^(<<<<<<< |=======$|>>>>>>> )' "$W/merge/$f"; then warn "not resolved yet: $W/merge/$f"; left=1; fi
    done < "$W/conflicts"
    (( left == 0 )) || exit 3
    [[ -d "$W/stage" ]] || mkdir -p "$W/stage"
    MERGED="$(tree_of_merge)"
    MERGED="$(commit_tree "$MERGED" "Update to $(jq -r '.version + " " + .commit[0:9]' "$W/target.json"), resolved by hand" dusky upstream)"
    go_live "$MERGED"
}
tree_of_merge() { git -C "$W/merge" add -A -f . >/dev/null; git -C "$W/merge" write-tree; }

check() {
    fetch_upstream; init_repo; record_live
    local c new; c="$(jq -r .commit "$W/state.json")"; new="$(up rev-parse origin/HEAD)"
    T="$W/check.json"         # not target.json: an unfinished merge still needs that one
    make_target "$new"
    say "$SH: installed $(jq -r .version "$W/state.json") (${c:0:9}), newest $(version_at "$new") (${new:0:9}), $(up rev-list --count "$c..$new") commits behind"
    [[ "$SH" == inir ]] && jq -rn --slurpfile a "$W/state.json" --slurpfile b "$T" '$b[0].plugins | to_entries[] | "         plugin \(.key) \($a[0].plugins[.key].version)" + (if $a[0].plugins[.key].version == .value.version then "" else " -> \(.value.version)" end)'
    say "$SH: $(patched | wc -l) files patched or added by Dusky:"
    patched | sed 's/^/         /'
    [[ -f "$W/pending" ]] && warn "$SH: a merge is unfinished: --continue $SH or --abort $SH"
    rm -f "$T"
}

# ── arguments ─────────────────────────────────────────────────────────────────
ACTION="" SHELLS=() OPTS=()
while (( $# )); do
    case "$1" in
        --check|--continue|--abort|--rollback|--patches) ACTION="${1#--}"; OPTS+=("$1") ;;
        --dry-run) DRY=true; OPTS+=("$1") ;;
        --yes|-y) YES=true; OPTS+=("$1") ;;
        --no-test) TEST=false; OPTS+=("$1") ;;
        --to) TO="${2:-}"; [[ -n "$TO" && "$TO" != -* ]] || fail "--to needs a tag or commit"; shift ;;
        all) SHELLS+=(serpantinum inir) ;;
        serpantinum|inir) SHELLS+=("$1") ;;
        vitreus) fail "Vitreus is updated with bundle/vitreus/install_vitreus.sh from the porting guide" ;;
        -h|--help) sed -n '2,/^set /p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) fail "unknown argument: $1 (--help shows the usage)" ;;
    esac
    shift
done
[[ "$ACTION" == check && ${#SHELLS[@]} -eq 0 ]] && SHELLS=(serpantinum inir)
(( ${#SHELLS[@]} )) || { "$0" --help; exit 1; }
[[ -z "$TO" || ${#SHELLS[@]} -eq 1 ]] || fail "--to works with one shell at a time"
for c in git jq rsync curl tar sha256sum python3; do command -v "$c" >/dev/null || fail "missing command: $c"; done

if (( ${#SHELLS[@]} > 1 )); then
    rc=0
    for s in "${SHELLS[@]}"; do "$0" "${OPTS[@]}" "$s" || rc=$?; done
    exit "$rc"
fi

mkdir -p "$ROOT"
exec 9>"$ROOT/lock"; flock -n 9 || fail "another update is running"
trap on_exit EXIT
trap 'exit 130' INT TERM

use "${SHELLS[0]}"
[[ -d "$QS" && ( "$SH" == serpantinum && -f "$QS/Shell.qml" || "$SH" == inir && -f "$QS/inir/shell.qml" ) ]] || fail "$SH is not installed"
[[ ! -f "$W/half-way" || "$ACTION" == rollback ]] || fail "$SH: the last update was cut off half way: run --rollback $SH first"
case "$ACTION" in
    check)    check ;;
    continue) resume ;;
    abort)    g worktree remove --force "$W/merge" 2>/dev/null || true; rm -rf "$W/merge" "$W/pending" "$W/conflicts" "$W/stage"; g worktree prune; say "$SH: forgotten, nothing live was changed" ;;
    rollback) BEFORE="$(active_sub)"; $TEST && { can_test || TEST=false; }; roll_back; go_back_to "$BEFORE" ;;
    patches)  [[ -f "$W/state.json" ]] || { fetch_upstream; init_repo; }; record_live >&2; g diff --no-renames "$(upstream_base)" dusky ;;
    *)        update ;;
esac
