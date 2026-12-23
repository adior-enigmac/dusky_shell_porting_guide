#!/usr/bin/env python3
"""dusky_patches.py SHELL_DIR - make a Vitreus tree a guest in Dusky.

Every patch is an exact replacement that must match once. If upstream changed the code around one of them, nothing at
all is written and the script says which patch no longer fits, so a half-patched shell is never deployed.
A tree that is patched already is left as it is.
"""
import sys
from pathlib import Path

MARK = "DUSKY"

PATCHES = [
    # (name, file, old, new)
    ("shim PATH", "bin/vitreus-keep",
     'export PATH="$HOME/.local/bin:$PATH"\nname=',
     '# DUSKY: the awww and iris shims (skwd-wall and matugen) come first, for the scenes started here only.\n'
     'export PATH="$(dirname "$(dirname "$(readlink -f "$0")")")/dusky-bin:$HOME/.local/bin:$PATH"\nname='),

    ("watch matugen (shell)", "vitreus.luau",
     '"tree wp 1000 ~cache/awww"',
     '"tree wp 1000 ~cache/dusky-vitreus"       -- DUSKY: matugen writes here on every wallpaper change'),
    ("watch matugen (lock)", "lockscreen/lockscreen.luau",
     '{ input = "tree wp 1000 ~cache/awww\\n" }',
     '{ input = "tree wp 1000 ~cache/dusky-vitreus\\n" --[[ DUSKY ]] }'),

    ("retheme re-reads the wallpaper", "vitreus.luau",
     "        if iris_last_wp then run_iris(iris_last_wp) else check_wallpaper() end\n",
     "        iris_last_wp = nil; check_wallpaper()       -- DUSKY: matugen's hook says `emit themes_refresh`: colours and picture anew\n"),

    ("wallpaper picks go to skwd-wall", "vitreus.luau",
     "local function wp_apply(path, how, started, hex, quiet)\n",
     "-- DUSKY: skwd-wall is the only one that sets the wallpaper (it runs matugen, which tells this shell).\n"
     "function dusky_wp(path, started, quiet)\n"
     "    if not quiet then exec_on_desktop(\"skwd-helm apply '\" .. path:gsub(\"'\", \"'\\\\''\") .. \"'\") end\n"
     "    if started then started() end\n"
     "end\n"
     "local function wp_apply(path, how, started, hex, quiet)\n"
     "    if dusky_wp then return dusky_wp(path, started, quiet) end\n"),

    ("wallpaper picker is skwd-wall-v2", "vitreus.luau",
     '    on("wp_picker_toggle", function()\n',
     '    on("wp_picker_toggle", function()\n'
     '        if dusky_wp then set_panel("none"); exec_on_desktop("skwd-wall-v2"); return end       -- DUSKY\n'),

    ("borders stay Dusky's", "vitreus.luau",
     "    if pal then local c = iris_fx.border_code(pal); parts[#parts + 1] = c; keep[#keep + 1] = c end\n",
     "    -- DUSKY: the window borders are matugen's (hyprland-colors.lua), only the room for the bar is sent.\n"),
    ("no vitreus_colors.lua in ~/.config/hypr", "vitreus.luau",
     '        run("cmp", { "-s", src, dst }, function(_, code) if code ~= 0 then run("cp", { "-f", src, dst }, function() end) end end)\n',
     "        -- DUSKY: not copied into ~/.config/hypr.\n"),
    ("no vitreus_hypr.lua in ~/.config/hypr", "vitreus.luau",
     '            run("cp", { "-f", d.data .. "/vitreus_hypr.lua", hypr .. "/vitreus_hypr.lua" }, function() end)\n',
     "            -- DUSKY: not copied into ~/.config/hypr.\n"),
    ("no vitreus_monitors.lua in ~/.config/hypr", "vitreus.luau",
     '        run("cp", { "-f", d.data .. "/vitreus_monitors.lua", hypr .. "/vitreus_monitors.lua" }, function() end)\n',
     "        -- DUSKY: not copied into ~/.config/hypr.\n"),

    ("right click stays above skwd-wall", "wptrans/wptrans.plm",
     "level: background; screens: each max 4; reserve: -1; keyboard: none }\n",
     "level: bottom; screens: each max 4; reserve: -1; keyboard: none }       // DUSKY: skwd-wall makes its surface anew, over an older one on `background`\n"),

    ("GTK skin off", "logic/gtk_skin.luau",
     "    local cfg = { on = true }\n",
     "    local cfg = { on = false }       -- DUSKY: GTK is themed by matugen\n"),
    ("GTK files never written", "logic/gtk_skin.luau",
     '            if code == 0 or code == 2 then run("cp", { "-f", src, target }, function() end) end\n',
     "            -- DUSKY: ~/.config/gtk-3.0 and gtk-4.0 are matugen's, never written from here.\n"),

    ("hypridle stays Dusky's", "logic/idle.luau",
     '            run("pkill", { "-x", "hypridle" }, function()\n'
     '                run("setsid", { "-f", "hypridle" }, function() end)\n'
     "            end)\n",
     "            -- DUSKY: hypridle.service and its times are Dusky's; it is not restarted from here.\n"),

    ("updater: check", "logic/updates.luau",
     "    local function check(after)\n        if A.busy then return end\n",
     "    local function check(after)\n        if A.busy then return end\n"
     "        -- DUSKY: an update would take these patches away. Updated with the porting guide's install_vitreus.sh.\n"
     "        if MANAGED then fact.about_behind = 0; busy(false, \"Managed by Dusky: update with install_vitreus.sh\"); if after then after() end; return end\n"),
    ("updater: apply", "logic/updates.luau",
     "    local function do_update(resume)\n",
     "    local function do_update(resume)\n        if MANAGED then return end       -- DUSKY\n"),
    ("updater: announce", "logic/updates.luau",
     "    local function announce()\n",
     "    local function announce()\n        if MANAGED then return end       -- DUSKY\n"),
    ("updater: flag", "logic/updates.luau",
     "    local A = { busy = false, dir = nil,",
     "    local MANAGED = true       -- DUSKY\n    local A = { busy = false, dir = nil,"),
]


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    root = Path(sys.argv[1])
    texts, problems = {}, []
    if (root / ".dusky-patched").exists():
        print("already patched:", root)
        return
    for name, rel, old, new in PATCHES:
        path = root / rel
        if rel not in texts:
            if not path.is_file():
                problems.append(f"{name}: {rel} is missing")
                continue
            texts[rel] = path.read_text(encoding="utf-8")
        found = texts[rel].count(old)
        if found != 1:
            problems.append(f"{name}: expected 1 match in {rel}, found {found}")
            continue
        texts[rel] = texts[rel].replace(old, new)
    if problems:
        sys.exit("nothing written, these patches no longer fit:\n  " + "\n  ".join(problems))
    for rel, text in texts.items():
        (root / rel).write_text(text, encoding="utf-8")
    (root / ".dusky-patched").write_text("\n".join(p[0] for p in PATCHES) + "\n", encoding="utf-8")
    print(f"applied {len(PATCHES)} patches to {len(texts)} files")


if __name__ == "__main__":
    main()
