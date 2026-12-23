# Serpantinum Shell Issue Tracker

This document maintains an active record of all tracked bugs, quirks, and regressions specific to **Serpantinum** within the Dusky Linux multi-shell ecosystem.

---

## Status Legend
* `[FIXED]`: Fully root-caused, patched in the codebase/scripts, and verified live.
* `[WORKAROUND]`: Documented temporary workaround while waiting for upstream resolution.
* `[INVESTIGATING]`: Actively under diagnosis.

---

## Issue Registry

| Issue ID | Severity | Component | Symptom | Status | Resolution | Detailed Diagnostic |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **S-01** | Medium | `Clipboard.qml` | Image previews collapsed to 52px; window too small | `[FIXED]` | Defaulted `itemExpanded` to `true` for images; dynamic `s(250)` row height | [Diagnostic S-01](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-01-clipboard-image-preview-collapsed-by-default) |
| **S-02** | High | `settings.json` / Theme | `TypeError: Property 'trim' ...` breaks Matugen | `[FIXED]` | Keep wallpaper as string path; fixed `jq` filter in switcher | [Diagnostic S-02](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-02-settingsjson-wallpaper-object-breaks-matugen-theming) |
| **S-03** | Medium | Process Management | Upstream `Shell.qml` casing fails process teardown | `[FIXED]` | Applied case-insensitive regex `[sS]hell\.qml` across all scripts | [Diagnostic S-03](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-03-upstream-entry-point-casing-shellqml-vs-shellqml) |
| **S-04** | Low | `Clipboard.qml` | Escape key ignored when list item is focused | `[FIXED]` | Added window-level `Keys.onEscapePressed` to root `PanelWindow` | [Diagnostic S-04](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-04-clipboard-window-escape-key-handling) |
| **S-05** | Medium | `Controllers/*.qml` | LayerShell crash when focused screen is null | `[FIXED]` | Added fallback chain to `Quickshell.screens[0]` | [Diagnostic S-05](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-05-null-screen-fallback-in-overlay-controllers) |
| **S-06** | High | `serpantinumd` | Shell quits on lid close / display sleep | `[FIXED]` | Wrapped Quickshell in supervision loop + `--ensure-running` watchdog | [Diagnostic S-06](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-06-serpantinum-daemon-watchdog--sleep-recovery) |
| **S-07** | Critical | `Updater.qml` / `AboutTab.qml` | Upstream update notification triggers `install.sh` wipeout | `[FIXED]` | Neutered updater loop, silenced notifications, disabled update button with Dusky badge | [Diagnostic S-07](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-07-upstream-updater-overwrite-trap--permanent-neutralization) |
| **S-08** | Medium | Upstream 2.3.1 Merge | Qt binding loops, corner overlap & multi-bluetooth shader limits | `[FIXED]` | Cherry-picked GlassFill, BarModule, Floating, and 16-beam shader; bumped version to 2.3.1 | [Diagnostic S-08](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-08-upstream-231-safe-improvements-cherry-pick--synchronization) |
| **S-09** | Critical | Hyprland 0.57.2 IPC | Bar workspace counter broken (empty workspace names in Hyprland 0.57.2); legacy dispatches throw Lua syntax errors | `[FIXED]` | Built `HyprlandState.qml` singleton with real-time `.socket2.sock` listener (`hypr_event_stream.py`), strict Lua dispatches, and ground-truth workspace occupancy tracking | [Diagnostic S-09](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-09-hyprland-0572-empty-workspace-names--lua-dispatch-syntax-overhaul) |
| **S-10** | High | Python 3.15 Runtime | Serpantinum helper daemons fail when invoked under Python 3.15 due to missing site-packages (`psutil`, `jeepney`, `requests`, `pyyaml`, `setproctitle`) | `[FIXED]` | Installed Python 3.15 wheels for missing libraries; hardened scripts to run under both system 3.14 and `/usr/local` 3.15 | [Diagnostic S-10](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-10-python-315-early-upgrade-compatibility--c-extension-wheel-provisioning) |
| **S-11** | High | Keybinds / Hyprland | `SUPER + ESC` (Quickactions sidebar), `SUPER + V` (Clipboard), and shell shortcuts lost after Hyprland backup/update | `[FIXED]` | Safely re-merged smart dispatchers snippet into `~/.config/hypr/edit_here/source/keybinds.lua` using `safe_config_merger.py` | [Diagnostic S-11](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-11-multi-shell-hyprland-keybindings-restoration--super--esc-fix) |
| **S-12** | Medium | Dock / QML Warnings | Quickactions dock calls non-existent `app_fetcher.py`; `Clipboard.qml` generates `Keys property is not an Item` warning; missing wallpaper blur caches | `[FIXED]` | Rewrote `quickactions/actions/Dock.qml` to bind directly to `Config.dock.apps` + `DesktopEntries`; moved `Keys.onEscapePressed` inside `container`; updated `sync_wallpaper.sh` cache sync | [Diagnostic S-12](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-12-dock-obsolete-script-call-clipboard-keys-warning--wallpaper-cache-sync) |
| **S-13** | High | Dock / Smart Autohide | Dock permanently visible over open windows despite `"smartAutohide": true` on Hyprland 0.57.2 | `[FIXED]` | Routed `DockWindowState.qml` through `HyprlandState.isOccupied(activeIndex)` & `HyprlandState.hasFullscreen`; added reactive listeners | [Diagnostic S-13](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-13-dock-smart-autohide-failing-on-hyprland-0572) |
| **S-14** | High | OSD / Audio & Brightness Notifications | Volume and brightness keys spawn notification popups, play alert chimes (`Sine.wav`), and flood notification history on every click | `[FIXED]` | Suppressed desktop notification dispatch in `osd_router.sh` when Quickshell is active; filtered synthetic OSD notifications in `NotificationManager.qml` | [Diagnostic S-14](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-14-volume-and-brightness-keys-triggering-redundant-notifications-and-sound-effects) |
| **S-15** | High | Matugen / `ThemeBackend.qml` | Serpantinum stuck on stale teal theme instead of matching system Matugen palette | `[FIXED]` | Restored `[templates.serpantinum_quickshell]` & `[templates.serpantinum_wallpaper]` in `~/.config/matugen/config.toml`; replaced internal `Matugen.generate(...)` calls in `ThemeBackend.qml` and `ThemeTabState.qml` with passive `matugenColorsWatcher.reload()` and `qs_matugen_colors.json` → `qs_colors.json` sync | [Diagnostic S-15](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-15-matugen-palette-desync--internal-overwrite) |
| **S-16** | High | Upgrade 2.3.0 → 2.7.4 | New Rust daemons required (`serpantinum-core`, `serpantinum-audio`, `serpantinum-gamma`); `Shell.qml` root path layout; Hyprland 0.57.2 & `WallpaperEngine` integration | `[FIXED]` | Installed pinned Rust daemons (`0.12.0`/`0.4.2`/`0.7.1`) to `~/.local/bin/`; adapted `bin/serpantinum{,d}` & `scripts/caching.sh` to root `~/.config/quickshell/Shell.qml`; hooked `HyprlandState` into `Compositor.qml` and `DockWindowState.qml`; guarded `WallpaperEngine` + kept `desktop-backdrop`; reapplied S-01/S-06/S-07/S-14/S-15 | [Diagnostic S-16](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-16-serpantinum-274-upgrade--rust-daemon-migration) |
| **S-17** | Medium | Process Teardown | Every switch away from Serpantinum leaves three `serpantinum-core` processes running | `[FIXED]` | `serpantinum-core quit` and exact patterns in `kill_serpantinum_all` | [Diagnostic S-17](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-17-serpantinum-core-processes-left-behind-after-a-switch) |
| **S-18** | Medium | Bar / Screen Time | `Alt+9` does nothing since 2.7.4; screen time tracker runs twice | `[FIXED]` | `qs_manager.sh bar autohide`; only `serpantinumd` starts the tracker | [Diagnostic S-18](01_SERPANTINUM_ISSUES_AND_FIXES.md#s-18-alt9-does-nothing-screen-time-counted-twice) |

---

## Regression Testing Matrix

Run these commands to verify that none of the fixed issues have regressed:

```bash
# 1. Test S-01: Clipboard image preview height
grim /tmp/test_clip.png && wl-copy -t image/png < /tmp/test_clip.png
~/user_scripts/hypr/smart_clipboard.sh
# Expected: Image renders fully expanded with aspect ratio preserved.

# 2. Test S-02: Matugen wallpaper path validation
jq -e '.wallpaper | type == "string"' ~/.config/serpantinum/settings.json
# Expected: Returns exit code 0.

# 3. Test S-03: Process matching pattern
pgrep -f "quickshell.*[sS]hell\.qml"
# Expected: Finds running process regardless of casing.

# 4. Test S-06: Supervision daemon status
pgrep -f "serpantinumd"
# Expected: Returns active supervisor PID.

# 5. Test S-13: Dock smart autohide configuration
jq -e '.dock.smartAutohide == true' ~/.config/serpantinum/settings.json
# Expected: Returns exit code 0.

# 6. Test S-14: OSD notification suppression
notify-send -a OSD "Volume: 50%" && sleep 0.2 && hyprctl layers | grep qs-popups
# Expected: Returns exit code 1 (qs-popups does NOT appear).
```

---

## Guidelines for AI Agents
- When finding any new bug in Serpantinum, assign the next available ID (`S-07`, `S-08`, etc.).
- Add the detailed technical writeup in [01_SERPANTINUM_ISSUES_AND_FIXES.md](01_SERPANTINUM_ISSUES_AND_FIXES.md).
- Add the issue entry to the table above.
- Also mirror the issue entry in the master tracker at `../troubleshoot/00_MASTER_ISSUE_TRACKER.md`.
