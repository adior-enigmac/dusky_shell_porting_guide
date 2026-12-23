# Skwd Mini Porting & Integration Guide (Dusky Multi-Shell)

> [!IMPORTANT]
> **Original `skwd-mini` Source Files Are NOT Included in This Repository**
>
> By design, the original `skwd-mini` source code/tarball is **not** committed or pushed to this repository.
> **AI Agents:** On the first prompt when setting up or updating `skwd-mini`, **ask the user where their `skwd-mini` source folder or tarball resides** (for example, `~/Downloads/skwd-mini-0.1.0-alpha.2/skwd-mini-0.1.0-alpha.2/`).

---

## 1. Overview

**Skwd Mini** is a Rust-based Wayland desktop shell (bar, control panel, launcher, notifications, lock screen, files, settings, tray, mail, sound EQ, and Spotify now-playing). Within the Dusky Multi-Shell ecosystem (base: **Dusky Native**), `skwd-mini` runs alongside Dusky Native, Serpantinum, and iNiR without colliding on `org.freedesktop.Notifications`, Polkit agents, or Hyprland keybinds.

---

## 2. Prerequisites & Build Installation

### System Dependencies (Arch Linux)
Ensure all build requirements are installed before running the installer:
```bash
sudo pacman -S --needed rust gcc make pkgconf curl wayland libxkbcommon dbus libpulse mbedtls systemd-libs zlib pam polkit libglvnd
```

### Safe Installation (`--no-services`)
Navigate to the user's local `skwd-mini` source directory and run with `--no-services` so systemd does **not** auto-start `skwd-mini-notify.service` or `skwd-mini.service` while another shell is active:
```bash
cd <path_to_skwd_mini_source>
./install.sh --no-services
systemctl --user daemon-reload
```
- Binaries are installed to `~/.local/lib/skwd-mini/releases/<version>` and symlinked into `~/.local/bin/skwd-*`.
- Settings are initialized at `~/.config/skwd-mini/settings.json`.
- `skwd-mini-polkit.service` is automatically skipped because `dusky_polkit.service` is already active as the shared Polkit agent.

---

## 3. Multi-Shell Switcher & Notification Ownership

`skwd-mini-notify.service` claims `org.freedesktop.Notifications` via D-Bus (`Type=dbus`). To prevent conflicts with Dusky's `mako.service` or Quickshell's `NotificationServer` (Serpantinum / iNiR):

1. **Switching TO `skwd-mini`** (`dusky_shell_switch.sh --skwd-mini`):
   - Terminates Dusky (`waybar`, `mako`, masks `mako.service`), Serpantinum, and iNiR.
   - Unmasks `skwd-mini-notify.service`.
   - Saves `~/.local/state/dusky/active_shell` as `skwd-mini`.
   - Syncs wallpaper (`sync_wallpaper.sh`) without disturbing `skwd-walld.service` / `skwd-wall-still`.
   - Starts `skwd-mini.service`, `skwd-mini-notify.service`, `skwd-mini-tray.service`, `skwd-mini-mail.service`, and, if a weather city is set, `skwd-mini-weather@*.timer`. All of them stop when another shell is chosen.
2. **Switching AWAY from `skwd-mini`** (`kill_skwd_mini_all`):
   - Masks `skwd-mini-notify.service` so D-Bus cannot auto-activate it behind another shell.
   - Stops all `skwd-mini*.service` units and terminates any stray `skwd-mini` / `skwd-*-mini` processes (leaving `skwd-walld` and `skwd-wall-still` untouched).
3. **GUI Switcher (`dusky_shell_switcher.py`)**:
   - Lists **Skwd Mini** as option `[6]` (`1..6 Select • Enter Apply • Esc Close`).

---

## 4. Smart Dispatchers & Keybind Merging

### Smart Dispatchers (`~/user_scripts/hypr/smart_*.sh`)
When `active_shell` is `skwd-mini`, standard Multi-Shell shortcuts automatically target `skwd-mini` tools:
- `ALT + SPACE` (`smart_launcher.sh`) -> `skwd-launcher-mini --toggle`
- `SUPER + SPACE` (`smart_control_center.sh`) -> `skwd-settings-mini --toggle`
- `SUPER + ALT + SPACE` (`smart_panel.sh`) -> `skwd-mini --panel --bar-socket "$XDG_RUNTIME_DIR/skwd-mini-bar/control.sock"`
- `ALT + 9` (`smart_bar_toggle.sh`) -> Toggle `skwd-mini.service` (or `waybar` in Dusky)
- `SUPER + M` (`smart_lock.sh`) -> `skwd-mini-lock`
- `SUPER + ESC` (`smart_sidebar.sh`) -> `skwd-mini` power popup
- `SUPER + V` (`smart_clipboard.sh`) -> Uses Dusky's dynamic clipboard (`terminal_clipboard.sh` / `rofi_clipboard.sh`) so `SUPER+V` stays a dedicated clipboard manager instead of opening `skwd-launcher-mini`

### Conflict-Free Keybinds (`bundle/templates/skwd_mini_keybinds_snippet.lua`)
Do **not** blindly `dofile("~/.config/skwd-mini/hyprland.lua")` — that overwrites Dusky's `SUPER + A` (Fullscreen), `SUPER + D` (Float), `SUPER + Y` (Split), `SUPER + E` (Files), `SUPER + R` (Editor), `SUPER + S` (Play/Pause), `SUPER + SHIFT + S` (Screenshot), and `SUPER + ALT + S` (Shader Menu). Instead:
1. Backup configs: `python3 bundle/scripts/safe_config_merger.py --backup`
2. Merge `bundle/templates/skwd_mini_keybinds_snippet.lua` into `~/.config/hypr/edit_here/source/keybinds.lua`:
   - `ALT + 9` -> `smart_bar_toggle.sh` (Dynamic bar toggle)
   - `SUPER + ALT + SPACE` -> `smart_panel.sh` (Dynamic Control Panel / Overview)
   - `SUPER + SHIFT + E` -> `skwd-files-mini`
   - `SUPER + ALT + SHIFT + P` -> `skwd-mini-nowplaying --toggle`
3. Reload Hyprland: `hyprctl reload`

### Matugen Live Palette Integration
To enable Matugen wallpaper colors in `skwd-mini` (including `skwd-mini-notify` toast popups):
1. Deploy `bundle/templates/skwd-mini-colors.json` to `~/.config/matugen/templates/skwd-mini-colors.json`.
2. Add `[templates.skwd_mini]` in `~/.config/matugen/config.toml` outputting to `~/.cache/skwd/colors.json` (with a `post_hook` to restart `skwd-mini-notify.service` when active so toast popups immediately pick up new wallpaper colors).
3. Set `"theme": { "palette_file": "~/.cache/skwd/colors.json" }`, `"bar": { "follow_palette": true }`, and `"style": { "toasts": "classic" }` (to preserve the classic toast style when `style.bar` is `"ledger"`) in `~/.config/skwd-mini/settings.json`.
4. Run `~/user_scripts/hypr/sync_wallpaper.sh` to generate `~/.cache/skwd/colors.json`.

---

## 5. Required Source Patches (Applied Locally Before `./install.sh --no-services`)

Because original `skwd-mini` source files are not stored in this repo, apply these 3 targeted patches to the user's local `skwd-mini` source tree before building:

1. **Notification Deduplication & History Spam Fix (`notifications/src/state.rs`, `notifications/src/server.rs`):**
   - `skwd-mini-notify` originally required `active.sender == sender` for `replaces_id`, which failed for CLI `notify-send -r "$id"` calls (such as `dusky_recorder.sh` blinking every 1s) because each `notify-send` opens a new D-Bus connection. It also ignored `x-canonical-private-synchronous` hints (used by `osd_router.sh` for volume/brightness).
   - **Patch:** Add `sync_tag: Option<String>` to `Active`, match `replaces > 0` across D-Bus connections, match `x-canonical-private-synchronous` / `synchronous` hints to reuse the active notification `id`, and skip appending replacement updates to notification history (`if !replacing`).
2. **12-Hour Clock Format (`bar/src/model.rs`):**
   - `Model::clock()` hardcoded `format!("{:02}:{:02}", now.hour, now.minute)`.
   - **Patch:** Format `self.clock` in 12-hour `AM`/`PM` format (`format!("{hour12:02}:{:02} {period}", now.minute)`).
3. **Mouse Cursor Visibility on Hyprland (`kit/src/wayland.rs`, `bar/src/main.rs`, `bar/src/popup/mod.rs`, `launcher/src/host.rs`, `settings/src/host.rs`):**
   - `skwd-mini` bound `wl_pointer` without setting a cursor shape on `PointerEventKind::Enter`, causing Hyprland to hide the mouse cursor when opening `skwd-mini` overlays via keybinds.
   - **Patch:** Add `pointer_events_cursor!` in `kit/src/wayland.rs` and bind `CursorShapeManager` + `window::Cursor` in `bar`, `bar/popup`, `launcher`, and `settings` so `Shape::Default` is set immediately on pointer enter.
4. **Notification Toast Matugen Palette Fallback (`bar/src/popup/mod.rs`):**
   - `skwd-mini-notify` spawns `skwd-mini --popup notifications --toast` without `--config`, causing `Config::load(None)` to load an empty JSON object and fall back to the built-in purple palette (`#c6a8ef`) instead of `~/.cache/skwd/colors.json`.
   - **Patch:** In `bar/src/popup/mod.rs`, fall back to `skwd_mini_kit::settings::present_default()` when `options.path` and `options.fixture` are `None` so `--toast` loads `~/.config/skwd-mini/settings.json` and `theme.palette_file`.
5. **Settings Bar Category Lag (`kit/src/google.rs`, `settings/src/host.rs`, `settings/src/ui.rs`):**
   - `kit/src/google.rs` (`stored()`) slept `TORN_PAUSE` (`100ms`) whenever `std::fs::read(path)` failed — including `NotFound` when Google Calendar was not connected. Because `BAR` (`SECTIONS[1]`) includes `calendar.google` and `calendar.google_sign_out`, `ui::scene()` and `ui::draw()` hit `google::connected()` on every frame, blocking the UI thread for 200–400ms/frame (~2.5 FPS).
   - `settings/src/host.rs` hardcoded `matches!(self.settings.section, 1 | 2)` in `PointerEventKind::Motion` (matching section `1`, which is `BAR`, instead of `specialized::DISPLAY_SECTION | specialized::CURSOR_SECTION` = `2 | 3`). This forced `self.specialized.pointer_motion()` and full-window redraws (`self.dirty = true`) on every mouse movement in the Bar category.
   - `settings/src/ui.rs` (`draw_patches`) called full `ui::draw()` once **per damage patch** (`N` times per frame during multi-row/navigation animations in `BAR`, multiplying ~5ms × 8–10 patches).
   - **Patch:** In `kit/src/google.rs` (`stored()`), return `None` immediately when `std::fs::read(path)` fails and only sleep `TORN_PAUSE` if the file exists with invalid JSON (actual torn write). In `settings/src/host.rs`, replace `1 | 2` with `specialized::DISPLAY_SECTION | specialized::CURSOR_SECTION`. In `settings/src/ui.rs`, short-circuit `draw_patches` to a single full-canvas `paint` + `finish` pass whenever `patches.len() > 2`.
6. **Center Workspace Switcher & Bar Font Strength (`bar/src/hypr_watch.rs`, `bar/src/workspaces.rs`, `bar/src/{bars,lockbar,render,config,model,session,main}.rs`, `settings/src/{model,schema}.rs`, `kit/src/settings.rs`):**
   - Added a Hyprland `.socket2.sock` workspace watcher (`bar/src/hypr_watch.rs`) and center workspace widget (`bar/src/workspaces.rs`) rendered across all bar styles (`Ledger`, `Classic`, `Rosary`, `Seamline`, `Carriage`, `Masthead`, `Ticker`, and `Split`/`Pill` modes) with click-to-focus and scroll-to-cycle.
   - When music is stopped, workspaces occupy the center zone; when music plays, the music widget takes over and hovering the center temporarily reveals workspaces (`hover-reveal` mode).
   - Added dynamic `BAR` Control Center settings: `bar.workspaces`, `bar.workspace_style` (`numbers`/`dots`/`pills`), `bar.workspace_music_mode` (`hover-reveal`/`always-music`/`always-workspaces`), `bar.workspace_show_empty`, `bar.workspace_count` (1–10), `bar.font_strength` (0–100% multi-tap bar text emboldening), `bar.font_size` (8.0–18.0 px bar text scaling in `Fonts`), and a `temp` (`CPU temperature`) widget (`bar/src/usage.rs`, `bar/src/widget.rs`, `bar/src/model.rs`, `bar/src/session.rs`, `bar/src/lockbar.rs`) reading `/sys/class/hwmon` / `/sys/class/thermal`.
7. **Now Playing Matugen Synced Lyrics & Dim Backdrop (`nowplaying/src/{main.rs,host.rs,lyrics.rs,text.rs,playing.rs,scene.rs,view.rs}`, `nowplaying/src/music/{mod,layout.rs,paint.rs,lyrics_view.rs}`):**
   - Added a `Lyrics` tab (`--lyrics` flag) inside `skwd-mini-nowplaying` (`music::Music`) AND a centered Matugen synced lyrics stage directly below the playback controls on the `Playing` overlay (`SUPER + ALT + SHIFT + P`), reusing `bar/src/lyrics` cache & LRCLIB providers.
   - Renders word/line-synced karaoke sweeps in Matugen `ink.accent`/`ink.text`, an ambient Matugen radial glow behind the active line, `OVERSHOOT` spring bounce on line changes, smooth scroll gliding, hover timestamp badges, and click-to-seek.
   - Added a fullscreen `layer::Dim` (`0xb000_0000`) backdrop behind `skwd-mini-nowplaying` (`nowplaying/src/host.rs`) so lyrics and controls stay legible over busy windows, and clicking outside closes the overlay.
8. **Matugen `makoctl reload` D-Bus Timeout (`~/.config/matugen/config.toml`):**
   - `makoctl reload || :` blocked `matugen` for **25 seconds** on D-Bus (`org.freedesktop.DBus.Error.Timeout`) whenever `mako` was not running (`skwd-mini-notify` owns notifications), delaying `[templates.skwd_mini]` (`~/.cache/skwd/colors.json`) by ~27s. Guarded with `pgrep -x mako >/dev/null && makoctl reload || :` (cuts `matugen` from ~27.5s to ~3.2s).

---

## 5. Verification

```bash
# 1. Confirm active shell state
cat ~/.local/state/dusky/active_shell
# Expected: skwd-mini

# 2. Confirm systemd services are running
systemctl --user list-units 'skwd-mini*' --no-pager

# 3. Confirm skwd-mini-notify owns org.freedesktop.Notifications
busctl --user status org.freedesktop.Notifications | grep -E "PID=|Comm=|CommandLine="
# Expected: Comm=skwd-mini-notif

# 4. Confirm bar layers are rendered
hyprctl layers | grep skwd-mini
# Expected: skwd-mini-left, skwd-mini-center, skwd-mini-right

# 5. Test notification delivery
notify-send -a "Skwd Mini" "Test" "Notifications working!"
```
