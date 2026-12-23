# Vitreus Wallpaper & Theming Coordination

`skwd-wall-v2` is the only wallpaper owner and Matugen the only palette source. Vitreus reads both and writes neither.

---

## 1. Data Flow

```
skwd-wall-v2 / skwd-helm apply / Vitreus "random wallpaper"
        │
        ▼
   skwd-walld ──► draws the image, video or Wallpaper Engine scene
        │
        ▼
     Matugen ──► [templates.vitreus] ──► ~/.cache/dusky-vitreus/palette.json
                                                │
                 post_hook: emit themes_refresh │  vitreus-watch (folder watch)
                                                ▼
                         Vitreus asks `awww query` and `iris` ──► both are Dusky shims
                                                                  answering from palette.json
```

---

## 2. Palette File

```json
{ "wallpaper": "...", "bg": "#...", "surface": "#...", "fg": "#...", "dim": "#...", "accent": "#...", "red": "#..." }
```

| Key | Matugen colour (dark) |
| :--- | :--- |
| `wallpaper` | the picture Matugen read; for a video or a scene, its still |
| `bg` / `surface` | `surface` / `surface_container` |
| `fg` / `dim` | `on_surface` / `on_surface_variant` |
| `accent` / `red` | `primary` / `error` |

Window borders use the same `primary` through Dusky's own `hyprland-colors.lua`, so shell and borders match.

---

## 3. The Two Shims

They live in `~/.config/pleamar/shells/vitreus/dusky-bin/` and are in `PATH` only for processes started by `vitreus-keep`. The rest of the system keeps the real `awww`.

| Shim | Call | Answer |
| :--- | :--- | :--- |
| `awww` | `query` | `wallpaper` from the palette file, in awww's output format |
| `awww` | `img <path>` | `skwd-helm apply <path>` |
| `awww` | anything else | the real `/usr/bin/awww` |
| `iris` | any | the six colours of the palette file |

---

## 4. Accent Intensity

Upstream starts with a stronger accent than the wallpaper colour it is given. The installer seeds `iris.json` with `"intensity": "medium"` ("Normal" in **Settings > Look > Wallpaper**), which passes Matugen's accent through unchanged. Subtle and Vivid still work if you want them.

---

## 5. Video and Wallpaper Engine Wallpapers

The palette, the glass lens and the lock picture are made from the wallpaper's still. The video keeps playing when shells are switched; `sync_wallpaper.sh` used to cover it, see [G-08](../troubleshoot/01_GLOBAL_AND_SYSTEM_ISSUES.md#g-08-shell-switch-covers-a-video-wallpaper-with-an-old-image).

---

## 6. Wallpaper Settings Inside Vitreus

- **Browse** and the picker shortcut open `skwd-wall-v2`; **random** is set through `skwd-helm`.
- Vitreus's own transitions are not played: `skwd-wall` animates the change.
- Leave **Slideshow** and **One per workspace** off. They would change the system wallpaper, and with it every application's colours, on their own.

---

## 7. Verification

```bash
# The three accents must be equal
jq -r .accent ~/.cache/dusky-vitreus/palette.json
jq -r .mint ~/.local/share/pleamar/vitreus/palette.json
hyprctl getoption general:col.active_border -j | jq -r .gradient

# The wallpaper Vitreus knows
pleamar --say vitreus "get wp_name"
```
