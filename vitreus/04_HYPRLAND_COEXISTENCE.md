# Vitreus & Hyprland Coexistence

---

## 1. Layers

All surfaces use the namespace `pleamar`.

| Level | Surface |
| :--- | :--- |
| `background` | `awww-daemon` and `skwd-wall`'s surface. Vitreus keeps only 1x1 helper surfaces here |
| `bottom` | Desktop click surface (`wptrans`, patched), clock and widgets |
| `top` | The shell; widgets while they are edited |
| `overlay` | Desktop editor |

> [!CAUTION]
> Do not add a blur rule for `pleamar`. The surfaces cover the whole screen, so blur would hit the wallpaper too. The glass is drawn by Vitreus itself. No Hyprland rule was added for this port.

---

## 2. What Vitreus Tells Hyprland

Only the room for the bar, live, through a workspace rule for the monitor. With the island bar this equals Dusky's gaps; the framed bar needs more. The keeper gives the old gaps back on `TERM`, and the switcher runs `hyprctl reload config-only` afterwards.

Not sent or written: border colours, `vitreus_colors.lua`, `vitreus_hypr.lua`, `vitreus_monitors.lua`, keybinds, autostart lines. `~/.config/hypr/` stays as it was.

---

## 3. System Services

| Service | Owner while Vitreus runs | How |
| :--- | :--- | :--- |
| Notifications | Vitreus | `mako.service` is masked, as for the other shells |
| Volume / brightness OSD | Vitreus | `vitreus` is in `is_quickshell_shell` in `osd_router.sh`, so no second notification appears |
| Idle | `hypridle.service` with Dusky's times | Vitreus no longer restarts it. **Caffeine** stops it, and it is started again when Caffeine ends or the shell is left |
| Polkit | Dusky's agent | Vitreus's agent finds the place taken and stops |
| Power profiles | TLP | `power-profiles-daemon` is not installed |
| Clipboard history | `cliphist`, started by Dusky | Vitreus only reads it |

---

## 4. Screen Lock

`Super + M`, the lid and hypridle all go through `smart_lock.sh`. The lock scene is started with `PLEAMAR_SWAPCHAIN=1`; without it Hyprland ends the lock.

- The switcher refuses to change shells while Vitreus is locked.
- If the lock scene does not answer, `hyprlock` locks instead.

---

## 5. Workspace Retention

Switching keeps the workspace like every other shell (`hl.dsp.focus` pulses, see [G-06](../troubleshoot/01_GLOBAL_AND_SYSTEM_ISSUES.md#g-06-workspace-switcher-drops-focus-to-workspace-2)).
