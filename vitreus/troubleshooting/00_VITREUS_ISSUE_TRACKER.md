# Vitreus Shell Issue Tracker

Active record of all issues specific to **Vitreus** within the Dusky Linux multi-shell ecosystem.

---

## Status Legend
* `[FIXED]`: Root-caused, patched and verified live.
* `[WORKAROUND]`: Documented workaround while waiting for upstream.
* `[INVESTIGATING]`: Under diagnosis.

---

## Issue Registry

| Issue ID | Severity | Component | Symptom | Status | Resolution | Detailed Diagnostic |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **V-01** | High | Runtime / Switcher | Quickshell tools, process patterns and QML fixes do not apply | `[FIXED]` | Separate start, stop and dispatch paths built on `pleamar --say` and `vitreus-keep` | [Diagnostic V-01](01_VITREUS_ISSUES_AND_FIXES.md#v-01-not-a-quickshell-shell) |
| **V-02** | Critical | Upstream `install.sh` | It rewrites Hyprland, hypridle, display manager, terminal and default-app settings | `[FIXED]` | Own pinned installer `install_vitreus.sh`, no sudo, physical copy | [Diagnostic V-02](01_VITREUS_ISSUES_AND_FIXES.md#v-02-upstream-installer-takes-over-the-desktop) |
| **V-03** | High | Wallpaper | Lens, lock picture and colours belong to an old image | `[FIXED]` | `awww` shim answering from Matugen's palette file; watch that folder | [Diagnostic V-03](01_VITREUS_ISSUES_AND_FIXES.md#v-03-shell-reads-a-stale-wallpaper-from-awww) |
| **V-04** | Medium | Theming | Accent differs from Dusky's borders and apps | `[FIXED]` | `iris` shim returns Matugen's colours; `intensity` seeded to `medium` | [Diagnostic V-04](01_VITREUS_ISSUES_AND_FIXES.md#v-04-second-palette-engine-and-a-stronger-accent) |
| **V-05** | High | Wallpaper | Its picker sets images behind `skwd-wall`'s back | `[FIXED]` | Picker opens `skwd-wall-v2`; picks go to `skwd-helm apply` | [Diagnostic V-05](01_VITREUS_ISSUES_AND_FIXES.md#v-05-second-wallpaper-picker-and-wallpaper-owner) |
| **V-06** | Medium | Hyprland | `vitreus_*.lua` appear in `~/.config/hypr`; borders change | `[FIXED]` | Copies removed, border colour no longer sent | [Diagnostic V-06](01_VITREUS_ISSUES_AND_FIXES.md#v-06-files-and-border-colours-written-into-hyprland) |
| **V-07** | High | GTK | `gtk-3.0` / `gtk-4.0` CSS replaced | `[FIXED]` | Skin off by default, file writes removed | [Diagnostic V-07](01_VITREUS_ISSUES_AND_FIXES.md#v-07-gtk-skin-overwrites-matugens-gtk-css) |
| **V-08** | High | Idle | `hypridle.service` stops, a stray process runs instead | `[FIXED]` | Restart removed from `logic/idle.luau` | [Diagnostic V-08](01_VITREUS_ISSUES_AND_FIXES.md#v-08-hypridle-killed-and-restarted-outside-systemd) |
| **V-09** | Critical | Updater | An update from Settings would drop all patches | `[FIXED]` | Check, apply and announcement disabled | [Diagnostic V-09](01_VITREUS_ISSUES_AND_FIXES.md#v-09-built-in-updater-removes-the-port) |
| **V-10** | Low | Polkit | The log shows Vitreus's agent failing at start | `[FIXED]` | None needed: Dusky's agent keeps the role | [Diagnostic V-10](01_VITREUS_ISSUES_AND_FIXES.md#v-10-two-polkit-agents) |
| **V-11** | Critical | Screen Lock | The lock closes at once, or a switch leaves the session locked with no lock screen | `[FIXED]` | `PLEAMAR_SWAPCHAIN=1`; switcher refuses while locked; `hyprlock` fallback | [Diagnostic V-11](01_VITREUS_ISSUES_AND_FIXES.md#v-11-lock-screen-ended-by-hyprland-or-by-a-shell-switch) |
| **V-12** | High | Teardown | Scenes return after a kill; frame-bar gaps or stopped hypridle remain | `[FIXED]` | Keepers first, `TERM` before `KILL`, hypridle restored, config reload | [Diagnostic V-12](01_VITREUS_ISSUES_AND_FIXES.md#v-12-scenes-respawn-or-leave-hyprland-gaps-behind) |
| **V-13** | Medium | Desktop | The widget editor no longer opens | `[FIXED]` | `wptrans` moved from `background` to `bottom` | [Diagnostic V-13](01_VITREUS_ISSUES_AND_FIXES.md#v-13-desktop-right-click-dies-after-a-wallpaper-change) |
| **V-14** | Medium | Clipboard | The launcher opens without clipboard history | `[FIXED]` | Wait for the open panel, then `emit launch_hint 3` | [Diagnostic V-14](01_VITREUS_ISSUES_AND_FIXES.md#v-14-super--v-opens-the-app-search) |
| **V-15** | Medium | Bar Toggle | Nothing owns `org.freedesktop.Notifications` while the bar is hidden | `[FIXED]` | Use the shell's own auto-hide (`emit bar_ah_toggle`) | [Diagnostic V-15](01_VITREUS_ISSUES_AND_FIXES.md#v-15-alt--9-also-stops-notifications-and-the-launcher) |

---

## Regression Testing Matrix

Run after every update of the pins in `install_vitreus.sh`:

```bash
SW=~/user_scripts/hypr/dusky_shell_switch.sh

# 1. Single shell (V-01, V-12)
$SW --vitreus; sleep 5
pgrep -fc '[p]leamar --scene'; pgrep -xc waybar; pgrep -xc mako; pgrep -c quickshell
# Expected: 4 or 5, then 0, 0, 0 (another program built on Quickshell, such as Duskytunes, may add to the last)

# 2. Colours match (V-03, V-04)
jq -r .accent ~/.cache/dusky-vitreus/palette.json; jq -r .mint ~/.local/share/pleamar/vitreus/palette.json
# Expected: the same colour twice

# 3. Clipboard mode (V-14)
~/user_scripts/hypr/smart_clipboard.sh; sleep 1; pleamar --say vitreus "get lq" "get panel"
~/user_scripts/hypr/smart_clipboard.sh
# Expected: ^ and launch

# 4. Dusky untouched (V-02, V-06, V-08)
ls ~/.config/hypr | grep -c vitreus; systemctl --user is-active hypridle; pgrep -xc hypridle
# Expected: 0, active, 1

# 5. Clean exit
$SW --dusky; sleep 3; pgrep -fc '[p]leamar --scene'; busctl --user status org.freedesktop.Notifications | grep ^Comm
# Expected: 0, Comm=mako
```

By hand: right click on the desktop after a wallpaper change (V-13), `Super + M` (V-11), `Alt + 9` (V-15).

---

## Guidelines for AI Agents
- Assign the next free ID (`V-16`, ...).
- Add the write-up to [01_VITREUS_ISSUES_AND_FIXES.md](01_VITREUS_ISSUES_AND_FIXES.md), the row above, and the row in `../../troubleshoot/00_MASTER_ISSUE_TRACKER.md`.
