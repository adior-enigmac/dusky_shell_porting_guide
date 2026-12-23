# Dusky Universal Shell Switcher Engine

The Universal Shell Switcher enables instantaneous, conflict-free transitions between installed desktop shells. It consists of a headless CLI engine ([`dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh)) and a minimal Wayland LayerShell GUI ([`dusky_shell_switcher.py`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switcher.py)).

---

## 1. Core State & Locking Mechanism

### State Persistence
State is tracked in standard XDG state directories:
- `~/.local/state/dusky/active_shell`: Contains primary active shell (`dusky`, `serpantinum`, `inir`, `skwd-mini`, or `vitreus`).
- `~/.local/state/dusky/active_subshell`: Contains specific subshell variant (`dusky`, `serpantinum`, `inir-iris`, `inir-ii`, `inir-waffle`, `skwd-mini`, `vitreus`).
- `~/.local/state/dusky/active_bar`: Backward compatibility indicator (`waybar`, `serpantinum`, `inir`).

### Atomic Execution Guard
To prevent race conditions when shortcuts are pressed rapidly, [`dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh) lets one switch run at a time. `$XDG_RUNTIME_DIR/dusky_shell_switch.lock` is a link that names its process ID, so a switch that was killed never blocks the next one.

| Situation | Result |
| :--- | :--- |
| Another switch is running | Request dropped, exit code 75 |
| The running shell holds the screen lock | Refused, exit code 1 (G-15) |
| Shell asked for is not installed | Refused with a notification, the running shell stays |
| Shell to restore at login or after a crash is not installed | Dusky starts instead |
| `--toggle` | Skips shells that are not installed |

---

## 2. CLI Engine Targets

```bash
# Direct shell switching
dusky_shell_switch.sh --dusky           # Switch to Dusky Native
dusky_shell_switch.sh --serpantinum     # Switch to Serpantinum
dusky_shell_switch.sh --inir-iris       # Switch to iNiR (iRiS Island)
dusky_shell_switch.sh --inir-ii         # Switch to iNiR (Material ii)
dusky_shell_switch.sh --inir-waffle     # Switch to iNiR (Windows 11 Waffle)
dusky_shell_switch.sh --skwd-mini       # Switch to Skwd Mini (Rust Shell)
dusky_shell_switch.sh --vitreus         # Switch to Vitreus (pleamar scenes)

# Status & Utilities
dusky_shell_switch.sh --status          # Prints current active shell
dusky_shell_switch.sh --toggle          # dusky -> serpantinum -> inir -> skwd-mini -> vitreus -> dusky
dusky_shell_switch.sh --autostart       # Restores previously active shell on login
dusky_shell_switch.sh --ensure-running  # Starts the active shell again if it is gone
dusky_shell_switch.sh --menu            # Opens the LayerShell GUI switcher
```

---

## 3. Minimal LayerShell GUI (`dusky_shell_switcher.py`)

- **Tech Stack**: Python 3 + GTK 3 + `GtkLayerShell`.
- **Keyboard Navigation**:
  - `1`, `d`, `D`: Select Dusky Native.
  - `2`, `s`, `S`: Select Serpantinum.
  - `3`, `i`, `I`: Select iNiR (iRiS Island).
  - `4`, `m`, `M`: Select iNiR (Material ii).
  - `5`, `w`, `W`: Select iNiR (Waffle).
  - `6`: Select Skwd Mini.
  - `7`, `v`, `V`: Select Vitreus.
  - `Up` / `k` / `Down` / `j`: Arrow navigation.
  - `Enter` / `Space`: Confirm and apply.
  - `Escape` / `q`: Close menu without changes.
- **Theming**: Dynamically styled via Matugen CSS at `~/.config/matugen/generated/shell-switcher.css`, with embedded fallback styling.

---

## 4. Workspace Retention & Hyprland 0.55+ Lua Dispatcher

### The Problem
In Hyprland configurations with `focus_on_close = 0` (such as `~/.config/hypr/source/input.lua:38`), closing a layer-surface window or killing a shell process when no other tiled windows exist on the current workspace causes Hyprland to search window focus history across workspaces. This kicks the user to Workspace 2 (or whichever workspace has an active terminal or editor). Furthermore, legacy `hyprctl dispatch workspace N` fails on Hyprland 0.55+ with syntax error `return hl.dispatch(workspace N)`.

### The Architecture Solution
1. **Pre-Capture**: [`dusky_shell_switcher.py`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switcher.py) queries `hyprctl activeworkspace -j` on launch and passes the workspace ID to `dusky_shell_switch.sh`.
2. **Headless Fallback**: [`dusky_shell_switch.sh`](file:///home/ubaid/user_scripts/hypr/dusky_shell_switch.sh) captures `$2` or queries `hyprctl activeworkspace -j` before terminating any process.
3. **Lua Native Dispatcher**: Dispatches `hl.dsp.focus({ workspace = "N" })` directly into Hyprland's Lua engine.
4. **Multi-Stage Deferred Retention**: Emits immediate focus, followed by background asynchronous focus pulses at 150ms, 500ms, and 1000ms to guarantee the user remains locked onto their intended workspace throughout process teardown and initialization.

---

## 5. Dual-Binary Teardown (`qs` vs `quickshell` Process Isolation)

### The Dual-Binary Trap
Different Quickshell-based shells launch under different binary names:
- **Serpantinum**: Launches as `quickshell -p ~/.config/quickshell/Shell.qml`.
- **iNiR**: Uses the `/usr/bin/qs` launcher script/binary: `qs -n -d -p ~/.config/quickshell/inir`.
- **Duskytunes**: Runs as background client `qs -p /usr/share/duskytunes/client`.

A standard `killall quickshell` or `pkill -f quickshell.*inir` completely misses `/usr/bin/qs` processes, resulting in duplicate shells running simultaneously.

### The Teardown Rules in `dusky_shell_switch.sh`
`pkill -f` sees whole command lines, so a loose pattern also kills editors, terminals and other Quickshell apps (G-10). Every pattern is tied to the program that runs:

```bash
SERPANTINUM_RE='^([^ ]*/)?(quickshell|qs) .*quickshell/([^ ]*/)?[sS]hell\.qml'
INIR_RE='^([^ ]*/)?(inir-shell |(quickshell|qs) .*quickshell/inir)'
script_re NAME      # "bash /path/NAME ..." or "/path/NAME ..."
program_re NAME     # "/path/NAME ..."
```

| Shell | Stopped, in this order |
| :--- | :--- |
| Serpantinum | `serpantinumd` (it would start the shell again), `quickshell`, `serpantinum-audio`, `serpantinum-core` with its trackers (S-17), helper scripts |
| iNiR | `inir kill`, `inir-shell`, scripts under `quickshell/inir/`, helper scripts |
| Skwd Mini | Its services and weather timer, then every `skwd-*-mini` and `skwd-mini-*` program |
| Dusky | `waybar`, `mako` (masked, so that D-Bus does not start it again) |

When you add a shell, use `script_re` and `program_re`. After a switch away, nothing of the old shell may be left in `ps`.

---

## 6. Vitreus Teardown (Keepers and the Screen Lock)

Vitreus is not a Quickshell shell: each scene is a `pleamar --scene ...` process under a `vitreus-keep` respawn loop. `kill_vitreus_all`, called first by every `apply_*` function:

1. Returns at once if nothing of Vitreus is running.
2. **Refuses to switch (exit 1) while Vitreus holds the screen lock.** Killing a locker leaves the session locked with nothing to type into.
3. Sends `TERM` to the keepers before the scenes. Keepers give Hyprland its gaps back on `TERM`; `KILL` would skip that.
4. Waits up to 2 seconds, kills what is left, starts `hypridle.service` if Caffeine was on, and runs `hyprctl reload config-only`.

Details: [vitreus/01_SCENES_AND_ARCHITECTURE.md](vitreus/01_SCENES_AND_ARCHITECTURE.md).
