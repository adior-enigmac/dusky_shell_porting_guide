# Vitreus Scenes & Runtime Architecture

---

## 1. pleamar

`pleamar` runs one **scene** per process: a `.plm` file (layout, animation, surfaces) with a `.luau` file (logic) and WGSL shaders. Each scene has a control socket at `$XDG_RUNTIME_DIR/pleamar/<scene>.sock`.

Unlike Quickshell, pleamar **reloads a scene when its file is saved**. A changed `surface { ... }` line, the shims and the environment still need a restart through the switcher.

```bash
pleamar --check ~/.config/pleamar/shells/vitreus/vitreus.plm   # does it load? (nothing is drawn)
```

---

## 2. Scenes Started by Dusky

| Order | Scene | Role | Layer |
| :--- | :--- | :--- | :--- |
| 1 | `wptrans/wptrans.plm` | Right click on the bare desktop | `bottom` (patched, [V-13](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-13-desktop-right-click-dies-after-a-wallpaper-change)) |
| 2 | `vitreus.plm` | Bar, launcher, Control Center, myPad, Settings, overview, OSD, notifications | `top` |
| 3 | `lockscreen/lockscreen.plm` | Lock screen, waiting in the background | session lock |
| 4 | `desktopclock/desktopclock.plm` | Desktop clock and visualiser | `bottom` |
| 5 | `desktopsysmon/desktopsysmon.plm` | System widget; exits by itself while the widget is not on the desktop | `bottom` |

`desktopedit`, `desktopsun`, `desktopcards` and `desktopnotes` are started by the shell on demand. The upstream add-on applications (Files, View, Vetris) are in the folder but have no desktop entries.

So four running scenes is the normal idle state, five for a moment after a start.

---

## 3. Keepers

Every scene runs under `bin/vitreus-keep <scene> [log]`, which starts it again after a crash and gives Hyprland its gaps back when it receives `TERM`. The switcher starts and stops keepers, not bare scenes.

- Main log: `~/.local/share/pleamar/vitreus/vitreus.log`
- Other scenes: `~/.local/share/pleamar/vitreus/logs/<scene>.log`

---

## 4. Teardown (`kill_vitreus_all`)

1. If the Vitreus lock is active, refuse and exit with code 1 ([V-11](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-11-lock-screen-ended-by-hyprland-or-by-a-shell-switch)).
2. `TERM` to the keepers, then to the scenes ([V-12](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md#v-12-scenes-respawn-or-leave-hyprland-gaps-behind)).
3. Wait up to 2 seconds, then `KILL` what is left.
4. Stop the shell's helpers.
5. If Caffeine was on, start `hypridle.service` again.
6. `hyprctl reload config-only`.

`--ensure-running` looks for the main scene's **keeper**: a crashed scene is the keeper's job.

---

## 5. Files on Disk

```
~/.config/pleamar/shells/vitreus/
├── vitreus.plm / vitreus.luau      # main scene
├── logic/                          # its modules (theme, idle, updates, gtk_skin ...)
├── lockscreen/  wptrans/  desktop*/ # the other scenes
├── bin/                            # vitreus-* helpers
├── dusky-bin/                      # Dusky's awww and iris shims
└── .dusky-patched                  # list of the applied patches
```
