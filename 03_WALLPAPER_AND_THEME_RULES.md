# Wallpaper & Theme Coordination Rules

On Dusky Linux, wallpaper management and Material You color generation are centralized services. Ported shells must adhere to strict coordination rules to prevent visual corruption, wallpaper flashing, or excessive GPU memory utilization.

---

## 1. Single Wallpaper Ownership Rule

> [!IMPORTANT]
> **Rule 1**: Only **one** process is permitted to draw on the Wayland background layer (`zwlr_layer_shell_v1` on `ZWLR_LAYER_SHELL_V1_LAYER_BACKGROUND`).

On Dusky Linux:
- The background layer is exclusively managed by **`skwd-wall-v2`** (via `skwd-wall-still` / `awww`).
- Any ported shell that draws a background `PanelWindow` or canvas must have that feature explicitly turned off.

### Configuration Settings per Shell:
- **Serpantinum**: In `~/.config/serpantinum/settings.json`, set `"wallpaper": { "enabled": false }`.
- **iNiR**: In `~/.config/inir/config.json`, set `"modules": { "background": false }`.
- **Vitreus**: Draws no wallpaper. Its picker, random button and `awww` calls are redirected to `skwd-wall-v2` / `skwd-helm` by the installer.

---

## 2. Universal Wallpaper Picker Wiring

> [!TIP]
> **Rule 2**: When a user clicks "Change Wallpaper" in any shell (e.g. desktop right-click menu, settings panel, or status bar button), it must open Dusky's standard wallpaper tool: **`skwd-wall-v2`**.

### Implementation Pattern:
Replace internal wallpaper picker invocations with:
```qml
Quickshell.execDetached(["bash", "-c", "skwd-wall-v2 2>/dev/null || skwd-wall 2>/dev/null"]);
```

### Asking and Setting the Wallpaper from Scripts
```bash
skwd-helm current --json      # path and type (static, video, ...): the only reliable answer
skwd-helm apply <path>        # sets it and runs Matugen
```
`awww query` only knows the last image given to `awww`. With a video or Wallpaper Engine scene it is stale ([G-08](troubleshoot/01_GLOBAL_AND_SYSTEM_ISSUES.md#g-08-shell-switch-covers-a-video-wallpaper-with-an-old-image)).

---

## 3. Matugen Dynamic Theming Integration

Dusky Linux generates colors dynamically from the applied wallpaper using Matugen:
- Generated CSS: `~/.config/matugen/generated/`
- Shell Switcher CSS: `~/.config/matugen/generated/shell-switcher.css`
- Colors JSON: `~/.local/state/dusky/colors.json`

Ported shells should read colors from Dusky's Matugen state or inherit the active GTK/Qt theme colors (`Appearance.colors` in Quickshell).

A shell with its own palette tool can be fed the same way: Vitreus asks a program named `iris`, and a private shim answers with Matugen's colours ([details](vitreus/03_WALLPAPER_AND_THEMING_COORDINATION.md)).
