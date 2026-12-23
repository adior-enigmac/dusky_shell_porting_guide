# Changelog & Modification Audit Log

This document records all modifications made to establish the standalone Dusky Linux Multi-Shell ecosystem (Dusky Native, Serpantinum, iNiR, Skwd Mini, and Vitreus).

---

### [2026-12-23 10:15] Audit of All Shells: Lock, Shortcuts, Teardown, Settings (G-10 to G-15, S-18)
- **Target**: Find what does not work in any shell and make switching safe in unusual situations.
- **Backup**: `~/.config/dusky_multishell_backups/pre_hardening_20261223/`.
- **Files Modified** (live and `bundle/`):
  - `dusky_shell_switch.sh`: patterns tied to programs, installation and lock checks before anything is stopped, new lock, one tracker for Serpantinum, weather timer stopped.
  - `smart_lock.sh`: `hyprlock` if the shell did not lock. `smart_sidebar.sh`, `smart_control_center.sh`, `smart_panel.sh`, `smart_bar_toggle.sh`: dead routes replaced.
  - `sync_wallpaper.sh`, `matugen_config_snippet.toml`: settings replaced in one step, any file name works.
  - `osd_router.sh`: detects Quickshell by program. `safe_config_merger.py`: rolls back on any error, corrects older installations. `dusky_shell_update.sh`: waits for a running switch.
  - `~/.config/hypr/hypridle.conf`, `~/.config/matugen/config.toml` (live).
- **Verification**:
  - Every shortcut opened and closed in Dusky, Serpantinum, the three iNiR families and Skwd Mini, and run in Vitreus before the changes (its routes are unchanged). No process left after leaving a shell.
  - Two switches at once, a full `--toggle` round, crash recovery with `--ensure-running`, a missing Vitreus scene.
  - With stand-ins: lock fallback (12 cases), switch while locked, shells not installed, stale lock, wallpaper names with spaces, quotes and umlauts, 196 reads during writes without a broken file, merger rollback.
  - Not tested: the real lock screens of Serpantinum, iNiR and Skwd Mini, because they need the password; suspend; several monitors.
- **Known, not part of this port**: Dusky's `network_meter.service` is still enabled but its script is gone, so it fails at login.
- **Docs Updated**: `01_UNIVERSAL_SWITCHER_ENGINE.md`, `02_SMART_DISPATCHERS_AND_DYNAMIC_KEYBINDS.md`, `04_AI_AGENT_PORTING_PLAYBOOK.md`, installer guide, prompt, porting masters, issue guides and trackers.

---

### [2026-12-23 09:40] Shell Updater for Serpantinum & iNiR + Teardown Fixes (S-17, G-10)
- **Target**: Update Serpantinum and iNiR without losing Dusky's patches.
- **Backup**: `~/.config/dusky_multishell_backups/serpantinum_update_20261223_093103/`.
- **Files Modified** (live and `bundle/scripts/`):
  - `dusky_shell_update.sh` (Created): three-way merge, backup, checksums, start test, automatic undo, `--rollback`.
  - `dusky_shell_switch.sh`: stops `serpantinum-core` and its trackers (S-17); kill patterns no longer match editors (G-10).
- **Serpantinum**: updated `6e6d8319` -> `d954444a` (still 2.7.4, 29 files). All 19 patched or added files kept. iNiR 3.2.1 was already current.
- **Verification**:
  - Live: Serpantinum update with start test; an update that cannot load was detected and undone, files byte-identical; the start test passed for Iris, ii and Waffle; return to Vitreus each time, GTK CSS unchanged after the update.
  - Copies of the live files in a throwaway home: dry run, conflict with `--continue` and `--abort`, wrong checksum, broken file after a merge, interruption while copying (`TERM` and `KILL`), replaced daemon and runtime, plugin that needs a newer base, older version with `--to`, two undo steps.
  - Not tested: a real iNiR update, because there is none yet. It was simulated with an artificial base commit and Iris package.
- **Docs Updated**: `06_UPDATING_SHELLS.md` (Created), `README.md`, `00_MASTER_INDEX.md`, `00_AI_AGENT_AUTONOMOUS_INSTALLER_GUIDE.md`, `01_UNIVERSAL_SWITCHER_ENGINE.md`, `PROMPT_FOR_AI_AGENTS.md`, `bundle/README.md`, porting masters, issue trackers.

---

### [2026-12-23 09:20] Last-Used Shell Restored at Login (G-05) + Wallpaper Wait (G-08)
- **Target**: Start the last active shell after a reboot, without covering a video wallpaper.
- **Backup**: `~/.config/dusky_multishell_backups/pre_vitreus_20261223/autostart.lua.before_autostart`.
- **Files Modified**:
  - `~/.config/hypr/edit_here/source/autostart.lua`: `waybar_toggle.sh` replaced by `dusky_shell_switch.sh --autostart`.
  - `sync_wallpaper.sh` (live and `bundle/scripts/`): waits up to 20 s for `skwd-walld` to know the wallpaper.
- **Verification**: `--autostart` started from Hyprland with no shell running: Vitreus complete, one notification owner. Simulated login with `skwd-helm` silent for the first seconds: the script waited, `skwd-wall-still` was not started, the video kept its process. Not yet verified with a real reboot.
- **Docs Updated**: `troubleshoot/01_GLOBAL_AND_SYSTEM_ISSUES.md`, `vitreus/00_PREREQUISITES_AND_DEPENDENCIES.md` (memory table).

---

### [2026-12-23 09:10] Vitreus Integration on the pleamar Runtime (V-01 to V-15) + Video Wallpaper & Merger Fixes (G-08, G-09)
- **Target**: Port Vitreus (`3abe9fe`, runtime pleamar `1214261` / 0.8.16) as a seventh switcher entry. Dusky keeps wallpaper, colours, keybinds, GTK/Qt theming, idle and power management.
- **Backup**: `~/.config/dusky_multishell_backups/pre_vitreus_20261223/`, plus the merger's own `backup_20261223_*` folders.
- **Installer (`bundle/vitreus/`, Created)**:
  - `install_vitreus.sh`: pinned sources, build, staged copy, 18 patches, scene check, physical deploy, first-start settings, fonts. No sudo.
  - `dusky_patches.py`: wallpaper and palette sources, picker redirect, borders, no files in `~/.config/hypr`, GTK skin, hypridle, updater, desktop click layer.
  - `dusky-bin/{awww,iris}`: shims visible to Vitreus only.
- **Scripts** (live and `bundle/scripts/`):
  - `dusky_shell_switch.sh`: `apply_vitreus`, `kill_vitreus_all` (refuses while locked), `--vitreus`, `--toggle`, `--autostart`, `--ensure-running`.
  - `dusky_shell_switcher.py`: entry 7 (`7` / `V`).
  - `smart_{launcher,control_center,sidebar,panel,clipboard,lock,bar_toggle}.sh`: Vitreus routes.
  - `osd_router.sh`: Vitreus counts as a shell with its own OSD.
  - `sync_wallpaper.sh` (G-08): asks `skwd-helm current` first and leaves a playing video alone.
  - `safe_config_merger.py` (G-09): appends only missing `[templates.*]` blocks.
- **Matugen**: `vitreus-palette.json` and `[templates.vitreus]` -> `~/.cache/dusky-vitreus/palette.json`, with a hook that tells the running shell.
- **Verification**:
  - Vitreus switched to and from `dusky`, `serpantinum`, `inir-iris`, `inir-ii`, `inir-waffle` and `skwd-mini`: one shell at a time, correct notification owner, workspace kept, gaps, rounding and layout unchanged, the video wallpaper kept its process.
  - `--toggle`, `--autostart`, `--ensure-running`, recovery of a killed scene, refusal while locked, installer refusal while running.
  - Launcher, Control Center, myPad, overview, clipboard, lock, auto-hide, notifications, volume and brightness OSD, `skwd-wall-v2` redirect, desktop right click.
  - Wallpaper changed from outside and inside Vitreus: palette, borders and lens followed. No `vitreus_*` file in `~/.config/hypr`, no config errors.
  - Not tested: several monitors, suspend/resume, a full reboot, unlocking by typing the password.
- **Docs Updated**: `vitreus/` (Created), `assets/screenshots/vitreus_*.png`, `assets/screenshots/shell_switcher.png`, `README.md`, `00_MASTER_INDEX.md`, `00_AI_AGENT_AUTONOMOUS_INSTALLER_GUIDE.md`, `01_UNIVERSAL_SWITCHER_ENGINE.md`, `02_SMART_DISPATCHERS_AND_DYNAMIC_KEYBINDS.md`, `03_WALLPAPER_AND_THEME_RULES.md`, `04_AI_AGENT_PORTING_PLAYBOOK.md`, `PROMPT_FOR_AI_AGENTS.md`, `bundle/README.md`, `troubleshoot/`.

---

### [2026-12-22 11:28] Serpantinum 2.7.4 & iNiR 3.2.1 Upstream Upgrades + Matugen Passive Sync Fix (S-15, S-16, I-06)
- **Target**: Upgrade Serpantinum (`2.3.0 → 2.7.4`) and iNiR (`2.33.0 → 3.2.1`) while preserving all Dusky patches and leaving `skwd-mini` untouched.
- **Backup**: Full pre-upgrade snapshot saved to `~/.config/dusky_multishell_backups/pre_upgrade_20261222/`.
- **Serpantinum (`6e6d8319`, `2.7.4`)**:
  - Installed SHA256-verified Rust daemons to `~/.local/bin/`: `serpantinum-core 0.12.0`, `serpantinum-audio 0.4.2`, `serpantinum-gamma 0.7.1`.
  - Deployed `src/quickshell`, `src/assets`, `src/scripts`, `version.txt`, and `bin/serpantinum{,d}` (preserving `~/.config/quickshell/inir/`).
  - Adapted `bin/serpantinum{,d}` and `scripts/caching.sh` to Dusky's root `~/.config/quickshell/Shell.qml` layout, keeping the S-06 respawn loop.
  - Hooked `HyprlandState` into `Compositor.qml` and `DockWindowState.qml` (S-09/S-13), guarded `WallpaperEngine` + kept `desktop-backdrop`, wired `DesktopMenu.qml` → `/usr/bin/skwd-wall-v2`, reapplied S-01 (`Clipboard.qml`), S-07 (`Updater.qml`/`AboutTab.qml`), S-14 (`NotificationManager.qml`), and S-15 (`ThemeBackend.qml` + `duskyBlurWatcher`, `ThemeTabState.qml`).
- **iNiR (`519af9909`, `3.2.1`)**:
  - Installed SHA256-verified prebuilts from `sdata/prebuilt.json`: `inir-cli 0.2.31`, `qs-rs 0.1.21`, `inir-accel 0.1.13` (flattened top-level archive directories).
  - Deployed iNiR 3.2.1 runtime payload to `~/.config/quickshell/inir/`, installed `ii 2.36.40`, `iris 2.33.181`, `waffle 2.34.55`, and `nihil 1.4.7` from `inir-hub`, updated `~/.config/inir/version.json` to `3.2.1`.
  - Disabled all `appearance.wallpaperTheming.enable*` flags in `~/.config/inir/config.json` (I-05 lockdown for `inir-accel applycolor-native`).
  - Reapplied I-03/I-04 and `skwd-wall-v2` pass-through/launcher patches across base and `ii`/`iris`/`waffle`/`nihil` hub plugins, plus wallpaper IPC intercept in `scripts/inir`.
- **Matugen & Switcher Fixes**:
  - Restored `[templates.serpantinum_quickshell]`, `[templates.serpantinum_wallpaper]`, `[templates.shell_switcher]`, and `[templates.inir_quickshell]` in `~/.config/matugen/config.toml` and `bundle/templates/matugen_config_snippet.toml` (updating `shell.qml` → `Shell.qml`, symlink-safe `qs_matugen_colors.json`, env-safe quoting).
  - Updated `~/user_scripts/hypr/dusky_shell_switch.sh` (and `bundle/scripts/`) to match `inir-shell` (eliminates ghost shells on iNiR 3.x) and stop `serpantinum-audio` when leaving Serpantinum.
  - Updated `~/user_scripts/hypr/smart_sidebar.sh` (and `bundle/scripts/`) to call `Shell.qml`.
- **Verification**:
  - `iris`, `ii`, and `waffle` all load cleanly on `qs-rs 0.1.21` + `inir-accel 0.1.13` with zero QML errors (366 MB RSS on `iris`).
  - Switching `waffle → serpantinum` leaves 0 `inir-shell` processes.
  - Serpantinum 2.7.4 boots with zero QML errors/binding loops, preserves Matugen palette (`#120d07` / `#f3bd6e` matching `dusky.json`), passes S-02 (`wallpaper` string), S-13 (`smartAutohide: true`), and S-14 (OSD notification suppressed).
- **Docs Updated**: `serpantinum/troubleshooting/00_SERPANTINUM_ISSUE_TRACKER.md`, `serpantinum/troubleshooting/01_SERPANTINUM_ISSUES_AND_FIXES.md`, `inir/troubleshooting/00_INIR_ISSUE_TRACKER.md`, `inir/troubleshooting/01_INIR_ISSUES_AND_FIXES.md`, `troubleshoot/00_MASTER_ISSUE_TRACKER.md`, `bundle/scripts/{dusky_shell_switch.sh,smart_sidebar.sh}`, `bundle/templates/matugen_config_snippet.toml`, `05_CHANGELOG.md`.

---

### [2026-12-13 17:55] Skwd Mini Build, Multi-Shell Integration & Conflict-Free Keybinds
- **Target**: Integrate `skwd-mini` (Rust desktop shell) into the Dusky Multi-Shell ecosystem without committing original `skwd-mini` source files
- **Files Modified on Live System**:
  - Built & installed `skwd-mini` (`./install.sh --no-services`) into `~/.local/lib/skwd-mini/` and `~/.local/bin/skwd-*` (`mbedtls` installed).
  - `~/user_scripts/hypr/dusky_shell_switch.sh`:
    - Added `kill_skwd_mini_all()` (masks `skwd-mini-notify.service`, stops all `skwd-mini*` services, cleans stray `skwd-mini` processes while preserving `skwd-walld`/`skwd-wall-still`).
    - Added `apply_skwd_mini()` (masks `mako.service`, stops Dusky/Serpantinum/iNiR, unmasks `skwd-mini-notify.service`, starts `skwd-mini.service`, `skwd-mini-notify.service`, `skwd-mini-tray.service`, `skwd-mini-mail.service`, and weather timer).
    - Added `--skwd-mini`, `--toggle`, `--autostart`, and `--ensure-running` support.
  - `~/user_scripts/hypr/dusky_shell_switcher.py`: Added `Skwd Mini` as `[6]` in GUI switcher.
  - `~/user_scripts/hypr/smart_{launcher,control_center,lock,sidebar,clipboard}.sh`: Added `skwd-mini` dispatch cases.
  - `~/.config/hypr/edit_here/source/keybinds.lua`: Safely merged conflict-free `skwd-mini` keybinds (`ALT+9` `smart_bar_toggle.sh`, `SUPER+ALT+SPACE` `smart_panel.sh`, `SUPER+SHIFT+E` `skwd-files-mini`, `SUPER+ALT+SHIFT+P` `skwd-mini-nowplaying`) while restoring all stock Dusky binds (`SUPER+A`, `SUPER+D`, `SUPER+Y`, `SUPER+SHIFT+S`, `SUPER+ALT+S`).
  - `~/user_scripts/hypr/smart_control_center.sh`: Routed `SUPER+SPACE` in `skwd-mini` to `skwd-settings-mini --toggle`.
  - `~/user_scripts/hypr/smart_bar_toggle.sh` & `smart_panel.sh` (Created): Dynamic per-shell bar toggle and control panel dispatchers.
  - `~/.config/matugen/templates/skwd-mini-colors.json` & `~/.config/matugen/config.toml`: Added `[templates.skwd_mini]` outputting to `~/.cache/skwd/colors.json`, and configured `theme.palette_file` in `~/.config/skwd-mini/settings.json` for live Matugen theming.
  - Local `skwd-mini` source patches rebuilt via `./install.sh --no-services`:
    - `notifications/src/{state,server}.rs`: Fixed `replaces_id` across D-Bus senders (stops `dusky_recorder.sh` blinking spam) and added `x-canonical-private-synchronous` support (coalesces rapid volume/brightness steps in-place without history spam).
    - `bar/src/model.rs`: Switched bar clock to 12-hour `AM`/`PM` format.
    - `kit/src/wayland.rs` + `bar`, `bar/popup`, `launcher`, `settings`: Added `CursorShapeManager` (`pointer_events_cursor!`) to set `Shape::Default` on `PointerEventKind::Enter`, fixing invisible cursor on Hyprland.
    - `bar/src/popup/mod.rs`: Fixed `--popup notifications --toast` ignoring `~/.config/skwd-mini/settings.json` and `theme.palette_file` (purple fallback) by falling back to `skwd_mini_kit::settings::present_default()`.
    - `kit/src/google.rs`, `settings/src/host.rs`, & `settings/src/ui.rs`: Fixed severe Bar category lag (~400ms/frame -> <3ms/frame): `google::stored()` no longer sleeps `TORN_PAUSE` (100ms × 2–4 calls/frame) when `google-tokens.json` does not exist; `host.rs` changed `matches!(self.settings.section, 1 | 2)` to `specialized::DISPLAY_SECTION | specialized::CURSOR_SECTION` (`2 | 3`); and `ui.rs` added a single-pass fast path in `draw_patches` when `patches.len() > 2`.
    - `bar/src/hypr_watch.rs`, `bar/src/workspaces.rs`, `bar/src/{bars,lockbar,render,config,model,session,usage,widget,main}.rs`, `settings/src/{model,schema}.rs`, & `kit/src/settings.rs`: Added center Hyprland workspace widget across all bar styles with music hover-reveal swap, click/scroll workspace switching, Control Center `BAR > Workspaces` controls (`enabled`, `style`, `music_mode`, `show_empty`, `count`), `BAR > Layout > Font strength` slider (`0–100%` multi-tap bolding), `BAR > Layout > Font size` slider (`8.0–18.0 px`), and `temp` (CPU temperature) bar widget (`bar.temp` / `bar.widgets.temp.mouseover`).
    - `nowplaying/src/{main.rs,host.rs,lyrics.rs,text.rs,music.rs,playing.rs,scene.rs,view.rs}` & `nowplaying/src/music/{layout.rs,paint.rs,lyrics_view.rs}`: Added Matugen-themed `Lyrics` tab (`--lyrics`) to `skwd-mini-nowplaying`, centered synced karaoke lyrics stage below the controls in the `Playing` overlay (`SUPER + ALT + SHIFT + P`) with `OVERSHOOT` spring bounce, ambient Matugen glow, click-to-seek, and a fullscreen `layer::Dim` (`0xb000_0000`) click-to-dismiss backdrop.
  - `~/.config/matugen/config.toml`: Guarded `makoctl reload` with `pgrep -x mako >/dev/null` to eliminate the 25s D-Bus timeout when `skwd-mini-notify` is active (cuts Matugen theme application from ~27.5s to ~3.2s).
  - `~/.config/hypr/hypridle.conf`, `~/user_scripts/hypr/smart_lock.sh`, & `bundle/scripts/smart_lock.sh`: Routed `hypridle` `lock_cmd` (`before_sleep_cmd = loginctl lock-session`, idle timeout, and lid close) to `smart_lock.sh` with duplicate-lock guards so sleep/suspend/hibernate always opens the active shell's lockscreen (`skwd-mini-lock`, `serpantinum`, `inir`, or `hyprlock`).
  - `~/user_scripts/hypr/smart_clipboard.sh` & `bundle/scripts/smart_clipboard.sh`: Restored `SUPER+V` to use Dusky's dedicated clipboard launcher (`terminal_clipboard.sh` / `rofi_clipboard.sh`) when `skwd-mini` is active instead of `skwd-launcher-mini`.
- **Files Modified in Guide Repo**:
  - `skwd-mini/00_SKWD_MINI_PORTING_MASTER.md` (Created): Full build, switcher, notification isolation, keybind, and verification guide (notes that original `skwd-mini` files are omitted and AI agents must ask the user where their source resides).
  - `bundle/templates/skwd_mini_keybinds_snippet.lua` (Created): Conflict-free Hyprland Lua keybind snippet.
  - `bundle/scripts/`: Synced `dusky_shell_switch.sh`, `dusky_shell_switcher.py`, and `smart_*.sh`.
  - `PROMPT_FOR_AI_AGENTS.md`, `00_MASTER_INDEX.md`, `01_UNIVERSAL_SWITCHER_ENGINE.md`, `05_CHANGELOG.md`: Updated for `skwd-mini`.

---

### [2026-11-24 19:10] OSD Sound Chime & Notification Spam Suppression (S-14)
- **Target**: Redundant Notification Popups, Alert Sound Dings (`Sine.wav`), and History Clutter during Volume/Brightness Adjustments
- **Files Modified in Live Shell & System**:
  - `~/user_scripts/mako_osd/osd_router/osd_router.sh`:
    - Added `is_quickshell_shell()` helper checking `${XDG_STATE_HOME:-$HOME/.local/state}/dusky/active_shell` and Quickshell process signatures.
    - Suppressed `notify()` and `publish_state()` execution when Quickshell (`serpantinum` or `inir`) is running. Hardware changes still apply instantly via `wpctl` and `/sys/class/backlight`, while avoiding redundant D-Bus `notify-send` dispatches.
  - `~/.config/quickshell/notifications/NotificationManager.qml`:
    - Added ingress filtering in `NotificationServer.onNotification` to immediately dismiss and discard synthetic OSD notifications (`rawAppName === "osd" || rawAppName === "sys-osd"` or summaries starting with `volume:`, `brightness:`, `kbd brightness:`, `audio muted`).
    - Eliminates popup notification cards, notification chime sound playback (`Sine.wav`), and notification history spam when volume or brightness is adjusted.
- **Files Modified in Guide Repo**:
  - `bundle/scripts/osd_router.sh` (Created/Updated): Bundled shell-aware OSD router.
  - `serpantinum/troubleshooting/00_SERPANTINUM_ISSUE_TRACKER.md`: Added `S-14` and regression test command.
  - `troubleshoot/00_MASTER_ISSUE_TRACKER.md`: Added `S-14`.
  - `serpantinum/troubleshooting/01_SERPANTINUM_ISSUES_AND_FIXES.md`: Detailed diagnostic, root cause, code diff, and verification matrix for `S-14`.
  - `05_CHANGELOG.md`: Added audit record.
  - `PROMPT_FOR_AI_AGENTS.md`: Added `S-14` instructions.

---

### [2026-11-19 09:00] Dock Smart Autohide Restoration on Hyprland 0.57.2 (S-13)
- **Target**: Serpantinum Dock Smart Autohide & Hyprland 0.57.2 Toplevel Mapping Fix
- **Files Modified in Live Shell & System**:
  - `~/.config/quickshell/singletons/system/HyprlandState.qml`:
    - Added `property bool hasFullscreen: false` property.
    - Added real-time event parsing for `fullscreen>>` lines from `hypr_event_stream.py`.
    - Polled `d.hasfullscreen` in `activeWsPoller` (`hyprctl activeworkspace -j`).
  - `~/.config/quickshell/dock/DockWindowState.qml`:
    - Bound `activeIndex` to `HyprlandState.activeIndex`.
    - Added reactive `Connections` to `HyprlandState` (`onActiveWorkspaceChanged`, `onWorkspacesUpdated`, `onClientsUpdated`).
    - Replaced Quickshell C++ `ws.toplevels.values.length` with `HyprlandState.isOccupied(activeIndex)`.
    - Bound `isHyprlandFullscreen` to `isHyprland && HyprlandState.hasFullscreen`.
    - Retained `property bool isHyprland` as a mutable property to fix `TypeError: Cannot assign to read-only property` from `DockWindow.qml:247`.
  - `~/.config/quickshell/singletons/system/hypr_event_stream.py`:
    - Added Linux parent death signal (`PR_SET_PDEATHSIG` / `SIGTERM`) and parent-PID check (`os.getppid() == 1`) to eliminate orphaned event streamer processes when Quickshell restarts.
  - `~/user_scripts/hypr/dusky_shell_switch.sh`:
    - Added `pkill -9 -f "hypr_event_stream.py"` to `kill_serpantinum_all`.
- **Files Modified in Guide Repo**:
  - `bundle/scripts/dusky_shell_switch.sh`: Synced `hypr_event_stream.py` process cleanup.
  - `bundle/scripts/sync_wallpaper.sh`: Synced multi-monitor wallpaper cache population.
  - `serpantinum/troubleshooting/00_SERPANTINUM_ISSUE_TRACKER.md`: Added `S-13` and verification test.
  - `troubleshoot/00_MASTER_ISSUE_TRACKER.md`: Added `S-13`.
  - `serpantinum/troubleshooting/01_SERPANTINUM_ISSUES_AND_FIXES.md`: Detailed diagnostic, root cause, code diff, and verification matrix for `S-13`.
  - `05_CHANGELOG.md`: Added audit record.
  - `PROMPT_FOR_AI_AGENTS.md`: Added `S-13` smart autohide repair instructions.

---

### [2026-11-18 22:15] Python 3.15 & Hyprland 0.57.2 Serpantinum Overhaul & Resiliency Patch (S-09 through S-12)
- **Target**: Python 3.15 Compatibility, Hyprland 0.57.2 IPC Schema & Lua Syntax Overhaul, Shortcut Restoration
- **Files Modified in Live Shell & System**:
  - `~/.config/quickshell/singletons/system/hypr_event_stream.py` (Created):
    - Real-time zero-dependency Python 3.15 streaming bridge to Hyprland's `.socket2.sock`.
    - Auto-reconnecting socket reader that outputs Hyprland workspace and window events with sub-millisecond latency.
  - `~/.config/quickshell/singletons/system/HyprlandState.qml` (Created):
    - Ground-truth state singleton registered in `qmldir`: `singleton HyprlandState 1.0 singletons/system/HyprlandState.qml`.
    - Solved Hyprland 0.57.2 empty workspace names bug (`workspace.name = ""`) by maintaining authoritative `occupiedMap` from `hyprctl workspaces -j` and real-time active workspace tracking.
    - Added strict Hyprland 0.57.2 Lua table dispatches for workspace switching (`hl.dsp.focus({ workspace = <id> })`), window focusing, and window closing.
  - `~/.config/quickshell/qmldir`:
    - Registered `HyprlandState` singleton.
  - `~/.config/quickshell/bar/faces/workspaces/WorkspacesFace.qml`:
    - Integrated `HyprlandState.isOccupied(index)` and `HyprlandState.activeIndex`.
    - Fixed workspace pill numbering and empty workspace hiding under Hyprland 0.57.2.
    - Switched workspace scroll wheel and click actions to `HyprlandState.focusWorkspace(index)`.
  - `~/.config/quickshell/bar/faces/workspaces/NumbersFace.qml` & `PillsFace.qml`:
    - Bound `shownIndices` and `targetStart` to `HyprlandState.occupiedRevision` for instantaneous reactive redraws.
  - `~/.config/quickshell/singletons/system/WindowTracker.qml`:
    - Overhauled `_collectHyprlandWindows()` to prioritize `HyprlandState.clients`. Windows on workspaces 2 through 10 now report their true workspace index instead of all collapsing into workspace 1.
    - Updated `_focusHyprland` and `_closeHyprland` to route through `HyprlandState` Lua table dispatchers.
  - `~/.config/quickshell/quickactions/actions/Dock.qml`:
    - Replaced obsolete/missing call to `applauncher/app_fetcher.py` with direct bindings to `Config.rawSettings.dock.apps` + Quickshell's `DesktopEntries` model and launch logging via `launcher/app_rank.py`.
  - `~/.config/quickshell/clipboard/Clipboard.qml`:
    - Moved `Keys.onEscapePressed` inside `Item { id: container }`, permanently eliminating the Qt warning `Could not attach Keys property to: Clipboard... is not an Item`.
  - `~/user_scripts/hypr/sync_wallpaper.sh`:
    - Hardened wallpaper cache synchronization to populate `~/.cache/current_wallpaper`, `current_wallpaper.png`, and `current_wallpaper_<monitor>.png` for all active monitors, eliminating WallpaperBlur and lockscreen file read warnings.
  - `~/.config/hypr/edit_here/source/keybinds.lua`:
    - Safely re-merged smart dispatchers using `safe_config_merger.py --merge` to restore `SUPER + ESC` (Quickactions sidebar), `SUPER + V` (Clipboard), `ALT + SPACE` (Launcher), and `SUPER + SPACE` (Control Center) following the 2026-11-06 backup wipeout.
  - Python 3.15 Environment:
    - Installed Python 3.15 wheels for missing user libraries: `psutil`, `jeepney`, `requests`, `pyyaml`, `setproctitle`.
    - Stopped and disabled runaway crashing service `dusky_quickpanal.service`.
- **Files Modified in Guide Repo**:
  - `serpantinum/troubleshooting/00_SERPANTINUM_ISSUE_TRACKER.md`: Added `S-09`, `S-10`, `S-11`, and `S-12`.
  - `troubleshoot/00_MASTER_ISSUE_TRACKER.md`: Added `S-09`, `S-10`, `S-11`, and `S-12`.
  - `serpantinum/troubleshooting/01_SERPANTINUM_ISSUES_AND_FIXES.md`: Detailed diagnostics, root causes, architecture diagrams, and test commands for `S-09` through `S-12`.
  - `05_CHANGELOG.md`: Added audit record.

---

### [2026-10-31 10:45] Upstream Serpantinum 2.3.1 Merge & Updater Neutralization (S-07 & S-08)
- **Target**: Upstream Serpantinum 2.3.1 Synchronization & Accidental Overwrite Defense
- **Files Modified in Live Shell**:
  - `~/.config/quickshell/singletons/system/Updater.qml`:
    - Disarmed the updater: forced `updateAvailable = false`, silenced desktop notifications in `sendNotification()`, and disabled initial/periodic update timers (`startupTimer`, `initialDelayTimer`, `periodicTimer`).
  - `~/.config/quickshell/scripts/updater.py`:
    - Neutralized outbound HTTP queries to GitHub; always outputs `{"local": local_ver, "remote": local_ver, "has_update": false, "last_notified": local_ver}`.
  - `~/.config/quickshell/guide/AboutTab.qml`:
    - Locked `updateTransitionProgress = 0.0` and hid `updatePanel`.
    - Replaced the upstream `FillButton` ("Update") that ran destructive `curl ... install.sh | bash` with a disabled badge: `"Managed by Dusky Multi-Shell"`.
  - `~/.config/quickshell/reusables/display/GlassFill.qml`:
    - Cherry-picked upstream 2.3.1 `property bool completed: false` to guard `onParentChanged`, completely preventing Qt initialization binding loop warnings.
  - `~/.config/quickshell/bar/BarModule.qml`:
    - Deferred `glassBackdropItem` binding evaluation to `Component.onCompleted`, eliminating startup binding evaluation warnings.
  - `~/.config/quickshell/quickactions/Floating.qml`:
    - Cherry-picked upstream `handleEdgeHandoff()` and 400ms handoff timer to eliminate edge unmapping jitter.
  - `~/.config/quickshell/network/NetworkPopup.qml` & `assets/shaders/vfx/node_beams_clipped.frag`:
    - Raised the Bluetooth lightning beam cap from 8 to 16 (`beam8` through `beam15`). Recompiled binary shader `node_beams_clipped.frag.qsb` via `/usr/lib/qt6/bin/qsb`.
  - `~/.config/quickshell/popouts/SideMusicPopout.qml`:
    - Removed 8 overlapping hardcoded corner rectangles and adopted dynamic `GlassFillets` with `flatCorners`.
  - `~/.local/bin/serpantinumd`:
    - Fixed bash syntax error (`local daemon_sh` outside function scope) in the supervisor script.
  - `~/.config/quickshell/version.txt` & `~/.local/state/serpantinum/version`:
    - Synchronized version to `2.3.1`.
- **Files Modified in Guide Repo**:
  - `serpantinum/troubleshooting/00_SERPANTINUM_ISSUE_TRACKER.md`: Added entries for `S-07` and `S-08`.
  - `serpantinum/troubleshooting/01_SERPANTINUM_ISSUES_AND_FIXES.md`: Detailed diagnostics, root causes, security analysis, and test commands for `S-07` and `S-08`.
  - `troubleshoot/00_MASTER_ISSUE_TRACKER.md`: Added `S-07` and `S-08` cross-references.
  - `05_CHANGELOG.md`: Added audit record.
- **Key Enhancements**:
  1. **Accidental Patch Destruction Prevented**: Users can no longer accidentally trigger `install.sh` from the UI or get spammed with desktop update notifications.
  2. **Upstream 2.3.1 Performance & Visual Improvements Incorporated**: Cleaned up Qt binding loops, boosted multi-bluetooth visualization capacity, and eliminated corner rendering overlap without breaking Dusky customizations.
  3. **No External Dependency Bloat**: Skipped upstream attempt to enforce `ski` file manager; retained Dusky native `xdg-open` handling.
- **Target**: Troubleshooting Architecture, Shell Folders & Defect Tracking
- **Files Modified / Created**:
  - `serpantinum/troubleshooting/` (Created):
    - `README.md`: Overview of Serpantinum troubleshooting knowledge base.
    - `00_SERPANTINUM_ISSUE_TRACKER.md`: Active registry and status table for `S-01` through `S-06`.
    - `01_SERPANTINUM_ISSUES_AND_FIXES.md`: In-depth root cause diagnostics, QML patches, and test commands for clipboard image sizing, scroll loop prevention, keyboard navigation bounds, Matugen wallpaper strings, entrypoint casing, Escape key dismiss, null screen fallback, and lid sleep recovery.
  - `~/.config/quickshell/clipboard/Clipboard.qml`:
    - Resolved S-01 clipboard image default expansion: images open to full ~250px previews preserving aspect ratio by default; text items remain collapsed (52px).
    - Resolved infinite scrolling loop: eliminated `clipList.currentIndex` and `ensureVisible` hijacking in `onItemExpandedChanged` so mouse scrolling and Up/Down arrow navigation move freely across all items.
    - Added accurate image height (`s(250)`) in `getItemBounds(idx)` for uninstantiated items.
    - Cleaned up image crossfade opacity in `clipCardCropImg`.
  - `inir/troubleshooting/` (Created):
    - `README.md`: Overview of iNiR troubleshooting knowledge base.
    - `00_INIR_ISSUE_TRACKER.md`: Active registry and status table for `I-01` through `I-05`.
    - `01_INIR_ISSUES_AND_FIXES.md`: In-depth root cause diagnostics, CLI traps, font glyph deployment, toplevel segfault filters, and GTK theme script lockdown.
  - `troubleshoot/` (Global Troubleshooting & Master Tracker):
    - `00_MASTER_ISSUE_TRACKER.md`: High-level master index linking all Global (`G-xx`), Serpantinum (`S-xx`), and iNiR (`I-xx`) issues to their dedicated files.
    - `01_GLOBAL_AND_SYSTEM_ISSUES.md`: In-depth documentation of all systemwide issues (`G-01` through `G-07`).
    - `README.md`: Architectural documentation and strict directives for future AI assistants.
  - `MULTI_SHELL_INSTALLATION_REPORT.md`: Fully incorporated and removed.
  - `00_AI_AGENT_AUTONOMOUS_INSTALLER_GUIDE.md`:
    - Added Cardinal Safety Rule 4: Reciprocal Knowledge Base Logging.
    - Updated Section 11 to link to shell-specific `troubleshooting/` folders.
  - `README.md` & `00_MASTER_INDEX.md`: Updated directory structures and added Golden Rule 11.
- **Key Enhancements**:
  1. **Clean Separation of Concerns**: Global/system-wide issues reside in `troubleshoot/`; shell-specific troubleshooting and issue trackers reside in dedicated `troubleshooting/` folders inside `serpantinum/` and `inir/`.
  2. **Bi-Directional AI Collaboration**: Any future AI assistant that fixes an issue must log it in the appropriate folder and tracker, allowing team synchronization via standard `git pull`.

---

### [2026-10-29 23:55] Safe Config Merger, Automatic Rollback Engine & Deep Journey Knowledge Base
- **Target**: Universal Porting Guide Knowledge Base, Core Script Bundle & Installer Playbook
- **Files Modified / Created**:
  - `bundle/scripts/safe_config_merger.py` (Created & Deployed to `~/user_scripts/hypr/`): Python 3 non-destructive merging, pre-flight backup, syntax validation (`luac -p` and `tomllib`), and atomic rollback engine.
  - `bundle/templates/hyprland_keybinds_snippet.lua`: Added prominent non-destructive merge caution header.
  - `bundle/templates/hyprland_window_rules_snippet.lua`: Added prominent non-destructive merge caution header.
  - `bundle/templates/matugen_config_snippet.toml`: Added prominent non-destructive merge caution header.
  - `00_AI_AGENT_AUTONOMOUS_INSTALLER_GUIDE.md`:
    - Added Cardinal Safety Rules (Backup, Non-destructive merging, Ubaid's journey docs).
    - Added Section 1: Zero-Risk Pre-Flight Backup & Reversible Rollback Engine.
    - Added Section 7: Intelligent Non-Destructive Configuration Merging with automated and manual steps.
    - Added Section 10: "If You Get Stuck" — Comprehensive index and roadmap to Ubaid's subshell journey archives (`serpantinum/` and `inir/`).
    - Added Section 11.1: Automatic rollback trigger triggers and recovery procedures.
    - Updated final report checklist to include backup path and merge audit.
  - `README.md` & `00_MASTER_INDEX.md`: Synchronized directory tree with `safe_config_merger.py` and added Golden Rules 8, 9, 10.
  - `04_AI_AGENT_PORTING_PLAYBOOK.md`: Added Golden Rules 11, 12, 13.
- **Key Guarantees**:
  1. **Zero Data Loss**: User configurations in `~/.config/hypr/` and `~/.config/matugen/` are never overwritten; only missing entries are merged.
  2. **Safe Rollback**: In case of any error or broken state, `safe_config_merger.py --rollback` restores the system to its pre-installation state.
  3. **Architectural Memory**: Any future AI agent that feels lost or encounters an obscure issue is explicitly routed to Ubaid's journey documentation for exact root-cause analysis and workarounds.

---

### [2026-10-29 23:40] Autonomous AI Agent Installer Guide, Upstream Clone Links & Diagnostic Suite
- **Target**: Universal Porting Guide Knowledge Base & Autonomous Installer Playbook
- **Files Modified / Created**:
  - `00_AI_AGENT_AUTONOMOUS_INSTALLER_GUIDE.md` (Created): Standalone, zero-assumption bootstrap workflow for any AI agent on a fresh Dusky Linux installation.
  - `README.md`: Added prominent AI setup directive banner, upstream clone URLs, updated directory tree, and expanded visual gallery.
  - `00_MASTER_INDEX.md`: Synchronized top banner, upstream clone URLs, and directory structure.
  - `serpantinum/00_PREREQUISITES_AND_DEPENDENCIES.md`: Added upstream git URL (`https://github.com/ilyamiro/serpantinum.git`) and staging clone instructions.
  - `inir/00_PREREQUISITES_AND_DEPENDENCIES.md`: Added upstream git URL (`https://github.com/snowarch/iNiR`) and staging clone instructions.
- **Key Enhancements**:
  1. **Autonomous AI Blueprint**: Authored complete instructions covering: package audits, staging clones, physical file copies without symlinks, code patches, Hyprland Lua bindings and layer rules, and Matugen configuration.
  2. **Diagnostic Playbook & Troubleshooting**: Documented solutions for sudo authentication prompts, AUR helper bootstrapping (`yay-bin`), Quickshell Segfault 11 (`QQmlMetaType::propertyCache` / dead `ToplevelHandle`), dual-process conflicts (`qs` vs `quickshell`), layer blur issues, and Hyprland 0.55+ workspace focus jumps.
  3. **Visual Reference Gallery**: Integrated references to 14 high-resolution desktop and component screenshots in `assets/screenshots/`.
  4. **Reporting Directive**: Implemented strict mandate for the autonomous AI agent to generate `MULTI_SHELL_INSTALLATION_REPORT.md` and conclude with:
     > *"Setup is 100% complete and fully verified. Please share this report with Ubaid."*

---

### [2026-10-29 23:25] Control Centers Audit, Full Serpantinum Clipboard & Process Isolation
- **Target**: Control Centers, Switchers, Clipboard Managers across all shells
- **Crash Investigation & Segfault Fix (`/home/ubaid/.cache/quickshell/crashes/a39bgffont/`)**:
  - *Symptom*: Quickshell crashed with Signal 11 (Segmentation Fault) in `QQmlMetaType::propertyCache` / `QV4::QObjectWrapper::create` called during QML model incubation (`libQt6QmlModels.so.6`).
  - *Root Cause Analysis*: When the standalone "iNiR Settings" window closed, the Wayland compositor destroyed the underlying `ToplevelHandle` C++ object. However, `Hyprland.toplevels` in `CompositorService.qml` still held a reference to the stale pointer. When `TaskbarApps.qml` or model incubators iterated over `CompositorService.sortedToplevels` and passed the stale `toplevel` to `AppSearch.resolveWindowIdentity()`, Qt attempted to wrap the deleted QObject, triggering an immediate null pointer dereference segfault in `libQt6Qml.so.6`.
  - *Fix Implemented*:
    1. In `services/CompositorService.qml`: Cross-referenced sorted toplevels against the authoritative `liveToplevels = new Set(ToplevelManager.toplevels?.values ?? [])` filter, discarding any toplevel handle already closed by the Wayland compositor.
    2. In `services/AppSearch.qml`: Wrapped `resolveWindowIdentity(toplevel)` in a defensive `try { ... } catch (e) { return "" }` block.
    3. In `services/TaskbarApps.qml`: Wrapped window iteration in a `try ... catch` block ensuring deleted toplevels during window closures are skipped gracefully without aborting the process.
- **Resolved Concurrent Shell Execution (`qs` vs `quickshell`)**:
  - *Root Cause*: iNiR runs under the binary `/usr/bin/qs`, while Serpantinum runs under `quickshell`. Legacy process termination (`pkill -f quickshell.*inir`) failed to kill `/usr/bin/qs`, allowing Waffle and Serpantinum to run concurrently.
  - *Fix*: Enhanced `kill_inir_all` and `kill_serpantinum_all` in `dusky_shell_switch.sh` to terminate both `qs` and `quickshell` command lines and daemons (`dev_hot_reload.py`, `keyboard_lock_state_daemon.py`).
  - *Startup*: Switched `apply_inir` to use `inir run --daemon` ensuring complete runtime environment and socket setup.
- **Full Serpantinum Clipboard Integration**:
  - *Root Cause*: Clipboard component was omitted from `settings.json` and `dusky_shell_switch.sh` (`clipboard.enabled = false`), so `Clipboard.qml` was never loaded.
  - *Fix*: Enabled `.clipboard.enabled = true` in `settings.json` and `dusky_shell_switch.sh`.
  - *Controller Bugfix*: Rewrote `toggle()` in `singletons/widgetcontrols/ClipboardController.qml` and `LauncherController.qml` so toggling while open immediately hides the overlay rather than getting stuck on screen references. Added fallback to `Quickshell.screens[0]` when `getFocusedScreen()` returns null.
  - *Key Handling*: Added window-level `Keys.onEscapePressed` in `clipboard/Clipboard.qml` ensuring `Escape` reliably dismisses clipboard from any focused element.
  - *UI Buttons*: Added dedicated Clipboard launcher button (`󰅍`) in TopBar (`bar/faces/left/LeftFace.qml`) and quick action tile (`󰅍`) in Control Center (`syspanel/SystemPanelQuickActions.qml`).
- **Universal Control Center Dispatcher (`smart_control_center.sh`)**:
  - Serpantinum: toggles `syspanel` (`qs-master` system panel with sliders, quick actions, power controls).
  - iNiR Waffle: toggles `wactionCenter` (Windows 11 Action Center).
  - iNiR Iris / Material ii: toggles `controlPanel` (Island controls / Material Control Center).
  - Dusky Native: activates native Dusky Control Center via D-Bus.
- **Universal Sidebar Dispatcher (`smart_sidebar.sh`)**:
  - Added `toggle` IPC command and `toggleRequested` signal to `FloatingController.qml` and `Floating.qml`.
  - Serpantinum: `SUPER + Escape` toggles Quickactions floating sidebar (Calculator, Timer, Draw, Notes, System Usage).
  - iNiR: `SUPER + Escape` toggles `sidebarRight`.
  - Dusky Native: `SUPER + Escape` exits fullscreen (`hyprctl dispatch fullscreen 0`).
- **Workspace Retention Bugfix**:
  - Diagnosed Hyprland 0.55+ Lua dispatcher requirement: `hyprctl dispatch 'hl.dsp.focus({ workspace = "N" })'`.
  - `dusky_shell_switcher.py` records active workspace on initialization and passes it to `dusky_shell_switch.sh`.
  - `dusky_shell_switch.sh` performs multi-stage deferred workspace focus restorations (0ms, 150ms, 500ms, 1000ms) overcoming `focus_on_close = 0` window destruction events.
- **Asset Collection**:
  - Captured 9 high-resolution reference screenshots covering control centers, sidebars, settings, and clipboards into `assets/screenshots/`.
  - Synchronized all production scripts into `bundle/scripts/`.

---

### [2026-10-29 17:35] iNiR Shell Port & 3-Subshell Expansion (iRiS, Material ii, Waffle)
- **Target**: `/home/ubaid/.config/quickshell/inir/` & `/home/ubaid/.config/inir/`
- **Action**: Fully deployed iNiR payload with zero symlinks into an isolated Quickshell subdirectory.
- **Subshells**: Configured runtime switching between 3 distinct subshells:
  1. **iRiS (Default)**: Dynamic Island pill bar, IrisPalette, pill controls.
  2. **Material ii**: Top bar, application dock, dual drawer sidebars.
  3. **Waffle**: Windows 11 style bottom taskbar, start menu, action center.
- **Wallpaper Coordination**: Disabled internal background window (`modules.background = false`) and wired `WallpaperSelectorRouter.qml` to `/usr/bin/skwd-wall-v2`.
- **Dynamic Keybindings**:
  - Created `~/user_scripts/hypr/smart_sidebar.sh` bound to `SUPER + Escape`:
    - Dusky: Leave fullscreen (`hyprctl dispatch fullscreen 0`).
    - Serpantinum: Open system popout drawer (`serpantinum msg toggle system`).
    - iNiR: Open right sidebar (`inir sidebarRight toggle`).
  - Updated `smart_launcher.sh` (`ALT + Space`) -> `inir overview toggle`.
  - Updated `smart_lock.sh` (`SUPER + M`) -> `inir lock lock`.
  - Updated `smart_control_center.sh` (`SUPER + Space`) -> `inir controlPanel toggle`.
- **Universal Switcher Expansion**:
  - Upgraded `dusky_shell_switch.sh` to support `--dusky`, `--serpantinum`, `--inir-iris`, `--inir-ii`, `--inir-waffle`.
  - Upgraded `dusky_shell_switcher.py` (GTK LayerShell GUI) with cards and hotkeys for all 5 configurations.
- **Documentation Overhaul**:
  - Renamed `/home/ubaid/Public/serpantinum_dusky_docs/` to `/home/ubaid/Public/dusky_shell_porting_guide/`.
  - Created partitioned `serpantinum/` and `inir/` documentation suites.
  - Authored `04_AI_AGENT_PORTING_PLAYBOOK.md` detailing the automated 7-phase porting algorithm.

---

### [2026-10-28 19:48] Standalone Quickshell Deployment
- **Target**: `/home/ubaid/.config/quickshell/`
- **Action**: Fully copied all QML components (`bar`, `widgets`, `dock`, `popouts`, `syspanel`, `media`, `calendar`, `network`, `volume`, `guide`, `reusables`, `singletons`), assets (`assets/matugen`, `assets/shaders`, `assets/fonts`), and scripts (`scripts/`).
- **Rationale**: User requested physical copies instead of symlinks so that `/home/ubaid/Public/serpantinum` can be deleted in the future without breaking anything.

### [2026-10-28 19:50] Configuration Initialization
- **File**: `/home/ubaid/.config/serpantinum/settings.json`
- **Action**: Created configuration file reflecting user requirements:
  - `widgets.enabled = true`
  - `dock.enabled = true`
  - `popouts.enabled = true`
  - `bar.enabled = false` (managed via switcher script; Waybar remains active initially)
  - `launcher.enabled = false` (preserves native Rofi)
  - `clipboard.enabled = false` (preserves native Dusky clipboard)
  - `lock.enabled = false` (preserves native Hyprlock and lid switch)
  - `polkit.enabled = false` (preserves native `dusky_polkit.service`)
  - `idle.enabled = false` (preserves native `hypridle.service`)
  - `notifications.enabled = false` (preserves native `mako.service`)
  - `wallpaper.enabled = false` (preserves native `awww-daemon` & `skwd-walld`)

### [2026-10-28 19:56] Standalone Binaries
- **Files**: `/home/ubaid/.local/bin/serpantinum`, `/home/ubaid/.local/bin/serpantinumd`
- **Action**: Installed standalone scripts in `~/.local/bin/` defaulting to `SERPANTINUM_DIR="$HOME/.config/quickshell"`.
- **Modifications**:
  - `serpantinumd`: Added check for `focusDaemonEnabled`. `focus_daemon.py` is disabled by default on boot unless explicitly enabled in settings or through the Control Center.

### [2026-10-28 19:58] Dusky Matugen Integration
- **File**: `/home/ubaid/.config/matugen/config.toml`
- **Action**:
  1. Fixed a pre-existing syntax error (stray `'''` from a partially commented block).
  2. Appended `[templates.serpantinum_quickshell]` pointing to `/home/ubaid/.config/quickshell/assets/matugen/templates/serpantinum_matugen_colors.json.template` with output to `~/.local/state/serpantinum/qs_colors.json`.
  3. Verified generation: `qs_colors.json` generated successfully.

### [2026-10-28 20:14] Dusky Bar Switcher Script
- **File**: `/home/ubaid/user_scripts/hypr/dusky_bar_switch.sh`
- **Action**: Created high-precision state manager to toggle and switch between native Waybar and Serpantinum Bar.
- **Features**:
  - Concurrency lock (`flock`)
  - State persistence in `~/.local/state/dusky/active_bar`
  - Interactive Rofi menu when run without args
  - CLI flags: `--waybar`, `--serpantinum`, `--toggle`, `--status`, `--autostart`
  - Calls `waybar_toggle.sh` to safely stop/start Waybar without orphaned processes
  - Automatically updates `~/.config/serpantinum/settings.json` and signals Quickshell reload

### [2026-10-28 20:15] Hyprland Integration (`edit_here`)
- **Files**:
  - `/home/ubaid/.config/hypr/edit_here/source/autostart.lua`:
    Replaced direct call to `waybar_toggle.sh` with `dusky_bar_switch.sh --autostart`, followed by `serpantinumd start`.
  - `/home/ubaid/.config/hypr/edit_here/source/keybinds.lua`:
    Added hotkeys:
    * `SUPER + ALT + W`: Open Desktop Widget Redactor
    * `SUPER + ALT + B`: Open Dusky Bar Switcher interactive menu
    * `SUPER + N`: Open Control Center / System Panel
    * `SUPER + M`: Open Audio Mixer popout
    * `SUPER + SHIFT + M`: Open Music Player & Equalizer popout
    * `SUPER + K`: Open Calendar & Weather popout

### [2026-10-28 20:16] Control Center Focus Mode Quick Action
- **File**: `/home/ubaid/.config/quickshell/syspanel/SystemPanelQuickActions.qml`
- **Action**: Added dedicated `QuickActionBtn` (`focusBtn`, icon `󰄉`) to the Quick Settings row.
- **Behavior**:
  - Left-click: Toggles `focus_daemon.py` on and off, updates `focusDaemonEnabled` setting.
  - Right-click: Opens the Digital Wellbeing tab in Serpantinum settings.
  - Background process monitor polls every 3s when panel is open to reflect live state.

### [2026-10-28 20:17] Native Desktop Right-Click Menu & Backdrop
- **Files**:
  - `/home/ubaid/.config/quickshell/shell.qml`:
    Added transparent `PanelWindow` backdrop on `WlrLayer.Background` to catch right clicks on wallpaper and trigger `DesktopMenuController`.
  - `/home/ubaid/.config/quickshell/popouts/DesktopMenu.qml`:
    Updated actions to bind directly to Dusky scripts:
    * "Select Wallpaper" -> runs `dusky-papers` or Dusky's wallpaper selector
    * "Open Terminal" -> launches native `foot` / `kitty`
    * Shuffle Wallpaper -> runs `$HOME/user_scripts/theme_matugen/theme_ctl.sh next`
    * Lock Screen -> triggers Dusky's `hyprlock`

### [2026-10-28 20:23] Physical File Separation & Quickshell Validation
- **Action**: Per user instruction to avoid symlinks, removed all symlinks in `~/.config/quickshell` and copied the real directories (`assets/`, `scripts/`, QML files).
- **Validation**: Executed `timeout 3s quickshell -p ~/.config/quickshell/shell.qml`:
  - Resolved `Quickshell.Wayland` import for backdrop window.
  - Confirmed `INFO: Configuration Loaded` with all singletons, widgets, dock, and popouts operating properly.
  - Synchronized Matugen output directly to `~/.local/state/serpantinum/qs_matugen_colors.json` and `qs_colors.json`.

### [2026-10-28 20:45] Keybinding Conflict Resolution & Blur Synchronization
- **Problem**: Keybinds `SUPER + M` (Lock Screen), `SUPER + N` (Notification History), `SUPER + K` (Focus Window Up), `SUPER + SHIFT + M` (Spotify), and `SUPER + ALT + W` (Waybar Layout Swapper) were colliding with native Dusky functionality.
- **Resolution**:
  - Restored all native Dusky shortcuts to their original behaviors.
  - Re-mapped all Serpantinum popouts and redactors to the completely unassigned **`SUPER + CTRL`** modifier tier:
    * `SUPER + CTRL + W`: Widget Redactor
    * `SUPER + CTRL + B`: Bar Switcher
    * `SUPER + CTRL + S`: Control Center / System Panel
    * `SUPER + CTRL + V`: Volume & Audio Stream Mixer
    * `SUPER + CTRL + M`: Music Player & EQ Popout
    * `SUPER + CTRL + C`: Calendar & Weather Popout
  - Reloaded Hyprland configuration via `hyprctl reload config-only`.
- **Blur Mode Synchronization (`SUPER + ALT + .`)**:
  - Added `duskyBlurWatcher` in `ThemeBackend.qml` watching `~/.config/dusky/settings/opacity_blur`.
  - Updated `syncElementOpacity()` to set `elementOpacity = 1.0` (100% solid) when blur is disabled, and `0.85` (translucent) when blur is enabled.
  - Added instant IPC notification hook into `/home/ubaid/user_scripts/hypr/hypr_blur_opacity_shadow_toggle.sh`.


### [2026-10-28 21:44] Phase 3: Universal Multi-Shell Switcher Architecture & Final Polish

- **File Created**: [`/home/ubaid/user_scripts/hypr/dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh)
  - Core atomic profile switching engine with `flock` locking at `/tmp/dusky_shell_switch.lock`.
  - Seamlessly controls Waybar, Mako notification daemon, Quickshell top bar, notifications, lockscreen, and dock.
  - State tracked persistently at `~/.local/state/dusky/active_shell`.

- **File Created**: [`/home/ubaid/user_scripts/hypr/dusky_shell_switcher.py`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switcher.py)
  - Standalone GTK3 + GtkLayerShell centered popup menu.
  - Zero dependency on Rofi, Waybar, or Quickshell (fully decoupled).
  - Supports keyboard navigation (`[↑/↓]`, `[1/2]`, `[Enter]`, `[Esc]`) and mouse clicks.
  - Styled with dynamic Matugen CSS.

- **File Created**: [`/home/ubaid/.config/matugen/templates/shell-switcher.css`](file:///home/ubaid/.config/matugen/templates/shell-switcher.css)
  - Dynamic Matugen stylesheet template for the Universal Shell Switcher.

- **File Edited**: [`/home/ubaid/.config/matugen/config.toml`](file:///home/ubaid/.config/matugen/config.toml)
  - Registered `[templates.shell_switcher]` generating `~/.config/matugen/generated/shell-switcher.css`.

- **File Edited**: [`/home/ubaid/.config/hypr/edit_here/source/window_rules.lua`](file:///home/ubaid/.config/hypr/edit_here/source/window_rules.lua)
  - Added Hyprland layer blur rules for Quickshell (`quickshell`, `qs-master`, `qs-dock`, `desktopmenu`, `sidemusic`, `dockappmenu`, `traymenu`, `osd`, `qs-popups`, `qs-applauncher`, `qs-clipboard`, `dusky-shell-switcher`).

- **File Edited**: [`/home/ubaid/.config/hypr/edit_here/source/keybinds.lua`](file:///home/ubaid/.config/hypr/edit_here/source/keybinds.lua)
  - Bound `SUPER + CTRL + B` to `dusky_shell_switcher.py`.
  - Refined `SUPER + CTRL + [W, S, V, M, C]` to toggle cleanly without conflicts.

- **File Edited**: [`/home/ubaid/.config/quickshell/shell.qml`](file:///home/ubaid/.config/quickshell/shell.qml)
  - Moved desktop backdrop `PanelWindow` from `WlrLayer.Background` to `WlrLayer.Bottom`, guaranteeing right-click menu functionality when using `skwd-wall` / `skwd-paper`.

- **File Edited**: [`/home/ubaid/.config/quickshell/popouts/DesktopMenu.qml`](file:///home/ubaid/.config/quickshell/popouts/DesktopMenu.qml)
  - Moved `WlrLayershell.layer` to `WlrLayer.Top`.
  - Added "Switch Desktop Shell" entry in right-click context menu.

- **File Edited**: [`/home/ubaid/.config/quickshell/syspanel/SystemPanelQuickActions.qml`](file:///home/ubaid/.config/quickshell/syspanel/SystemPanelQuickActions.qml)
  - Added `shellSwitcherBtn` (`󱂬`) quick action button to the System Panel (left-click opens menu, right-click toggles instantly).

- **File Edited**: [`/home/ubaid/.local/bin/serpantinum`](file:///home/ubaid/.local/bin/serpantinum) & [`/home/ubaid/.config/quickshell/scripts/qs_manager.sh`](file:///home/ubaid/.config/quickshell/scripts/qs_manager.sh)
  - Fixed QML path search from non-existent `$SERPANTINUM_DIR/quickshell/` to `$SERPANTINUM_DIR/`.
  - Made `serpantinum launch widgetredactor` directly invoke IPC `redactor toggle`.
  - Fixed argument count handling in `send_qs_ipc`.

- **Documentation Files Added**:
  - [`08_TASKS_AND_ARCHITECTURE.md`](file:///home/ubaid/Public/dusky_shell_porting_guide/serpantinum/08_TASKS_AND_ARCHITECTURE.md)
  - [`04_AI_AGENT_PORTING_PLAYBOOK.md`](file:///home/ubaid/Public/dusky_shell_porting_guide/04_AI_AGENT_PORTING_PLAYBOOK.md)


### [2026-10-29 08:42] Phase 4: Native Polish, Audio Visualizer, Sound FX, & Duskytunes Fixes

- **Sound FX Path Fix**: Fixed broken relative path in [`Sounds.qml`](file:///home/ubaid/.config/quickshell/singletons/audio/Sounds.qml) (`soundsDir` pointed to non-existent `/../assets/sounds/`; corrected to `$Caching.qsDir/assets/sounds/`). Restored all UI click, toggle, and equalizer sound effects.
- **Cover Art & Lyrics Fix**: Fixed broken relative path in [`art_fetch.sh`](file:///home/ubaid/.config/quickshell/media/art_fetch.sh) (`caching.sh` failed to source, causing `/covers` permission errors). Now downloads, caches, blurs, and displays album art and lyrics for Duskytunes and all MPRIS players.
- **Native Equalizer / Visualizer**: In [`Cava.qml`](file:///home/ubaid/.config/quickshell/singletons/audio/Cava.qml), configured `[input] method = pipewire, source = auto`. Hooked Cava directly into PipeWire with active bar listeners, enabling real-time audio visualization across the bar and desktop widgets.
- **12-Hour Clock Format**: Updated `time.format` to `"hh:mm AP"` in [`settings.json`](file:///home/ubaid/.config/serpantinum/settings.json), switching all clock widgets and bar time indicators to 12-hour AM/PM format.
- **Dock Terminal to Kitty**: Changed pinned terminal from `Foot` to `Kitty` (`kitty.desktop`) in [`settings.json`](file:///home/ubaid/.config/serpantinum/settings.json).
- **Native Wallpaper Selector (`skwd-wall`)**: In [`ThemeWallpaperPreview.qml`](file:///home/ubaid/.config/quickshell/guide/theme/ThemeWallpaperPreview.qml), mapped "Select wallpaper" directly to `skwd-wall-v2`. In [`ThemeTabState.qml`](file:///home/ubaid/.config/quickshell/guide/theme/ThemeTabState.qml), added watcher for Dusky's `dark_wal` state so Serpantinum settings preview reflects wallpapers chosen via `skwd-wall`.
- **Dusky Native Isolation**: Updated [`dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh) to kill all Quickshell processes, widgets, and background daemons completely when switching to Dusky mode. Removed redundant `serpantinumd` call from [`autostart.lua`](file:///home/ubaid/.config/hypr/edit_here/source/autostart.lua) so Serpantinum only starts when its profile is active.
- **Layer Blur Refinement**: Updated [`window_rules.lua`](file:///home/ubaid/.config/hypr/edit_here/source/window_rules.lua) with exact namespace matching, `xray = true`, and `ignore_alpha = 0.54` to match Waybar. Set `elementOpacity = 0.78` and `blurBackground = true` in [`ThemeBackend.qml`](file:///home/ubaid/.config/quickshell/singletons/theme/ThemeBackend.qml) when Dusky blur is active.

---

### [2026-10-29 10:50] Phase 5: Architecture Hardening, Minimal Switcher UI & Blur-Solid Sync Fix

- **Zero Duplicate Bars & Single-Instance Guarantee**:
  - Diagnosed root cause of duplicate bars: child processes (`waybar`) inherited open file descriptors (`FD 200`) from previous `flock` implementations, locking out subsequent switch requests while running in the background.
  - Replaced file locking with an atomic POSIX directory lock (`/tmp/dusky_shell_switch.lock`) with automatic stale-lock clearance.
  - Fully detached background daemon execution using `setsid nohup ... </dev/null >/dev/null 2>&1 & disown` in [`dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh) and updated `/home/ubaid/.local/bin/serpantinumd` to redirect quickshell stdio, completely eliminating subshell stdout blocking.
  - Ensured switching between Dusky and Serpantinum executes complete, instantaneous teardown of the opposite shell.
- **Minimal Aesthetic Switcher UI**:
  - Overhauled [`dusky_shell_switcher.py`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switcher.py) and [`shell-switcher.css`](file:///home/ubaid/.config/matugen/templates/shell-switcher.css) to eliminate visual bloat, badges, and long descriptions.
  - Compact 320px width, sleek card geometry, refined typography, and active indicator dot.
  - Single-keystroke selection: `1` or `d` for Dusky Native, `2` or `s` for Serpantinum, `Enter` to apply selection, `Esc` to cancel.
- **Instant Blur vs Solid Mode Synchronization**:
  - Resolved state-lag inversion bug where toggling blur made Serpantinum unblurred-transparent instead of solid.
  - [`hypr_blur_opacity_shadow_toggle.sh`](file:///home/ubaid/user_scripts/hypr/hypr_blur_opacity_shadow_toggle.sh) now passes explicit `$TARGET_STATE` directly via Quickshell IPC `syncElementOpacity("$TARGET_STATE")`.
  - Updated [`ThemeBackend.qml`](file:///home/ubaid/.config/quickshell/singletons/theme/ThemeBackend.qml) to immediately apply `elementOpacity = 1.0` (100% solid) when blur is OFF and `elementOpacity = 0.78` (dual-kawase translucent) when blur is ON, while adding `reload()` to `duskyBlurWatcher` on disk changes.
- **Hyprland Layer Rules Added**:
  - Added layer rules in [`window_rules.lua`](file:///home/ubaid/.config/hypr/edit_here/source/window_rules.lua) for `^qs-widget-.*$` desktop widgets and `^dusky-shell-switcher$`. Explicitly assigned `WlrLayershell.namespace: "quickshell"` to the bar in [`Bar.qml`](file:///home/ubaid/.config/quickshell/bar/Bar.qml).

---

### [2026-10-29 11:45] Phase 7: Brightness Engine Repair, Dual OSD / Mako Elimination, & UI Audio Restoration

- **Brightness Backend & OSD Fix**:
  - Diagnosed root cause of non-functioning brightness: QML files referenced non-existent `Caching.qsDir + "/../scripts/brightness.sh"` (`~/.config/scripts/brightness.sh`).
  - Added `readonly property string scriptsDir: (qsDir + "/scripts")` in [`Caching.qml`](file:///home/ubaid/.config/quickshell/singletons/system/Caching.qml).
  - Created safety symlink `~/.config/scripts -> ~/.config/quickshell/scripts` to guarantee foolproof resolution across all processes and scripts.
  - Corrected script invocations in [`OsdController.qml`](file:///home/ubaid/.config/quickshell/singletons/widgetcontrols/OsdController.qml), [`Osd.qml`](file:///home/ubaid/.config/quickshell/popouts/Osd.qml), [`SystemPanel.qml`](file:///home/ubaid/.config/quickshell/syspanel/SystemPanel.qml), [`SystemPanelSliders.qml`](file:///home/ubaid/.config/quickshell/syspanel/SystemPanelSliders.qml), [`Launcher.qml`](file:///home/ubaid/.config/quickshell/launcher/Launcher.qml), and [`launch_daemon.sh`](file:///home/ubaid/.config/quickshell/guide/wellbeing/launch_daemon.sh).
  - Restored `brightness.sh watch` (`inotifywait` on `/sys/class/backlight/*/brightness`) and `brightness.sh get`. Display brightness sliders and keyboard brightness controls now respond smoothly and display Serpantinum's native OSD.
- **Mako Isolation & Double OSD Elimination**:
  - Prevented DBus activation race condition where `notify-send` auto-started `mako.service` before Quickshell claimed `org.freedesktop.Notifications`.
  - In [`dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh), `mako.service` is masked via `systemctl --user mask mako.service` when Serpantinum is active, and unmasked when switching to Dusky Native.
  - Quickshell now exclusively owns `org.freedesktop.Notifications` in Serpantinum mode with zero Mako interference.
  - In [`osd_router.sh`](file:///home/ubaid/user_scripts/mako_osd/osd_router/osd_router.sh), detected active shell: skips sending synthetic DBus notifications when Serpantinum is active, allowing Quickshell's native OSD to render cleanly without duplicate notification banners.
- **Audio Feedback Restoration**:
  - Restored navigation click sound effects in [`GuideSidebar.qml`](file:///home/ubaid/.config/quickshell/guide/GuideSidebar.qml) for settings tab and subtab selection.
  - Added click and toggle sound effects to [`MusicEqView.qml`](file:///home/ubaid/.config/quickshell/media/MusicEqView.qml) and [`MusicEqualizerState.qml`](file:///home/ubaid/.config/quickshell/media/MusicEqualizerState.qml) when adjusting equalizer band sliders, stereo/mono toggles, balance sliders, and dynamic audio modes.
- **12-Hour Clock Fallback Enforced**:
  - Updated fallback time format in [`DateTime.qml`](file:///home/ubaid/.config/quickshell/singletons/system/DateTime.qml) from `"HH:mm:ss"` to `"hh:mm AP"`.
  - Enforced `.general.time_format = "hh:mm AP"` in [`settings.json`](file:///home/ubaid/.config/serpantinum/settings.json).
- **Process Leak Prevention**:
  - Added cleanup rules for `inotifywait.*serpantinum` and `inotifywait.*backlight` inside `kill_serpantinum_all` in [`dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh).

---

### [2026-10-29 15:20] Phase 8: Coffee Mode Hold Animation, Native Bar Power Module, Wellbeing Engine, & Dynamic Keybinds

- **Coffee Mode & Wayland Idle Inhibition Engine**:
  - Loaded `Idle {}` component from `idle/Idle.qml` in [`shell.qml`](file:///home/ubaid/.config/quickshell/shell.qml), creating native `Quickshell.Wayland.IdleInhibitor` when caffeine is active.
  - Added `onRawSettingsChanged` reactivity in [`Idle.qml`](file:///home/ubaid/.config/quickshell/idle/Idle.qml) for instant state synchronizations.
  - Overhauled [`SystemPanelQuickActions.qml`](file:///home/ubaid/.config/quickshell/syspanel/SystemPanelQuickActions.qml):
    - **Normal Click**: Toggles permanent/indefinite caffeine (`∞`, `coffeeEndTime = 0`).
    - **Press & Hold (500ms)**: Plays continuous charging sound (`reusables/fillbutton/charge_loop.wav`), animates vertical progress fill (`fillLevel: 0 -> 1.0`), plays confirmation tone (`button.wav`), and opens an anchored timer selector popup.
    - **Duration Picker Card**: Provides selectable timer options: `30 Minutes`, `1 Hour`, `5 Hours`, `Permanent`. Clicking an option applies the duration with audio feedback.
- **Native Power Module in Serpantinum Bar & Control Center**:
  - Registered `power` module in [`BarModuleRegistry.qml`](file:///home/ubaid/.config/quickshell/bar/BarModuleRegistry.qml) with `button` and `icon` variants and normalized aliases (`power`, `session`, `shutdown`).
  - Created [`PowerFace.qml`](file:///home/ubaid/.config/quickshell/bar/faces/power/PowerFace.qml) supporting both `button` and `icon` styling with red accent hovers, sound feedback, and a sleek floating popup with options: `Shutdown`, `Restart`, `Suspend`, `Lock`, `Logout`.
  - Created [`BarPowerCard.qml`](file:///home/ubaid/.config/quickshell/guide/bar/modules/BarPowerCard.qml) and integrated it into [`BarModulesTab.qml`](file:///home/ubaid/.config/quickshell/guide/bar/BarModulesTab.qml) and [`BarModulesSettings.qml`](file:///home/ubaid/.config/quickshell/guide/bar/modules/BarModulesSettings.qml) for full Control Center configurability.
  - Added `"power"` to default bar layout in [`settings.json`](file:///home/ubaid/.config/serpantinum/settings.json).
- **Digital Wellbeing & Focus Time Engine**:
  - Resolved path fallbacks in [`focus_daemon.py`](file:///home/ubaid/.config/quickshell/guide/wellbeing/focus_daemon.py) and [`get_stats.py`](file:///home/ubaid/.config/quickshell/guide/wellbeing/get_stats.py) to point to `~/.local/state/serpantinum/focustime` and `/run/user/1000/serpantinum/focustime`.
  - Implemented resilient Hyprland socket auto-discovery probing `$XDG_RUNTIME_DIR/hypr/` and `/tmp/hypr/` when signature variables are unexported.
  - Enabled `"focusDaemonEnabled": true` in [`settings.json`](file:///home/ubaid/.config/serpantinum/settings.json) and wired auto-start into [`shell.qml`](file:///home/ubaid/.config/quickshell/shell.qml) and [`dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh).
  - Loaded `WellbeingLimitOverlay {}` in [`shell.qml`](file:///home/ubaid/.config/quickshell/shell.qml) for app usage limit alerts.
- **Serpantinum Lockscreen & Dynamic Keybinding System**:
  - Enabled `"lock": { "enabled": true }` in [`settings.json`](file:///home/ubaid/.config/serpantinum/settings.json) to activate Serpantinum's `WlSessionLock` and IPC listener.
  - Symlinked `~/.cache/current_wallpaper -> ~/.cache/serpantinum/wallpaper/current_wallpaper.png` and updated [`LockBackdrop.qml`](file:///home/ubaid/.config/quickshell/lock/LockBackdrop.qml) so Serpantinum lockscreen immediately inherits the active wallpaper.
  - Created smart dispatchers in `~/user_scripts/hypr/`:
    - [`smart_lock.sh`](file:///home/ubaid/user_scripts/hypr/smart_lock.sh): Routes lock to `scripts/lock.sh` if Serpantinum is active; routes to `hyprlock` if Dusky is active.
    - [`smart_launcher.sh`](file:///home/ubaid/user_scripts/hypr/smart_launcher.sh): Routes launcher to `qs_manager.sh toggle launcher` in Serpantinum; routes to `rofi` in Dusky.
    - [`smart_control_center.sh`](file:///home/ubaid/user_scripts/hypr/smart_control_center.sh): Routes control center to `qs_manager.sh toggle syspanel` in Serpantinum; routes to native GTK control center in Dusky.
  - Forwarded [`user_scripts/hyprlock/lock.sh`](file:///home/ubaid/user_scripts/hyprlock/lock.sh) to `smart_lock.sh`.
  - Updated [`keybinds.lua`](file:///home/ubaid/.config/hypr/source/keybinds.lua) (`SUPER + M`, `ALT + SPACE`, `SUPER + SPACE`) to use the dynamic dispatchers, eliminating all keybinding collisions.
- **Comprehensive Master Documentation**:
  - Greatly expanded [`04_AI_AGENT_PORTING_PLAYBOOK.md`](file:///home/ubaid/Public/dusky_shell_porting_guide/04_AI_AGENT_PORTING_PLAYBOOK.md) into a 10-chapter architectural manual covering rules for Widgets, Menus, Launchers, Lockscreen, Bars, Daemons, and the 10 Golden Rules of Shell Porting.

---

### [2026-10-29 15:45] Phase 9: Coffee Mode Hold Audio & Hit-Testing, Super+Space Control Center Routing, & Bar Power Module in Settings

- **Coffee Mode Hold Animation & Hit-Testing Refinements**:
  - Replaced invalid `Sounds.playSfxLoop` call with `Sounds.playUntilStopped("reusables/fillbutton/charge_loop.wav", 0.6, false)` guarded by `typeof Sounds !== "undefined"`, eliminating JavaScript TypeError exception that prevented `fillAnim` from starting.
  - Added `isHeldTriggered` boolean flag to `QuickActionBtn`: prevents mouse release event from triggering a regular left-click when the button was held for the duration.
  - Reparented `coffeePickerCard` and its dismisser `MouseArea` to `view.panel` with coordinate translation via `mapToItem`: resolved Qt Quick hit-testing boundary clipping where mouse events were dropped by the parent Item. Selecting options (`30 Minutes`, `1 Hour`, `5 Hours`, `Permanent`) and clicking outside to dismiss now registers with 100% reliability.
  - Standard left-click toggles permanent mode with the coffee icon lit in warm peach and displaying `"∞"` on hover, while timed selections display the remaining countdown cleanly.
- **Super + Space Dynamic Routing to Serpantinum Settings / Control Center**:
  - Updated [`smart_control_center.sh`](file:///home/ubaid/user_scripts/hypr/smart_control_center.sh) to execute `bash "$HOME/.config/quickshell/scripts/settings.sh" toggle` in Serpantinum mode, directly opening Serpantinum's rich Settings / Control Center window instead of the right sidebar.
- **Bar Power Module in Serpantinum Settings / Control Center**:
  - Added `"power": "Power"` to `labels`, `"power": ""` to `icons`, `"power": ThemeBackend.red` to `colors`, and `"power"` to `defaultBarSettings.modules.right` in [`BarGeneralState.qml`](file:///home/ubaid/.config/quickshell/guide/bar/general/BarGeneralState.qml). The Power module is now fully visible and draggable in the visual bar layout editor.
  - Added power module localization strings to [`en.json`](file:///home/ubaid/.config/quickshell/assets/languages/en.json).
  - Promoted [`BarPowerCard.qml`](file:///home/ubaid/.config/quickshell/guide/bar/modules/BarPowerCard.qml) to the top of [`BarModulesTab.qml`](file:///home/ubaid/.config/quickshell/guide/bar/BarModulesTab.qml) immediately under `BarMenuCard` for quick configuration.
  - Fully indexed search keywords for the Power module (`power`, `shutdown`, `restart`, `reboot`, `lock`, `suspend`, `logout`) in the Settings search bar.
- **Reliable Quickshell In-Process Hot-Reload**:
  - Added reactive `FileView` to [`Main.qml`](file:///home/ubaid/.config/quickshell/Main.qml) watching `~/.local/state/serpantinum/reload_trigger` with `onFileChanged: Quickshell.reload(true)`, enabling instant and crash-free reloads across all desktop components.

---

### [2026-10-29 16:05] Phase 10: Digital Wellbeing Master Control, Robust Path Discovery & UI Overhaul

- **Master Focus Tracking Service Controls in Settings**:
  - Added **"Track Active Screen Time"** master toggle card with live status indicator (`Active` / `Stopped`) at the top of [`WellbeingSettingsView.qml`](file:///home/ubaid/.config/quickshell/guide/wellbeing/WellbeingSettingsView.qml).
  - Added a live status badge button in the top navigation bar of [`WellbeingHeader.qml`](file:///home/ubaid/.config/quickshell/guide/wellbeing/WellbeingHeader.qml): `[ 󰄉 Tracking ON ]` / `[ 󰄉 Tracking OFF ]`. Clicking it toggles the service instantly with continuous process supervision.
  - Replaced the plain "No data" placeholder in [`WellbeingBottomPanel.qml`](file:///home/ubaid/.config/quickshell/guide/wellbeing/WellbeingBottomPanel.qml) with an interactive status card. If tracking is stopped, a clear explanation is shown alongside a **"Start Tracking Service"** action button.
- **Resilient Multi-Path Runtime & State File Mirroring**:
  - In [`focus_daemon.py`](file:///home/ubaid/.config/quickshell/guide/wellbeing/focus_daemon.py), implemented `_get_run_dir()` probing `/tmp/serpantinum/focustime`, `$QS_RUN_FOCUSTIME`, `$XDG_RUNTIME_DIR/serpantinum/focustime`, and falling back gracefully to persistent `~/.local/state/serpantinum/focustime`.
  - Added `write_state_file()` which mirrors `focustime_state.json` to both `/tmp/serpantinum/focustime/` and persistent `~/.local/state/serpantinum/focustime/`.
  - Added fallback process readers in [`WellbeingState.qml`](file:///home/ubaid/.config/quickshell/guide/wellbeing/WellbeingState.qml) (`fallbackReader` and `runStatsPoller()`), so if the live run-dir JSON is ever empty or missing, it queries `~/.local/state/` and SQLite directly via [`get_stats.py`](file:///home/ubaid/.config/quickshell/guide/wellbeing/get_stats.py).
- **Hyprland Socket & Instance Auto-Discovery**:
  - In [`focus_daemon.py`](file:///home/ubaid/.config/quickshell/guide/wellbeing/focus_daemon.py), `HYPRLAND_INSTANCE_SIGNATURE` is automatically probed and exported to `os.environ` upon startup, preventing `hyprctl activewindow -j` failures.
  - Added periodic active window polling every 5 seconds as a safety net against dropped IPC socket focus events.
  - Fixed relative path calculation for `LANG_DIR` so localization dictionaries load cleanly.





---

### [2026-10-29 18:25] Phase 11: iNiR Porting, Theming Lockdown, Double Bar Fix & skwd-wall Integration

- **Dusky System & App Theming Lockdown (Neutralizing Foreign Overwrites)**:
  - Discovered that iNiR's `scripts/colors/apply-gtk-theme.sh` ran on shell boot and overwrote `gsettings`, `~/.config/gtk-3.0/settings.ini`, `gtk-4.0/settings.ini`, `qt5ct.conf`, `qt6ct.conf`, and `xsettingsd.conf` with uninstalled `WhiteSur-dark` and `Fluent-teal-dark` icon themes, breaking icons in Thunar, docks, and apps across the system.
  - Replaced `~/.config/quickshell/inir/scripts/colors/apply-gtk-theme.sh` and all scripts in `~/.config/quickshell/inir/scripts/colors/modules/` (`20-gtk-kde.sh`, `10-terminals.sh`, `30-editors.sh`, `31-zed.sh`, `40-chrome.sh`, `45-firefox.sh`, `50-spicetify.sh`, `60-sddm.sh`, `70-steam.sh`, `80-pear-desktop.sh`, `85-limusic.sh`, `90-cava.sh`, `95-claude-code.sh`) with safe no-ops (`exit 0`).
  - Hardcoded `icon-theme-polarity.sh` and `icon-theme-for-mode.sh` to safely return `Papirus-Dark`.
  - Disabled `wallpaperTheming.enableAppsAndShell`, `enableQtApps`, `enableTerminal`, `enableVesktop`, and `enableZed` in `~/.config/inir/config.json`.
  - Fully restored Dusky native `Papirus-Dark` and `dusky-matugen-b` themes in `gsettings`, `gtk-3.0`, `gtk-4.0`, `qt5ct`, `qt6ct`, and `xsettingsd.conf`, and triggered all Dusky theme publishers (`gtk_colors.py`, `qt_colors.py`, `kde_colors.py`).

- **Resolved Serpantinum Double-Bar Bug on `SUPER + ESC`**:
  - Root cause: `smart_sidebar.sh` called `serpantinum msg toggle system`. The top-level `serpantinum` CLI wrapper called `ensure_daemon()`, which checked `/tmp/serpantinumd.pid`. Since Quickshell was running without that pidfile, `ensure_daemon()` launched a second `serpantinumd start` process, creating a second bar.
  - Fix: Updated `smart_sidebar.sh` to execute `bash "$HOME/.config/quickshell/scripts/qs_manager.sh" toggle system` directly, dispatching via `quickshell ipc call main handleCommand toggle system` with zero process spawning.

- **iNiR Subshell & Missing Bar Fixes**:
  - `IrisGate.official` Bypass: In `~/.config/quickshell/inir/modules/iris/style/IrisGate.qml`, changed `official` to `readonly property bool official: true`, eliminating the gate check that failed in the unified quickshell directory.
  - `enabledPanels` Multi-Family Initialization: In `~/.config/inir/config.json`, populated `enabledPanels` with all identifiers across `iris`, `ii`, and `waffle`. In `shell.qml`, added `root._ensureFamilyPanels(family)` at boot and on family change so subshell loaders always have their required panel IDs active.

- **Desktop Right-Click Context Menu & Wallpaper Pass-Through**:
  - Discovered that setting `"modules.background": false` completely unloaded `Background.qml`, removing the desktop `MouseArea` and breaking the right-click menu (`desktopContextMenu` and `irisDesktopMenu`).
  - Restored `"modules.background": true` in `config.json` and in `dusky_shell_switch.sh`.
  - Set `showInternalStaticWallpaper: false` in `modules/background/Background.qml` and `modules/waffle/background/WaffleBackground.qml`, and `externalWallpaper: true` in `modules/iris/background/IrisBackground.qml`. This renders `Background.qml` as a 100% transparent overlay over `skwd-wall-v2`, preserving desktop right-clicks and widgets without double-wallpaper rendering.

- **Universal `skwd-wall-v2` Wallpaper Integration**:
  - Intercepted `wallpaperSelector`, `wallpaper`, and `coverflowSelector` in `~/.config/quickshell/inir/scripts/inir` to execute `/usr/bin/skwd-wall-v2`.
  - Updated context menu "Change wallpaper" in `Background.qml` and hero action in `IrisDesktopActions.qml` to launch `/usr/bin/skwd-wall-v2`.
  - Updated `WallpaperSection.qml`, `UtilButtons.qml`, `IslandDesktopPage.qml`, and `IrisWallpaperCard.qml` to launch `/usr/bin/skwd-wall-v2`.
  - Updated `qs_manager.sh` in Serpantinum to launch `/usr/bin/skwd-wall-v2` directly on `wallpaper` target.

- **System Dependencies Installed**:
  - Installed missing Arch packages: `qt6-imageformats`, `syntax-highlighting`, `ttf-material-symbols-variable`, `wlsunset` via `pacman -S`.
  - Installed `ttf-roboto-flex` from AUR via `yay -S`.

---

### [2026-10-29 19:40] Phase 12: Wallpaper Unblur, Screenshot Freeze Fix, Clipboard ESC Resolution & Two-Way Matugen Synchronization

- **Hyprland Layer Rule Fix (Unblurring Desktop Wallpaper & Screenshot Region Selector)**:
  - Root cause: Wildcard layer rules in `~/.config/hypr/source/window_rules.lua` (`match = { namespace = "^quickshell.*" }`) and `~/.config/hypr/edit_here/source/window_rules.lua` (`match = { namespace = "^quickshell:.*$" }`) matched fullscreen background surfaces (`quickshell:background`, `quickshell:iris-background`, `quickshell:wBackground`, `quickshell:iiBackdrop`) and screen capture surfaces (`quickshell:regionSelector`, `quickshell:annotationEditor`). This caused Hyprland to apply compositor blur over the entire screen above the root wallpaper, creating a blurred desktop, and caused `regionSelector` to freeze/swallow input during screenshot snips.
  - Solution: Replaced the wildcards with explicit panel/popup namespaces (`quickshell:(bar|dock|iris-chassis|iris-menu|controlPanel|dashboard|equalizer|popup|wAction.*|wStart.*|clipboardPanel)`) and added an explicit `blur = false` rule for backgrounds and selectors (`quickshell:(background|iris-background|wBackground|iiBackdrop|regionSelector|annotationEditor|.*Backdrop|.*catcher|.*Scrim)`).
  - In `~/.config/inir/config.json`, disabled `background.backdrop.enable = false`, `background.effects.enableBlur = false`, and zeroed out `effects.dim` and `effects.dynamicDim`.

- **Screenshot Tool & Clipboard Escape Resolution**:
  - Terminal Clipboard `ESC` Fix: In `/home/ubaid/user_scripts/clipboard/terminal_clipboard.sh`, `cmd_key_escape()` previously executed `printf 'ignore'` in vim normal mode or switched modes from search, completely ignoring the `ESC` key and trapping the user in the window. Updated `cmd_key_escape()` to return `printf 'abort'` unconditionally so pressing `ESC` exits immediately.
  - iNiR Screenshot Copy Streamlining: Rewrote `~/.config/quickshell/inir/scripts/clipboard-copy.sh` to execute `wl-copy` directly via stdin/arguments without creating temporary files or spawning fragile `systemd-run` background units.
  - Shell-Aware Clipboard Keybind (`SUPER + V`): Created `~/user_scripts/hypr/smart_clipboard.sh` and bound `SUPER + V` to it in `~/.config/hypr/source/keybinds.lua`.
    - Serpantinum: toggles `qs-clipboard` via `qs_manager.sh toggle clipboard`.
    - iNiR: toggles `quickshell:clipboardPanel` via `inir clipboard toggle`.
    - Dusky Native: launches `terminal_clipboard.sh` in Foot (or Rofi clipboard).

- **Dynamic Matugen Pipeline & Two-Way Wallpaper Synchronization**:
  - iNiR Matugen Template: Created `~/.config/matugen/templates/inir-colors.json` and added `[templates.inir_quickshell]` to `~/.config/matugen/config.toml`, generating `~/.local/state/quickshell/user/generated/colors.json` with dynamic Material 3 tokens extracted directly by Matugen from the active wallpaper.
  - Unified Wallpaper Synchronizer (`~/user_scripts/hypr/sync_wallpaper.sh`): Implemented a two-way synchronization engine that:
    1. Sets desktop wallpaper using `skwd-wall-still`.
    2. Updates `skwd-wall-v2` (`~/.config/skwd-wall-v2/config.json`).
    3. Updates Dusky native state (`dark_wal` and `current_image`).
    4. Updates Serpantinum (`~/.local/state/serpantinum/current_wallpaper` and `settings.json`).
    5. Updates iNiR (`~/.config/inir/config.json` `background.wallpaperPath` and `wallpaper/path.txt`).
    6. Runs Matugen with `--source-color-index=0 --mode=dark`, updating colors across all 3 shells in parallel.
  - Hooked `switchwall.sh` in iNiR so selecting wallpapers from iNiR shell settings or Coverflow dispatches to `sync_wallpaper.sh`.
  - Added Matugen post_hook `[templates.serpantinum_wallpaper]` in `config.toml` to synchronize configuration paths across all shells whenever Matugen runs.
  - Integrated `sync_wallpaper.sh` into `dusky_shell_switch.sh` for instant synchronization on shell switches.
  - Neutered destructive `gsettings set ... gtk-theme` calls inside `switchwall.sh` `pre_process()` to safeguard GTK3/GTK4 themes and icons.
