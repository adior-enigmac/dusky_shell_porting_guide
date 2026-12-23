# Vitreus Porting Playbook for Dusky Linux

This guide lets a developer or AI agent run **Vitreus** as one more switchable shell on Dusky Linux (Arch Linux + Hyprland Lua). Dusky stays the base: `skwd-wall-v2` owns the wallpaper, Matugen owns the colours, and Dusky owns keybinds, GTK/Qt theming and power management.

- **Upstream**: `https://github.com/natepayn3/Vitreus.git`, pinned at `3abe9fe` (MIT)
- **Runtime**: `https://github.com/k4ditano/pleamar.git`, pinned at `1214261` (0.8.16)
- **Switcher ID**: `vitreus`

---

## 1. System Architecture & Coexistence

| What | Where |
| :--- | :--- |
| Shell (patched physical copy) | `~/.config/pleamar/shells/vitreus/` |
| Runtime | `~/.local/bin/pleamar` |
| Helper links | `~/.local/bin/vitreus-*`, `~/.local/bin/vitfetch` |
| User settings and logs | `~/.local/share/pleamar/vitreus/` (and one folder per desktop widget beside it) |
| Palette written by Matugen | `~/.cache/dusky-vitreus/palette.json` |
| Build folder (can be deleted) | `~/.cache/dusky-vitreus-build/` |

Nothing is placed in `~/.config/quickshell/` or `~/.config/hypr/`.

> [!CAUTION]
> **Never run Vitreus's own `install.sh` or `vitreus-update`.** They edit `hyprland.lua`, `hypridle.conf`, the display manager, terminal and shell rc files and default applications, and they remove the patches below. See [V-02](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-02-upstream-installer-takes-over-the-desktop).

---

## 2. Installation

```bash
# 1. Backup
python3 <guide_path>/bundle/scripts/safe_config_merger.py --backup

# 2. Install (no sudo; the first run compiles pleamar, a few minutes)
bash <guide_path>/bundle/vitreus/install_vitreus.sh

# 3. Dispatchers and switcher
cp -f <guide_path>/bundle/scripts/{dusky_shell_switch.sh,dusky_shell_switcher.py,safe_config_merger.py,sync_wallpaper.sh} ~/user_scripts/hypr/
cp -f <guide_path>/bundle/scripts/smart_*.sh ~/user_scripts/hypr/
cp -f <guide_path>/bundle/scripts/osd_router.sh ~/user_scripts/mako_osd/osd_router/osd_router.sh
chmod +x ~/user_scripts/hypr/*.sh ~/user_scripts/hypr/*.py ~/user_scripts/mako_osd/osd_router/osd_router.sh

# 4. Matugen template and [templates.vitreus]
python3 <guide_path>/bundle/scripts/safe_config_merger.py --merge

# 5. Start it
~/user_scripts/hypr/dusky_shell_switch.sh --vitreus
```

What `install_vitreus.sh` does, in order:

1. Refuses to run while Vitreus is the active shell.
2. Checks the required commands and names the missing optional ones.
3. Fetches both sources at their pins and builds `pleamar` if that version is not installed.
4. Exports a clean copy, applies `dusky_patches.py`, adds the shims, builds `vitreus-watch`, `vitreus-wallscan` and `vitreus-inhibit`.
5. Runs `pleamar --check` on five scenes. If one fails, nothing is installed.
6. Moves an older copy to `~/.config/dusky_multishell_backups/vitreus_<timestamp>/` and copies the new one into place.
7. Writes first-start settings only where none exist, and downloads missing theme fonts.

---

## 3. Source Patches

`dusky_patches.py` makes **18 exact replacements in 7 files**. Each must match exactly once, otherwise nothing is written and the script names the patch that no longer fits.

| File | Patches | Why |
| :--- | :--- | :--- |
| `bin/vitreus-keep` | Shims first in `PATH` | [V-03](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-03-shell-reads-a-stale-wallpaper-from-awww) |
| `vitreus.luau` | Watch Matugen's output, re-read the wallpaper on a retheme | V-03, V-04 |
| `vitreus.luau` | Wallpaper picks and picker go to `skwd-wall` | [V-05](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-05-second-wallpaper-picker-and-wallpaper-owner) |
| `vitreus.luau` | Borders not sent, no `vitreus_*.lua` in `~/.config/hypr` | [V-06](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-06-files-and-border-colours-written-into-hyprland) |
| `lockscreen/lockscreen.luau` | Watch Matugen's output | V-03 |
| `wptrans/wptrans.plm` | Desktop click surface on the `bottom` layer | [V-13](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-13-desktop-right-click-dies-after-a-wallpaper-change) |
| `logic/gtk_skin.luau` | GTK skin off, GTK files never written | [V-07](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-07-gtk-skin-overwrites-matugens-gtk-css) |
| `logic/idle.luau` | hypridle not restarted | [V-08](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-08-hypridle-killed-and-restarted-outside-systemd) |
| `logic/updates.luau` | Updater check, apply and announcement disabled | [V-09](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-09-built-in-updater-removes-the-port) |

---

## 4. Universal Smart Keybinds Integration

No keybind was added or changed. Dusky's existing shortcuts reach Vitreus through the dispatchers:

| Shortcut | Dispatcher | Vitreus action |
| :--- | :--- | :--- |
| **Alt + Space** | `smart_launcher.sh` | Search / launcher |
| **Super + Space** | `smart_control_center.sh` | Control Center |
| **Super + Escape** | `smart_sidebar.sh` | myPad |
| **Super + V** | `smart_clipboard.sh` | Launcher in clipboard mode |
| **Super + M** | `smart_lock.sh` | Vitreus lock screen, `hyprlock` if it does not answer |
| **Super + Alt + Space** | `smart_panel.sh` | Workspace overview |
| **Alt + 9** | `smart_bar_toggle.sh` | Bar auto-hide on/off |
| **Super + Ctrl + S**, then `7` or `V` | `dusky_shell_switcher.py` | Switch to Vitreus |

Settings are opened with the gear in the bar. A right click on the empty desktop opens the widget editor.

---

## 5. Updating, Rebuilding, Removing

```bash
# Update: change VITREUS_REV / PLEAMAR_REV / PLEAMAR_VERSION in install_vitreus.sh, then
~/user_scripts/hypr/dusky_shell_switch.sh --dusky
bash <guide_path>/bundle/vitreus/install_vitreus.sh

# Build pleamar again at the same version
bash <guide_path>/bundle/vitreus/install_vitreus.sh --rebuild

# Remove (settings are kept, the shell folder goes to the backups folder)
bash <guide_path>/bundle/vitreus/install_vitreus.sh --remove
```

If a patch no longer fits a newer revision, the installer stops before touching the installed copy. Adjust that patch in `dusky_patches.py`, then run the matrix in the [issue tracker](troubleshooting/00_VITREUS_ISSUE_TRACKER.md).

After `--remove`, `[templates.vitreus]` in `~/.config/matugen/config.toml` is harmless; delete the block by hand if you do not want it.

---

## 6. Visual Reference

| Component | Screenshot |
| :--- | :--- |
| Desktop | [vitreus_desktop.png](../assets/screenshots/vitreus_desktop.png) |
| Launcher | [vitreus_launcher.png](../assets/screenshots/vitreus_launcher.png) |
| Control Center | [vitreus_control_center.png](../assets/screenshots/vitreus_control_center.png) |
| myPad | [vitreus_mypad.png](../assets/screenshots/vitreus_mypad.png) |
| Settings | [vitreus_settings.png](../assets/screenshots/vitreus_settings.png) |
| Desktop widget editor | [vitreus_desktop_editor.png](../assets/screenshots/vitreus_desktop_editor.png) |
| Lock screen | [vitreus_lock.png](../assets/screenshots/vitreus_lock.png) |
| Switcher with 7 entries | [shell_switcher.png](../assets/screenshots/shell_switcher.png) |
