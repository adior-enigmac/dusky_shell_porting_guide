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
   - Starts `skwd-mini.service`, `skwd-mini-notify.service`, `skwd-mini-tray.service`, `skwd-mini-mail.service`, and `skwd-mini-weather@*.timer`.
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
- `SUPER + SPACE` (`smart_control_center.sh`) -> `skwd-mini --panel --bar-socket "$XDG_RUNTIME_DIR/skwd-mini-bar/control.sock"`
- `SUPER + M` (`smart_lock.sh`) -> `skwd-mini-lock`
- `SUPER + ESC` (`smart_sidebar.sh`) -> `skwd-mini` power popup
- `SUPER + V` (`smart_clipboard.sh`) -> `skwd-launcher-mini --toggle`

### Conflict-Free Keybinds (`bundle/templates/skwd_mini_keybinds_snippet.lua`)
Do **not** blindly `dofile("~/.config/skwd-mini/hyprland.lua")` if you want to preserve Dusky's `SUPER + E`, `SUPER + R`, `SUPER + S`, and `SUPER + ESC`. Instead:
1. Backup configs: `python3 bundle/scripts/safe_config_merger.py --backup`
2. Merge `bundle/templates/skwd_mini_keybinds_snippet.lua` into `~/.config/hypr/edit_here/source/keybinds.lua`:
   - `SUPER + Y` -> `skwd-settings-mini --toggle`
   - `SUPER + A` -> `skwd-mini` Control Panel
   - `SUPER + D` -> Toggle `skwd-mini.service` bar
   - `SUPER + CTRL + F` -> `skwd-files-mini`
   - `SUPER + SHIFT + S` -> `skwd-mini-nowplaying --toggle`
   - `SUPER + ALT + S` -> `skwd-sound-mini`
3. Reload Hyprland: `hyprctl reload`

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
