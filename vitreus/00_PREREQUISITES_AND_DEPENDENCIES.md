# Vitreus Prerequisites & Dependencies

---

## 1. Required

`install_vitreus.sh` stops if one of these commands is missing.

| Commands | Arch package | Used for |
| :--- | :--- | :--- |
| `git`, `curl`, `python3`, `jq`, `socat` | same names (`python` for `python3`) | Sources, patches, shims |
| `cargo`, `rustc` | `rust` or `rustup` | pleamar, `vitreus-watch`, `vitreus-wallscan` |
| `gcc`, `pkg-config`, `wayland-scanner` | `gcc`, `pkgconf`, `wayland` | `vitreus-inhibit` (Caffeine) |
| the idle-inhibit protocol | `wayland-protocols` | same |
| `magick` | `imagemagick` | Lens and lock pictures |
| `awww`, `matugen`, `skwd-helm`, `skwd-wall-v2` | already part of Dusky | Wallpaper and colours |

```bash
sudo pacman -S --needed git curl python jq socat rust gcc pkgconf wayland wayland-protocols imagemagick
```

A GPU with a working Vulkan driver is needed; every scene is drawn with it.

---

## 2. Optional

Without them only the named feature is off.

| Command | Feature |
| :--- | :--- |
| `cava` | Audio visualiser |
| `playerctl` | Media controls |
| `cliphist` | Clipboard history |
| `brightnessctl` | Brightness slider |
| `nmcli`, `bluetoothctl` | Wi-Fi and Bluetooth |
| `hyprsunset` | Night mode |
| `wf-recorder` | Screen recording |
| `tesseract` | Text recognition from a capture |
| `python-pyte` | Terminal inside myPad |

---

## 3. Do Not Install

| Package | Reason |
| :--- | :--- |
| `power-profiles-daemon` | Dusky uses TLP; the two conflict |
| upstream `iris` | Colours come from Matugen through the `iris` shim |
| a polkit agent for Vitreus | Dusky's agent stays in charge ([V-10](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-10-two-polkit-agents)) |

---

## 4. Fonts

The installer downloads a family from Google Fonts (OFL) into `~/.local/share/fonts/` only if `fc-list` does not know it: Space Grotesk, Space Mono, Audiowide, Mochiy Pop One, Orbitron, Zen Kurenaido, Titan One, Fuzzy Bubbles, Kalam. Space Grotesk is the interface font.

---

## 5. Disk, Memory, Network

- About 46 MB for the shell and 236 MB for the build folder after an install (the pleamar build itself needs more while it runs).
- Memory, measured on 2026-12-23 (AMD Renoir iGPU, 1080p, one monitor, video wallpaper). PSS counts shared pages once, so it can be added up:

| Scene | RAM (PSS) |
| :--- | ---: |
| `vitreus` (bar, panels, notifications) | 353 MB |
| `lockscreen` | 80 MB |
| `desktopclock` | 48 MB |
| `wptrans` | 39 MB |
| **Total** | **~520 MB** |

- Graphics memory on top: ~77 MB VRAM and ~145 MB GTT (system RAM used by the iGPU).
- CPU with nothing open: ~7 % of one core for the main scene, under 1 % for the others together.
- Weather is fetched online from an approximate location. Turn it off in Settings if that is not wanted.
