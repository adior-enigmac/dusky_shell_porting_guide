# Vitreus IPC & Commands Reference

---

## 1. Syntax

```bash
pleamar --say <scene> "<message>" ["<message>" ...]
```

| Message | Meaning |
| :--- | :--- |
| `emit <event> [value]` | Fire an event, like a key or a click |
| `fact <name> <value>` | Set a value |
| `text <name> <value>` | Set a text |
| `get <name>` | Print a value |
| `wait <condition> <time>` | Continue when it is true, e.g. `wait panel == launch 2s` |

Several messages in one call are sent in order. If the scene is not running, the command fails with a missing `.sock` file.

---

## 2. Main Scene (`vitreus`)

| Message | Effect |
| :--- | :--- |
| `emit launch_toggle` | Launcher |
| `emit launch_hint 3` | Clipboard mode, once the launcher is open |
| `emit controls_toggle` | Control Center |
| `emit desk_toggle` | myPad |
| `emit ov_toggle` | Workspace overview |
| `emit settings_toggle` | Settings |
| `emit wp_picker_toggle` | Opens `skwd-wall-v2` (patched) |
| `emit wp_random` | Random wallpaper, set through `skwd-helm` (patched) |
| `emit themes_refresh` | Read palette and wallpaper again (sent by Matugen's hook) |
| `emit bar_ah_toggle` | Bar auto-hide |
| `emit bar_pick_pos 0` / `1` | Bar as an island / as a frame |
| `emit iris_int_set 1` | Accent exactly as Matugen made it ("Normal") |
| `emit caf_for 0` | Caffeine until switched off; the same again switches it off |
| `get panel` | `none`, `launch`, `controls`, ... |
| `get ov_open`, `get bar_ah`, `get wp_name` | Overview, auto-hide, wallpaper name |

---

## 3. Lock Screen (`lockscreen`)

| Message | Effect |
| :--- | :--- |
| `fact locked true` | Lock |
| `get locked` | `true` while locked |
| `fact safe true` | Test mode: Esc on an empty field, or a minute without input, unlocks |

Without `safe`, only the password unlocks. Set `fact safe false` after every test. A test that also unlocks itself after 25 seconds:

```bash
(sleep 25; pleamar --say lockscreen "fact locked false") &
pleamar --say lockscreen "fact safe true"
~/user_scripts/hypr/smart_lock.sh
# afterwards
pleamar --say lockscreen "fact locked false"; pleamar --say lockscreen "fact safe false"
```

---

## 4. Desktop Editor (`desktopedit`)

| Message | Effect |
| :--- | :--- |
| `get open` | Is the editor open? |
| `fact open false` | Close it |

It is started by the first right click on the desktop.
