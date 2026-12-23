# Global & System Troubleshooting Guide

This document details cross-cutting system defects, power/sleep lifecycle traps, Wayland protocol conflicts, and Hyprland integration solutions affecting all shells.

---

## G-01: Quickshell Quits After Prolonged Laptop Lid Close

* **Status:** `[FIXED]`
* **Affected Components:** Laptop lid switch, sleep/suspend lifecycle, `serpantinumd`, Hyprland `keybinds.lua`
* **Symptoms:**
  - Closing the laptop lid for an extended period (suspend/sleep) causes Quickshell to disappear completely.
  - Upon unlocking or opening the lid, the desktop is empty (no top bar, no dock, no widgets).
  - `ps aux | grep quickshell` returns empty.

### Root Cause Analysis
Two distinct root causes trigger this failure:
1. **Wayland `ext-session-lock-v1` Protocol Collision:**
   - On lid close, `keybinds.lua` was executing both `smart_lock.sh` (which invokes Quickshell's `WlSessionLock`) AND `loginctl lock-session` (which causes `hypridle` to launch `hyprlock`).
   - According to the Wayland `ext-session-lock-v1` specification, **only one client may hold a session lock at any time**. When a second client calls `get_ext_session_lock`, the Wayland compositor is mandated to raise a fatal protocol error and terminate the client immediately.
   - Hyprland terminated Quickshell with a protocol error when `hyprlock` launched alongside it.
2. **Missing Watchdog / Single-Run Daemon:**
   - In `serpantinumd`, Quickshell was run inside a single wait loop. If Quickshell exited for any reason (DPMS display power-off, suspend/resume GPU re-initialization), `serpantinumd` exited immediately.
   - Neither `serpantinumd` nor Hyprland had a wake-up watchdog to ensure the shell was re-spawned upon resume.

### Solution & Remediation
1. **Decouple Lid Switch Lock in `~/.config/hypr/edit_here/source/keybinds.lua`:**
   Delegate session locking solely to `loginctl lock-session`. Hypridle coordinates the screen lock cleanly without concurrent lock invocations.
   ```lua
   hl.bind(
       "switch:on:Lid Switch",
       function()
           hl.exec_cmd("pidof hyprlock || loginctl lock-session")
       end,
       { description = "Lock Session on Lid Close", locked = true }
   )
   ```
2. **Add Shell Watchdog on Lid Wake (`switch:off:Lid Switch`):**
   When the lid is opened, wake the display and immediately ensure the active shell is alive:
   ```lua
   hl.bind(
       "switch:off:Lid Switch",
       function()
           hl.dispatch(hl.dsp.dpms({ action = "enable" }))
           hl.exec_cmd("brightnessctl -r")
           hl.exec_cmd(os.getenv("HOME") .. "/user_scripts/hypr/dusky_shell_switch.sh --ensure-running")
       end,
       { description = "Wake Display & Ensure Active Shell on Lid Open", locked = true }
   )
   ```
3. **Resilient Respawn Loop in `~/.local/bin/serpantinumd`:**
   Wrap Quickshell invocation in a persistent loop that only terminates when explicitly stopped:
   ```bash
   while [ "$CLEANUP_DONE" = false ]; do
       setsid quickshell -p "$MAIN_QML" </dev/null >/dev/null 2>&1 9>&- &
       QS_PID=$!
       while kill -0 "$QS_PID" 2>/dev/null; do
           wait "$QS_PID" 2>/dev/null
       done
       [ "$CLEANUP_DONE" = true ] && break
       sleep 1
   done
   ```
4. **Implement `--ensure-running` in `~/user_scripts/hypr/dusky_shell_switch.sh`:**
   Checks if the active shell process (`quickshell`, `qs`, or `waybar`) is running. If absent, respawns the designated shell cleanly.

### Testing & Verification
```bash
# 1. Verify syntax
luac -p ~/.config/hypr/edit_here/source/keybinds.lua

# 2. Test ensure-running when shell is dead
pkill -9 -f "^([^ ]*/)?(quickshell|qs) .*quickshell/([^ ]*/)?[sS]hell\.qml"
~/user_scripts/hypr/dusky_shell_switch.sh --ensure-running
sleep 2
ps aux | grep -E "quickshell|qs" | grep -v grep
```

---

## G-02: Hyprland Keybinding Collisions & Duplicate Binds

* **Status:** `[FIXED]`
* **Affected Components:** `~/.config/hypr/edit_here/source/keybinds.lua`, `bundle/templates/hyprland_keybinds_snippet.lua`
* **Symptoms:**
  - Pressing `SUPER + SPACE`, `ALT + SPACE`, `SUPER + M`, or `SUPER + V` launches multiple conflicting utilities simultaneously (e.g. both Rofi and Serpantinum launcher).
  - `hyprctl binds` lists the same shortcut bound multiple times.

### Root Cause Analysis
Dusky Linux ships default bindings in `~/.config/hypr/source/keybinds.lua`. When multi-shell dispatchers are merged into `edit_here/source/keybinds.lua` using `hl.bind()` without first unbinding the previous shortcut, Hyprland registers BOTH bindings. In Hyprland, multiple bindings on the same key trigger sequentially.

### Solution & Remediation
Prepend `pcall(hl.unbind, ...)` before each `hl.bind()` call in all snippets and configurations. Wrap in `pcall` so that if the binding does not exist, it fails silently without aborting config loading:
```lua
-- Universal Control Center (Super + Space)
pcall(hl.unbind, "SUPER + SPACE")
pcall(hl.unbind, "SUPER, SPACE")
hl.bind(
    "SUPER + SPACE",
    hl.dsp.exec_cmd(dusky_scripts .. "hypr/smart_control_center.sh"),
    { description = "System Menu", submap_universal = true }
)
```

---

## G-03: Missing Matugen Input Templates

* **Status:** `[FIXED]`
* **Affected Components:** `~/.config/matugen/config.toml`, `bundle/templates/`
* **Symptoms:**
  - Running `matugen image <wallpaper>` fails with an error:
    `Error: Template input file does not exist: ~/.config/matugen/templates/current-wallpaper.txt` or `shell-switcher.css`.

### Root Cause Analysis
The Matugen configuration snippet in `templates/matugen_config_snippet.toml` registered `[templates.serpantinum_wallpaper]` and `[templates.shell_switcher]`, pointing to input files in `~/.config/matugen/templates/`. However, those two input template files were omitted from the bundle repository, causing fresh installations to fail validation.

### Solution & Remediation
1. Added `current-wallpaper.txt` and `shell-switcher.css` to `bundle/templates/`.
2. Updated `safe_config_merger.py` to automatically copy all template files from `bundle/templates/` into `~/.config/matugen/templates/` and `~/.config/quickshell/assets/matugen/templates/` before appending `config.toml`.

---

## G-04: `sync_wallpaper.sh` Reading Stale Wallpaper

* **Status:** `[FIXED]`
* **Affected Components:** `~/user_scripts/hypr/sync_wallpaper.sh`, `bundle/scripts/sync_wallpaper.sh`
* **Symptoms:**
  - Running `sync_wallpaper.sh` without arguments reverts the wallpaper to an older image or writes stale tokens to Matugen.
  - The desktop wallpaper flickers unnecessarily.

### Root Cause Analysis
`sync_wallpaper.sh` read `~/.config/dusky/settings/dusky_theme/dark_wal` as its primary fallback. If the user changed wallpaper via `skwd-wall-v2` or `skwd-wall-still`, `dark_wal` was not updated, causing the script to reapply the outdated wallpaper.

### Solution & Remediation
1. Prioritize active running process inspection:
   ```bash
   CURRENT_RUNNING="$(ps aux 2>/dev/null | grep "[s]kwd-wall-still" | grep -oP '/home/[^ "]+' | head -n 1 || true)"
   ```
2. Query `awww query` and `~/.cache/current_wallpaper` before checking `dark_wal`.
3. Add anti-flicker guard: check if `skwd-wall-still` is already displaying the target image; if so, skip relaunching.

---

## G-05: Shell Not Autostarting After Reboot

* **Status:** `[FIXED]`
* **Affected Components:** `~/.config/hypr/edit_here/source/autostart.lua`
* **Symptoms:**
  - After rebooting, the system launches in plain Dusky with Waybar, even if the user was using Serpantinum or iNiR before rebooting.

### Root Cause Analysis
The shell state is preserved in `~/.local/state/dusky/active_subshell`, and `dusky_shell_switch.sh --autostart` exists to restore it. However, on fresh installations, this command was not registered in `autostart.lua`.

### Solution & Remediation
Ensure `autostart.lua` includes:
```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("$HOME/user_scripts/hypr/dusky_shell_switch.sh --autostart")
end)
```
Remove or comment out a `waybar_toggle.sh` line in the same block: for Dusky the switcher starts Waybar itself, and with another shell active Waybar would appear next to it.

---

## G-06: Workspace Switcher Drops Focus to Workspace 2

* **Status:** `[FIXED]`
* **Affected Components:** `dusky_shell_switcher.py`, `dusky_shell_switch.sh`
* **Symptoms:**
  - Selecting a shell in the GTK switcher menu changes the active workspace from 1 to 2.

### Root Cause Analysis
With Hyprland's `focus_on_close = 0`, destroying full-screen layer-shell surfaces transfers focus to the next available surface (Workspace 2). Additionally, legacy `hyprctl dispatch workspace N` fails on Hyprland 0.55+ with a Lua parse error.

### Solution & Remediation
1. Pre-capture active workspace in `dusky_shell_switcher.py` before unmapping.
2. Emit modern Lua commands in `dusky_shell_switch.sh`:
   `hyprctl dispatch "hl.dsp.focus({ workspace = \"${TARGET_WS}\" })"`
3. Execute deferred focus pulses at 150ms, 500ms, and 1000ms.

---

## G-07: Ghost Shells Running Simultaneously (`qs` vs `quickshell`)

* **Status:** `[FIXED]`
* **Affected Components:** `dusky_shell_switch.sh`
* **Symptoms:**
  - Waffle (iNiR) and Serpantinum bars and docks appear on screen at the same time.

### Root Cause Analysis
iNiR executes via `/usr/bin/qs`, while Serpantinum executes via `quickshell`. Standard `pkill -f quickshell.*inir` missed the `/usr/bin/qs` binary.

### Solution & Remediation
All teardown routines in `dusky_shell_switch.sh` use dual-matching patterns:
```bash
# Tied to the program that runs (G-10)
pkill -9 -f "^([^ ]*/)?(inir-shell |(quickshell|qs) .*quickshell/inir)" 2>/dev/null || true
pkill -9 -f "^([^ ]*/)?(quickshell|qs) .*quickshell/([^ ]*/)?[sS]hell\.qml" 2>/dev/null || true
```

---

## G-08: Shell Switch Covers a Video Wallpaper with an Old Image

* **Status:** `[FIXED]`
* **Affected Components:** `~/user_scripts/hypr/sync_wallpaper.sh`, `bundle/scripts/sync_wallpaper.sh`
* **Symptoms:**
  - With a video or Wallpaper Engine wallpaper, switching to any shell shows an older static image.
  - Colours are generated from that older image.

### Root Cause Analysis
Every shell switch runs `sync_wallpaper.sh` without a path. It asked `awww query`, but `awww` only knows the last *image* it was given; videos and scenes are drawn by `skwd-wall`. The script then started `skwd-wall-still` with the old image, over the wallpaper that was playing.

### Solution & Remediation
1. Ask the owner first: `skwd-helm current --json`.
2. `static`: use its path, as before.
3. Anything else: use the still from `~/.cache/skwd-wall-v2/last-wallpaper.json` for the palette only. `skwd-wall-still` is not started, the `skwd` config is not touched, and colours are refreshed with `skwd-helm retheme`.
4. Right after login `skwd-walld` has not restored the wallpaper yet and has no answer. The script asks again every 0.5 s for up to 20 s while `skwd-walld.service` is active, instead of falling back to an old image. This matters as soon as a shell is autostarted (G-05).

### Verification
```bash
pgrep -x skwd-wall-vk                      # note the PID while a video is playing
~/user_scripts/hypr/sync_wallpaper.sh
pgrep -x skwd-wall-vk                      # same PID
pgrep -f skwd-wall-still                   # nothing
```

---

## G-09: Matugen Merge Appends Blocks That Already Exist

* **Status:** `[FIXED]`
* **Affected Components:** `bundle/scripts/safe_config_merger.py`
* **Symptoms:**
  - `--merge` fails validation and rolls back on a system where only some templates are configured.

### Root Cause Analysis
If one required `[templates.*]` key was missing, the merger appended the **whole** snippet. Blocks that were already there appeared twice, which is invalid TOML, so validation failed and everything was rolled back. `skwd_mini` was also not in the list of required keys, so it was never reported as missing.

### Solution & Remediation
`split_template_blocks()` cuts the snippet into its `[templates.*]` blocks, and only the missing ones are appended. New templates need no change in the merger's key list.

### Verification
```bash
python3 bundle/scripts/safe_config_merger.py --merge
python3 -c "import tomllib,os; print(len(tomllib.load(open(os.path.expanduser('~/.config/matugen/config.toml'),'rb'))['templates']))"
```

---

## G-10: Switching Shells Kills Editors That Have a Shell File Open

* **Status:** `[FIXED]`
* **Affected Components:** `dusky_shell_switch.sh`
* **Symptoms:**
  - An editor or terminal command with `~/.config/quickshell/Shell.qml`, a file under `quickshell/inir/`, or just a name such as `serpantinumd` or `skwd-mini-` in its command line dies on a shell switch. Unsaved work is lost.

### Root Cause Analysis
`pkill -9 -f "quickshell.*[sS]hell\.qml"` and `pkill -9 -f "quickshell.*inir"` match the whole command line of any program, for example `nvim ~/.config/quickshell/Shell.qml`.

### Solution & Remediation
Every pattern is anchored to the program that runs, see [01_UNIVERSAL_SWITCHER_ENGINE.md](../01_UNIVERSAL_SWITCHER_ENGINE.md#5-dual-binary-teardown-qs-vs-quickshell-process-isolation). `osd_router.sh` had the same loose check and stayed silent while such a file was open.

### Verification
```bash
tail -f ~/.config/quickshell/inir/shell.qml >/dev/null &    # stands in for an editor
~/user_scripts/hypr/dusky_shell_switch.sh --inir-ii; sleep 4
~/user_scripts/hypr/dusky_shell_switch.sh --dusky; sleep 2
kill -0 %1 && echo "still there"; kill %1
```

---

## G-11: Screen Does Not Lock When the Active Shell Has Crashed

* **Status:** `[FIXED]`
* **Severity:** Critical
* **Affected Components:** `smart_lock.sh`
* **Symptoms:**
  - `Super + M`, idle lock, lid close or suspend leaves the session open if Serpantinum, iNiR or Skwd Mini is not running or hangs.

### Root Cause Analysis
The script handed the request to the shell and ended. Nobody checked whether the session was locked. `inir` without a running shell even starts a new one and drops the request.

### Solution & Remediation
After asking the shell, the script waits for `hyprctl locked` to become `true`. If that does not happen, `hyprlock` starts.

### Verification
Use stand-ins for the lockers in a temporary `HOME` and `PATH`: a locker that answers, one that fails, one that hangs, one that claims success without locking. Only the first may end without `hyprlock`.

---

## G-12: Settings Files Half Written, Wallpaper Names with Spaces or Quotes Ignored

* **Status:** `[FIXED]`
* **Affected Components:** `sync_wallpaper.sh`, `dusky_shell_switch.sh`, `matugen_config_snippet.toml`
* **Symptoms:**
  - A shell can start with default settings after a switch.
  - A wallpaper such as `it's a wall.png` is not passed on to Serpantinum and iNiR.

### Root Cause Analysis
1. The JSON settings of the shells were truncated and rewritten in place, while the shell that was just starting read them.
2. Paths were pasted into Python source code, and spaces were stripped from saved paths.

### Solution & Remediation
Settings are written to a new file that replaces the old one in one step, only if something differs, and with the same permissions. Paths are passed as arguments. Only one sync runs at a time. `safe_config_merger.py --merge` corrects the matugen hook of existing installations.

---

## G-13: Screen Never Turns Off, Super+Esc Does Nothing in Dusky

* **Status:** `[FIXED]`
* **Affected Components:** `~/.config/hypr/hypridle.conf`, `smart_sidebar.sh`
* **Symptoms:**
  - The screen stays on after the idle time. `Super + Esc` does not leave fullscreen in Dusky.
  - `hyprctl dispatch dpms off` prints `error: ... ')' expected`.

### Root Cause Analysis
With a Lua config, `hyprctl dispatch` takes a Lua expression. The plain form is a syntax error, which hypridle and the script ignored.

### Solution & Remediation
```ini
on-timeout = hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })' || hyprctl dispatch dpms off
on-resume  = hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })' || hyprctl dispatch dpms on
```
`safe_config_merger.py --merge` changes these lines, then: `systemctl --user restart hypridle.service`.

---

## G-14: Shortcuts Without Effect After Upstream Changes

* **Status:** `[FIXED]`
* **Affected Components:** `smart_control_center.sh`, `smart_panel.sh`, `smart_sidebar.sh`
* **Symptoms:**
  - `Super + Space` does nothing in Dusky, `Super + Esc` does nothing in Waffle.

### Root Cause Analysis
Dusky replaced its D-Bus control center with `dusky_center`. Waffle has no `sidebarRight` surface, and `inir` reports no error for it.

### Solution & Remediation
Dusky opens `dusky_center`, Waffle its notification center. Serpantinum's `Alt + 9` had the same cause: [S-18](../serpantinum/troubleshooting/01_SERPANTINUM_ISSUES_AND_FIXES.md#s-18-alt9-does-nothing-screen-time-counted-twice).

---

## G-15: Switcher Leaves No Shell, or a Locked Session Without a Locker

* **Status:** `[FIXED]`
* **Affected Components:** `dusky_shell_switch.sh`
* **Symptoms:**
  - Choosing a shell that is not installed stops the running one and starts nothing.
  - A switch while Serpantinum, iNiR or Skwd Mini holds the screen lock leaves a locked session without a password field.
  - Two switches can overlap if the first takes longer than ten seconds.
  - Skwd Mini's weather timer runs on in every other shell, and fails every hour if no city is set.

### Solution & Remediation
The switcher checks the installation and the lock before it stops anything. The rules are listed in [01_UNIVERSAL_SWITCHER_ENGINE.md](../01_UNIVERSAL_SWITCHER_ENGINE.md#atomic-execution-guard). `--ensure-running` also starts a single missing Vitreus scene, for example the lock.
