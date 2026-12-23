# Vitreus Troubleshooting & Diagnostics Guide

Root causes, patches and verification for all issues specific to **Vitreus** on Dusky Linux. All source patches are applied by [`bundle/vitreus/dusky_patches.py`](../../bundle/vitreus/dusky_patches.py).

---

## Issue Quick Navigation

* [V-01: Not a Quickshell Shell](#v-01-not-a-quickshell-shell)
* [V-02: Upstream Installer Takes Over the Desktop](#v-02-upstream-installer-takes-over-the-desktop)
* [V-03: Shell Reads a Stale Wallpaper from awww](#v-03-shell-reads-a-stale-wallpaper-from-awww)
* [V-04: Second Palette Engine and a Stronger Accent](#v-04-second-palette-engine-and-a-stronger-accent)
* [V-05: Second Wallpaper Picker and Wallpaper Owner](#v-05-second-wallpaper-picker-and-wallpaper-owner)
* [V-06: Files and Border Colours Written into Hyprland](#v-06-files-and-border-colours-written-into-hyprland)
* [V-07: GTK Skin Overwrites Matugen's GTK CSS](#v-07-gtk-skin-overwrites-matugens-gtk-css)
* [V-08: hypridle Killed and Restarted Outside systemd](#v-08-hypridle-killed-and-restarted-outside-systemd)
* [V-09: Built-In Updater Removes the Port](#v-09-built-in-updater-removes-the-port)
* [V-10: Two Polkit Agents](#v-10-two-polkit-agents)
* [V-11: Lock Screen Ended by Hyprland or by a Shell Switch](#v-11-lock-screen-ended-by-hyprland-or-by-a-shell-switch)
* [V-12: Scenes Respawn or Leave Hyprland Gaps Behind](#v-12-scenes-respawn-or-leave-hyprland-gaps-behind)
* [V-13: Desktop Right Click Dies After a Wallpaper Change](#v-13-desktop-right-click-dies-after-a-wallpaper-change)
* [V-14: Super + V Opens the App Search](#v-14-super--v-opens-the-app-search)
* [V-15: Alt + 9 Also Stops Notifications and the Launcher](#v-15-alt--9-also-stops-notifications-and-the-launcher)

For the status table see [00_VITREUS_ISSUE_TRACKER.md](00_VITREUS_ISSUE_TRACKER.md).

---

## V-01: Not a Quickshell Shell

* **Status:** `[FIXED]`
* **Severity:** High
* **Affected Components:** `dusky_shell_switch.sh`, `smart_*.sh`, `osd_router.sh`
* **Symptoms:** Quickshell tools, process patterns and QML fixes do not apply.

### Root Cause Analysis
Vitreus is a set of `.plm` scenes run by `pleamar`, one process per scene, each under a respawning keeper. There is no QML, no `quickshell` process and no `qs ipc`.

### Solution
- `apply_vitreus`, `kill_vitreus_all` and `start_vitreus_scene` in `dusky_shell_switch.sh`.
- Dispatchers send `pleamar --say <scene> ...`.
- `vitreus` was added to `is_quickshell_shell` in `osd_router.sh`, which means "this shell shows its own OSD".

### Verification
```bash
~/user_scripts/hypr/dusky_shell_switch.sh --vitreus; sleep 5
pgrep -fc '[p]leamar --scene'       # 4 or 5
pgrep -xc waybar; pgrep -xc mako    # 0 and 0
```

---

## V-02: Upstream Installer Takes Over the Desktop

* **Status:** `[FIXED]`
* **Severity:** Critical
* **Affected Components:** upstream `install.sh`, `vitreus-update`
* **Symptoms:** It rewrites Hyprland, hypridle, display manager, terminal and default-app settings.

### Root Cause Analysis
Upstream expects to be the only desktop. Its installer edits `hyprland.lua` and `hypridle.conf`, sets up SDDM, a terminal, shell rc files and default applications, and adds its own keybinds and autostart. Every one of these belongs to Dusky.

### Solution
`bundle/vitreus/install_vitreus.sh` takes only the shell and its runtime from pinned revisions, patches a staged copy, checks that the scenes load, then copies it into place.

### Verification
```bash
ls ~/.config/hypr | grep -c vitreus            # 0
grep -rl vitreus ~/.config/hypr | wc -l       # 0
```

---

## V-03: Shell Reads a Stale Wallpaper from awww

* **Status:** `[FIXED]`
* **Severity:** High
* **Affected Components:** `vitreus.luau`, `lockscreen/lockscreen.luau`, `bin/vitreus-keep`
* **Symptoms:** Lens, lock picture and colours belong to an old image.

### Root Cause Analysis
Vitreus watches `~/.cache/awww` and asks `awww query`. In Dusky the wallpaper is drawn by `skwd-wall`; `awww` only knows the last image it was given, and never a video or a Wallpaper Engine scene.

### Solution
The Matugen template stores the picture's path next to the colours. A shim named `awww`, visible to Vitreus only, answers `query` from it. Both watchers follow `~/.cache/dusky-vitreus`, and `themes_refresh` reads the wallpaper again.

### Verification
```bash
skwd-helm current --json | jq -r '.outputs[0].path'
pleamar --say vitreus "get wp_name"      # same file, or the still of a video
```

---

## V-04: Second Palette Engine and a Stronger Accent

* **Status:** `[FIXED]`
* **Severity:** Medium
* **Affected Components:** `iris` calls in `vitreus.luau`, `iris.json`
* **Symptoms:** Accent differs from Dusky's borders and apps.

### Root Cause Analysis
Vitreus derives its palette with its own tool, Iris, so its accent differed from the one Matugen gives to every other application. Even with Matugen's colours, the default intensity `bold` changed the accent (`#00ded2` became `#00c4b9`).

### Solution
The `iris` shim prints Matugen's palette. The installer seeds `iris.json` with `"intensity": "medium"`. On an existing setup: `pleamar --say vitreus "emit iris_int_set 1"`.

### Verification
```bash
jq -r .accent ~/.cache/dusky-vitreus/palette.json
jq -r .mint ~/.local/share/pleamar/vitreus/palette.json   # equal
```

---

## V-05: Second Wallpaper Picker and Wallpaper Owner

* **Status:** `[FIXED]`
* **Severity:** High
* **Affected Components:** `wp_apply` and `wp_picker_toggle` in `vitreus.luau`
* **Symptoms:** Its picker sets images behind `skwd-wall`'s back.

### Root Cause Analysis
Vitreus has a picker of its own and sets images with `awww img`. `skwd-wall` would not know, Matugen would not run, and two programs would draw the wallpaper.

### Solution
`wp_apply` hands the path to `skwd-helm apply`; `wp_picker_toggle` starts `skwd-wall-v2`.

### Verification
```bash
pleamar --say vitreus "emit wp_picker_toggle"; sleep 2
pgrep -x skwd-wall-v2 && skwd-helm ui close
```

---

## V-06: Files and Border Colours Written into Hyprland

* **Status:** `[FIXED]`
* **Severity:** Medium
* **Affected Components:** `vitreus.luau`
* **Symptoms:** `vitreus_*.lua` appear in `~/.config/hypr`; borders change.

### Root Cause Analysis
The shell copies three generated Lua files into `~/.config/hypr` and sends its border colour live, which overrides Matugen's `hyprland-colors.lua` until the next reload.

### Solution
The copies and the border colour are patched out. The gap rule for the bar is still sent live.

### Verification
```bash
ls ~/.config/hypr/vitreus_* 2>/dev/null     # nothing
hyprctl configerrors                         # empty
```

---

## V-07: GTK Skin Overwrites Matugen's GTK CSS

* **Status:** `[FIXED]`
* **Severity:** High
* **Affected Components:** `logic/gtk_skin.luau`
* **Symptoms:** `gtk-3.0` / `gtk-4.0` CSS replaced.

### Root Cause Analysis
The GTK skin is on by default and writes into `~/.config/gtk-3.0` and `gtk-4.0`, the files Matugen owns (same class as I-05).

### Solution
Default set to off, `gtk-skin.json` seeded with `{"on": false}`, and the write itself removed, so the switch in Settings has no effect on the files.

### Verification
```bash
sha256sum ~/.config/gtk-4.0/gtk.css    # before
~/user_scripts/hypr/dusky_shell_switch.sh --vitreus; sleep 5
sha256sum ~/.config/gtk-4.0/gtk.css    # unchanged (same wallpaper)
```

---

## V-08: hypridle Killed and Restarted Outside systemd

* **Status:** `[FIXED]`
* **Severity:** High
* **Affected Components:** `logic/idle.luau`
* **Symptoms:** `hypridle.service` stops, a stray process runs instead.

### Root Cause Analysis
On its first start the module runs `pkill -x hypridle` and starts it again with `setsid`. systemd sees its service stop, and the new process belongs to nobody.

### Solution
The restart is patched out. Idle times are changed in Dusky's `hypridle.conf`.

### Verification
```bash
systemctl --user is-active hypridle    # active
pgrep -xc hypridle                     # 1
```

---

## V-09: Built-In Updater Removes the Port

* **Status:** `[FIXED]`
* **Severity:** Critical
* **Affected Components:** `logic/updates.luau`
* **Symptoms:** An update from Settings would drop all patches.

### Root Cause Analysis
The updater compares with upstream and runs its installer: V-02 again, plus the loss of every patch (same class as S-07).

### Solution
A `MANAGED` flag stops check, apply and announcement. Settings shows "Managed by Dusky: update with install_vitreus.sh".

### Verification
```bash
grep -c 'MANAGED' ~/.config/pleamar/shells/vitreus/logic/updates.luau    # 4
```

---

## V-10: Two Polkit Agents

* **Status:** `[FIXED]`
* **Severity:** Low
* **Affected Components:** polkit agent of the main scene
* **Symptoms:** The log shows Vitreus's agent failing at start.

### Root Cause Analysis
Only one agent can register per session. Dusky's is already there, so Vitreus's exits and is retried a few times.

### Solution
No change. Password dialogs are Dusky's in every shell.

### Verification
```bash
systemctl --user is-active dusky_polkit
```

---

## V-11: Lock Screen Ended by Hyprland or by a Shell Switch

* **Status:** `[FIXED]`
* **Severity:** Critical
* **Affected Components:** `lockscreen/`, `dusky_shell_switch.sh`, `smart_lock.sh`
* **Symptoms:** The lock closes at once, or a switch leaves the session locked with no lock screen.

### Root Cause Analysis
Two separate traps:
1. Without a swapchain of its own the lock surface is not accepted by Hyprland, which ends the lock.
2. Under `ext-session-lock`, killing the locker keeps the session locked, with nothing to type into.

### Solution
- The scene is started with `PLEAMAR_SWAPCHAIN=1`.
- `kill_vitreus_all` asks `get locked` first and exits with code 1 while it is `true`.
- `smart_lock.sh` checks that the lock is really on, otherwise it starts `hyprlock`.

### Verification
See the self-unlocking test in [02_IPC_AND_COMMANDS_REFERENCE.md](../02_IPC_AND_COMMANDS_REFERENCE.md#3-lock-screen-lockscreen). While locked, `dusky_shell_switch.sh --dusky` must return 1.

---

## V-12: Scenes Respawn or Leave Hyprland Gaps Behind

* **Status:** `[FIXED]`
* **Severity:** High
* **Affected Components:** `kill_vitreus_all` in `dusky_shell_switch.sh`
* **Symptoms:** Scenes return after a kill; frame-bar gaps or stopped hypridle remain.

### Root Cause Analysis
`vitreus-keep` restarts a scene that dies, so killing `pleamar` alone does nothing. The keeper restores Hyprland's gaps in its `TERM` handler, which `KILL` skips. Caffeine stops `hypridle.service` and counts on the shell to start it again.

### Solution
`TERM` to keepers, then to scenes, up to 2 seconds to finish, `KILL` for the rest. If `vitreus-inhibit` was running, `hypridle.service` is started. Finally `hyprctl reload config-only`.

### Verification
```bash
pleamar --say vitreus "emit bar_pick_pos 1" "emit caf_for 0"; sleep 3
~/user_scripts/hypr/dusky_shell_switch.sh --dusky; sleep 2
pgrep -fc '[p]leamar --scene'              # 0
systemctl --user is-active hypridle        # active
hyprctl workspacerules -j | jq length      # no rule left from Vitreus
# back to the island bar the next time Vitreus runs: emit bar_pick_pos 0
```

---

## V-13: Desktop Right Click Dies After a Wallpaper Change

* **Status:** `[FIXED]`
* **Severity:** Medium
* **Affected Components:** `wptrans/wptrans.plm`
* **Symptoms:** The widget editor no longer opens.

### Root Cause Analysis
The surface that hears the right click was on the `background` layer, above the wallpaper only because it started later. Surfaces on one layer are stacked in the order they are created, and `skwd-wall` makes a new one when the wallpaper changes type or its process restarts. The new surface then covered `wptrans` and took the click.

### Solution
```diff
- surface { ... level: background; ... }
+ surface { ... level: bottom; ... }
```
`bottom` is always above `background`. The clock and widgets start later and stay above it.

### Verification
Change the wallpaper, right-click the empty desktop, then:
```bash
pleamar --say desktopedit "get open"         # true
pleamar --say desktopedit "fact open false"
```

---

## V-14: Super + V Opens the App Search

* **Status:** `[FIXED]`
* **Severity:** Medium
* **Affected Components:** `smart_clipboard.sh`
* **Symptoms:** The launcher opens without clipboard history.

### Root Cause Analysis
Clipboard mode is the launcher with `^` as the first character. The launcher empties its field while it opens, so a `^` sent together with the open command was erased.

### Solution
```bash
pleamar --say vitreus "emit launch_toggle" "wait panel == launch 2s" "emit launch_hint 3"
```
If the launcher is already open, the same shortcut closes it.

### Verification
```bash
~/user_scripts/hypr/smart_clipboard.sh; sleep 1
pleamar --say vitreus "get lq" "get panel"     # ^ and launch
```

---

## V-15: Alt + 9 Also Stops Notifications and the Launcher

* **Status:** `[FIXED]`
* **Severity:** Medium
* **Affected Components:** `smart_bar_toggle.sh`
* **Symptoms:** Nothing owns `org.freedesktop.Notifications` while the bar is hidden.

### Root Cause Analysis
The first version stopped the main scene to hide the bar. That scene is also the notification server, launcher and OSD.

### Solution
The dispatcher toggles Vitreus's auto-hide. The bar returns when the pointer reaches its edge.

### Verification
```bash
~/user_scripts/hypr/smart_bar_toggle.sh
pleamar --say vitreus "get bar_ah"             # true
busctl --user status org.freedesktop.Notifications | grep Comm   # pleamar
```
