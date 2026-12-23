# Serpantinum Troubleshooting & Diagnostics Guide

This document contains the dedicated technical archive, root cause analyses, code-level patches, and verification workflows for all issues specific to the **Serpantinum** shell environment on Dusky Linux.

---

> [!WARNING]
> ### ⚠️ CRITICAL RULE: QUICKSHELL NEVER LIVE-RELOADS MODIFIED QML
> Quickshell compiles and caches QML documents in memory at launch.
> If you edit `Clipboard.qml`, `Bar.qml`, `settings.json`, or any controller on disk, **YOUR CHANGES WILL REMAIN 100% INACTIVE IN THE RUNNING SHELL** until Quickshell is completely terminated and restarted!
>
> **Mandatory Command to Apply Any QML/Config Edits**:
> ```bash
> # Restart Serpantinum cleanly to load the new QML code:
> ~/user_scripts/hypr/dusky_shell_switch.sh serpantinum
>
> # Verify new process PID and launch timestamp:
> qs list --all
> ```
> Never test a fix or assume a patch failed without restarting Quickshell first!

---

## Issue Quick Navigation

* [S-01: Clipboard Image Preview Collapsed (52px) by Default](#s-01-clipboard-image-preview-collapsed-by-default)
* [S-02: `settings.json` Wallpaper Object Breaks Matugen Theming](#s-02-settingsjson-wallpaper-object-breaks-matugen-theming)
* [S-03: Upstream Entry Point Casing (`Shell.qml` vs `shell.qml`)](#s-03-upstream-entry-point-casing-shellqml-vs-shellqml)
* [S-04: Clipboard Window Escape Key Handling](#s-04-clipboard-window-escape-key-handling)
* [S-05: Null Screen Fallback in Overlay Controllers](#s-05-null-screen-fallback-in-overlay-controllers)
* [S-06: Serpantinum Daemon Watchdog & Sleep Recovery](#s-06-serpantinum-daemon-watchdog--sleep-recovery)

For an active status table of all Serpantinum defects, see [00_SERPANTINUM_ISSUE_TRACKER.md](00_SERPANTINUM_ISSUE_TRACKER.md).

---

## S-01: Clipboard Image Preview Collapsed by Default & Scroll Hijacking

* **Status:** `[FIXED]`
* **Severity:** Medium (UX / Visual Bug & Navigation Loop)
* **Affected Components:** `~/.config/quickshell/clipboard/Clipboard.qml`
* **Symptoms:**
  - Image thumbnails render in a tiny, collapsed 52px card by default instead of an expanded preview.
  - Text items must remain collapsed (52px), while images must open into full previews (~250px) by default.
  - When scrolling or navigating with Up/Down arrow keys, the list was getting caught in an infinite jump loop between 5-6 items.

### Deep Root Cause Analysis
1. In `Clipboard.qml`, `clipDelegateWrapper` declared `itemExpanded` as `false` by default, clamping images to `baseH` (`s(52)`).
2. Simply setting `itemExpanded = true` inside the delegate caused `onItemExpandedChanged` to execute:
   ```qml
   clipList.currentIndex = index;
   clipList.ensureVisible(index, true);
   ```
   Whenever `ListView` recycled delegates during scrolling, every newly mounted image delegate hijacked `clipList.currentIndex` and forced `ensureVisible(index)`, throwing the scroll position into a continuous feedback loop and breaking arrow key navigation.
3. In `getItemBounds(idx)`, off-screen uninstantiated items defaulted to `defaultH` (`s(52)`), causing `ensureVisible()` to calculate incorrect scroll boundaries for 250px image items.
4. `clipCardCropImg` had `opacity: 1.0 - (itemExpandProgress * 0.85)`, leaving a 15% opacity ghost of the cropped image visible behind wide letterboxed screenshots.

### Solution & Patch Implementation

1. **Declarative Image Expansion without Scroll Hijacking:**
   In [`~/.config/quickshell/clipboard/Clipboard.qml`](file:///home/ubaid/.config/quickshell/clipboard/Clipboard.qml), declare separate user toggle states so images default to open and text defaults to closed, while removing scroll hijacking from `onItemExpandedChanged`:
   ```qml
   readonly property bool isImage: (typeof model !== "undefined" && model && model.type === "image")
   property bool userCollapsedImage: false
   property bool userExpandedText: false

   readonly property bool itemExpanded: isImage ? !userCollapsedImage : userExpandedText
   property real itemExpandProgress: itemExpanded ? 1.0 : 0.0
   Behavior on itemExpandProgress {
       enabled: !clipCardMa.draggingV
       NumberAnimation { duration: 250; easing.type: Easing.OutQuart }
   }

   onClipIdStringChanged: {
       userCollapsedImage = false;
       userExpandedText = false;
       dragX = 0;
   }

   function toggleExpand() {
       if (!clipDelegateCard.canExpand) return;
       clipList.currentIndex = index;
       if (isImage) {
           userCollapsedImage = !userCollapsedImage;
       } else {
           if (!userExpandedText && clipboardWindow.expandedClipId !== clipIdString) {
               clipboardWindow.fetchFullText(clipDelegateWrapper.clipIdString);
           }
           userExpandedText = !userExpandedText;
       }
       clipList.ensureVisible(index, true);
   }

   onItemExpandedChanged: {
       if (itemExpanded && !isImage && clipboardWindow.expandedClipId !== clipIdString) {
           clipboardWindow.fetchFullText(clipIdString);
       }
   }
   ```

2. **Accurate Bounds in `getItemBounds(idx)` for Arrow Navigation:**
   In `getItemBounds(idx)`, allocate `s(250)` for uninstantiated image entries so keyboard arrow navigation scrolls accurately:
   ```javascript
   let h = defaultH;
   let obj = itemAtIndex(i);
   if (obj) {
       h = obj.height;
   } else if (m.type === "image") {
       h = clipboardWindow.s(250);
   }
   ```

3. **Dynamic Layer-Shell Container Height in `targetLauncherHeight`:**
   ```javascript
   totalItemsHeight += (item.type === "image") ? s(250) : s(56);
   ```

4. **Zero Ghosting Opacity Crossfade:**
   ```qml
   opacity: Math.max(0.0, 1.0 - clipDelegateWrapper.itemExpandProgress)
   ```
           if (item) {
               if (item.pinned) hasPinned = true;
               else hasUnpinned = true;
               totalItemsHeight += (item.type === "image") ? s(250) : s(56);
           }
       }
       let sectionCount = (hasPinned ? 1 : 0) + (hasUnpinned ? 1 : 0);
       let sectionH = sectionCount === 2 ? s(48) : (sectionCount === 1 ? s(22) : 0);
       let calculated = s(70) + sectionH + totalItemsHeight;
       let maxAvailable = (clipboardWindow.screen ? clipboardWindow.screen.height : 800) * 0.85;
       return Math.min(calculated, maxAvailable);
   }
   ```

### Testing & Verification
```bash
# 1. Take a full-screen screenshot and push directly to clipboard
grim /tmp/test_clip.png && wl-copy -t image/png < /tmp/test_clip.png

# 2. Trigger Serpantinum smart clipboard
~/user_scripts/hypr/smart_clipboard.sh

# 3. Verification criteria:
# - The top entry displays the image in an expanded high-resolution card (~250px tall).
# - The aspect ratio is preserved without squishing or clipping.
# - The arrow button points upward (expanded state) and collapses smoothly when clicked.
# - The parent window adapts height dynamically without inner scrollbars clipping content.
```

---

## S-02: `settings.json` Wallpaper Object Breaks Matugen Theming

* **Status:** `[FIXED]`
* **Severity:** High (Theming Engine Regression)
* **Affected Components:** `~/.config/serpantinum/settings.json`, `~/.config/quickshell/singletons/theme/ThemeBackend.qml`, `~/user_scripts/hypr/dusky_shell_switch.sh`
* **Symptoms:**
  - Dynamic Matugen color palettes fail to apply to Serpantinum widgets.
  - Quickshell stdout logs a fatal uncaught JavaScript exception:
    `TypeError: Property 'trim' of object [object Object] is not a function` at `ThemeBackend.qml:271`.
  - Switching wallpapers updates Dusky and Hyprland, but Serpantinum stays locked to a fallback gray/violet color scheme.

### Deep Root Cause Analysis
Upstream Serpantinum expects the top-level `"wallpaper"` property in `settings.json` to be a plain string containing the path of the current wallpaper:
```javascript
let wp = themeConfig.wallpaper || Config.getSetting("wallpaper", "");
wp.trim();
```
Early porting documentation suggested setting `"wallpaper": { "enabled": false }` to disable Serpantinum's internal wallpaper canvas. When `ThemeBackend.qml` evaluated `Config.getSetting("wallpaper")`, it received a JavaScript `Object` instead of a `String`. Calling `.trim()` on an `Object` threw a fatal TypeError, aborting the entire theme reload routine. Furthermore, the `jq` filter in `dusky_shell_switch.sh` executed:
```bash
.wallpaper.enabled = false
```
When `.wallpaper` was already a string, `jq` halted with an error, failing to apply subsequent configuration modifications.

### Solution & Patch Implementation

1. **Store Wallpaper as a File Path String:**
   In `~/.config/serpantinum/settings.json`, point `"wallpaper"` to the current wallpaper path:
   ```json
   "wallpaper": "/home/ubaid/Pictures/Wallpapers/1016.jpg"
   ```
   *(Serpantinum's internal wallpaper rendering engine only mounts if `wallpaper.enabled === true`. Supplying a string path satisfies `ThemeBackend.qml` without launching the internal wallpaper layer!)*

2. **Sanitize `jq` Filter in Switcher Script:**
   In `~/user_scripts/hypr/dusky_shell_switch.sh`, guard the filter so strings are preserved:
   ```bash
   if (.wallpaper | type) == "object" then .wallpaper = "" else . end
   ```

### Testing & Verification
```bash
# 1. Inspect ~/.config/serpantinum/settings.json
jq '.wallpaper' ~/.config/serpantinum/settings.json
# Expected output: "/home/ubaid/Pictures/Wallpapers/..." (String, NOT Object)

# 2. Trigger wallpaper sync & Matugen regeneration
~/user_scripts/hypr/sync_wallpaper.sh

# 3. Check Quickshell log for clean theme dispatch
journalctl --user-unit quickshell -n 50 --no-pager | grep -i "ThemeBackend" || true
# Ensure NO 'Property trim of object is not a function' errors occur.
```

---

## S-03: Upstream Entry Point Casing (`Shell.qml` vs `shell.qml`)

* **Status:** `[FIXED]`
* **Severity:** Medium (Process Management / Teardown Bug)
* **Affected Components:** Upstream commits `a62f825+`, `dusky_shell_switch.sh`, `serpantinumd`
* **Symptoms:**
  - Cloning the latest Serpantinum upstream repository clones the main entry point to `src/quickshell/Shell.qml` (capitalized `S`).
  - Switching away from Serpantinum fails to terminate the running shell, leaving two shell instances running concurrently and fighting over layer-shell exclusive zones.

### Deep Root Cause Analysis
Process teardown scripts matched processes using `quickshell.*shell.qml` (lowercase). Because Linux process regexes are case-sensitive by default, running instances of `quickshell -p ~/.config/quickshell/quickshell/Shell.qml` were missed by `pkill`, resulting in lingering zombie processes.

### Solution & Patch Implementation
Update all kill commands and process matchers across all scripts to use case-insensitive character classes `[sS]hell\.qml`:
```bash
# Tied to the program, or editors with the file open die too (G-10)
pkill -9 -f "^([^ ]*/)?(quickshell|qs) .*quickshell/([^ ]*/)?[sS]hell\.qml" 2>/dev/null || true
```

### Testing & Verification
```bash
# Verify process pattern matches live Serpantinum
pgrep -f "quickshell.*[sS]hell\.qml"
# Returns active PID cleanly.
```

---

## S-04: Clipboard Window Escape Key Handling

* **Status:** `[FIXED]`
* **Severity:** Low (UX Bug)
* **Affected Components:** `~/.config/quickshell/clipboard/Clipboard.qml`
* **Symptoms:**
  - Opening the clipboard via `SUPER+V` steals keyboard focus.
  - If the user clicks into an item row and then presses `Escape`, the clipboard panel fails to dismiss because focus left the search text field.

### Deep Root Cause Analysis
Escape key dismissal was bound only to `onAccepted` / `Keys.onEscapePressed` inside the inner search `TextInput`. Clicking an item or empty list space transferred focus to the ListView delegate, leaving no parent handler for the Escape event.

### Solution & Patch Implementation
In `Clipboard.qml`, attach a root window-level key handler to the top-level `PanelWindow`:
```qml
Keys.onEscapePressed: function(event) {
    closeClipboard();
    event.accepted = true;
}
```

### Testing & Verification
```bash
~/user_scripts/hypr/smart_clipboard.sh
# Click any item in the list, then press Escape. The panel dismisses immediately.
```

---

## S-05: Null Screen Fallback in Overlay Controllers

* **Status:** `[FIXED]`
* **Severity:** Medium (Crash Prevention)
* **Affected Components:** `ClipboardController.qml`, `LauncherController.qml`
* **Symptoms:**
  - Quickshell crashes or prints `WlLayerShell: surface has no output assigned` when toggling clipboard or application launcher immediately after waking up or when no window has focus.

### Deep Root Cause Analysis
Controllers assigned `controller.screen = getFocusedScreen();` without checking for `null`. Under Wayland, if focus is temporarily lost during display reconfiguration, `getFocusedScreen()` returns `null`. Assigning `null` to a LayerShell window drops the surface.

### Solution & Patch Implementation
Add robust fallback chaining:
```javascript
let target = getScreen(scr);
if (target) {
    controller.screen = target;
} else {
    let focused = getFocusedScreen();
    if (focused) {
        controller.screen = focused;
    } else if (typeof Quickshell !== "undefined" && Quickshell.screens && Quickshell.screens.length > 0) {
        controller.screen = Quickshell.screens[0];
    }
}
```

---

## S-06: Serpantinum Daemon Watchdog & Sleep Recovery

* **Status:** `[FIXED]`
* **Severity:** High (Session Stability)
* **Affected Components:** `~/.local/bin/serpantinumd`, `~/user_scripts/hypr/dusky_shell_switch.sh`
* **Symptoms:**
  - Closing the laptop lid or suspending the machine causes Serpantinum Quickshell to terminate and never return upon wakeup.

### Deep Root Cause Analysis
When the laptop display powers down via DPMS during sleep, Wayland output handles may temporarily invalidate. If Quickshell exits on output unbind, the original wrapper script exited, leaving the desktop shell-less after resume.

### Solution & Patch Implementation
In `~/.local/bin/serpantinumd`, wrap the shell execution inside an intelligent supervision loop:
```bash
while [ "$CLEANUP_DONE" = false ]; do
    quickshell -p "$QUICKSHELL_DIR/quickshell/Shell.qml" &
    QS_PID=$!
    wait $QS_PID || true
    
    # If terminated externally via SIGTERM or switched away, break loop
    if [ "$CLEANUP_DONE" = true ]; then
        break
    fi
    # If the process terminated unexpectedly while active, wait and respawn
    sleep 0.5
done
```
Combined with `dusky_shell_switch.sh --ensure-running` attached to the Hyprland lid open event, Serpantinum recovers instantaneously upon display wake.

---

## S-07: Upstream Updater Overwrite Trap & Permanent Neutralization

> [!TIP]
> To update Serpantinum safely, use `dusky_shell_update.sh`: [06_UPDATING_SHELLS.md](../../06_UPDATING_SHELLS.md).

* **Status:** `[FIXED]`
* **Severity:** Critical (Configuration & Fix Destruction)
* **Affected Components:** `~/.config/quickshell/singletons/system/Updater.qml`, `~/.config/quickshell/scripts/updater.py`, `~/.config/quickshell/guide/AboutTab.qml`
* **Symptoms:**
  - Desktop update notification appears: *"Update available v2.3.1 - Serpantinum update available. Click to open guide."*
  - Opening the Guide -> About tab shows an enticing green **"Update"** button.
  - Clicking "Update" executes:
    ```bash
    kitty --hold bash -c 'eval "$(curl -fsSL https://raw.githubusercontent.com/ilyamiro/serpantinum/master/install/install.sh)"'
    ```
  - Running upstream `install.sh` overwrites `~/.config/quickshell/` and `~/.local/bin/serpantinumd`, completely obliterating:
    1. S-01 (Clipboard image preview and scroll navigation fixes)
    2. S-02 (Matugen string format and theming integration)
    3. S-06 (Sleep watchdog and supervision loop)
    4. Hyprland configuration files and custom Dusky keybindings.

### Deep Root Cause Analysis
Upstream Serpantinum has a background check timer (`periodicTimer` every 60 minutes) that runs `updater.py` to compare local version with GitHub master `version.txt`. If a higher version exists, `Updater.qml` dispatches a desktop notification with `notify-send`. The About tab renders an update panel whose `FillButton` invokes the raw online upstream installer. In a ported multi-shell environment, upstream installers MUST NEVER be run directly because they assume Serpantinum is the sole standalone desktop manager and wipe local customization patches.

### Solution & Patch Implementation
To permanently safeguard the installation:
1. **Neutralize Update Loop (`Updater.qml`):**
   - Force `root.updateAvailable = false`.
   - Make `reevaluateUpdate()`, `checkUpdate()`, `scheduleInitialCheck()`, and `sendNotification()` immediate no-ops.
   - Disable `startupTimer`, `initialDelayTimer`, and `periodicTimer` by setting `running: false`.
2. **Neutralize Python Probe (`updater.py`):**
   - Strip outbound HTTP requests to GitHub.
   - Return `{"local": local_ver, "remote": local_ver, "has_update": false, "last_notified": local_ver}`.
3. **Neutralize UI Trigger (`AboutTab.qml`):**
   - Force `property real updateTransitionProgress: 0.0`.
   - Hide `updatePanel` (`visible: false`).
   - Replace the dangerous `FillButton` with a disabled `ClickButton` badge:
     ```qml
     ClickButton {
         Layout.fillWidth: true
         Layout.preferredHeight: rootObj.s(38)
         horizontalPadding: rootObj.s(14)
         cornerRadius: ThemeBackend.borderRadius
         buttonText: "Managed by Dusky Multi-Shell"
         textFontSize: rootObj.s(12)
         buttonIcon: "󰌚"
         iconFontSize: rootObj.s(16)
         accentColor: ThemeBackend.surface0
         textColor: ThemeBackend.subtext0
         enabled: false
     }
     ```
4. **Update Version Identifiers:**
   - Update `version.txt` and `~/.local/state/serpantinum/version` to match current synchronized release (`2.3.1`).

### Testing & Verification
```bash
# Verify updater returns no updates available without network calls:
python3 ~/.config/quickshell/scripts/updater.py
# Expected output: {"local": "2.3.1", "remote": "2.3.1", "has_update": false, "last_notified": "2.3.1"}

# Verify AboutTab in Guide:
# Open Guide -> About tab: Update panel is hidden, no update notification sent.
```

---

## S-08: Upstream 2.3.1 Safe Improvements Cherry-Pick & Synchronization

* **Status:** `[FIXED]`
* **Severity:** Medium (Visual Polish & Binding Optimization)
* **Affected Components:** `GlassFill.qml`, `BarModule.qml`, `Floating.qml`, `NetworkPopup.qml`, `node_beams_clipped.frag`, `SideMusicPopout.qml`, `caching.sh`
* **Symptoms:**
  - Upstream released Serpantinum 2.3.1 containing bug fixes, visual improvements, and binding loop cleanups.
  - Naive upgrading would destroy port patches; manual surgical merging is required.

### Upstream Analysis & Cherry-Pick Strategy
1. **Binding Loop Cleanup (`GlassFill.qml`):**
   Added `property bool completed: false`. In `onParentChanged`, guarded with `if (completed) resolve();`, setting `completed = true` in `Component.onCompleted`. Eliminates initialization binding loops.
2. **Deferred Bar Backdrop Binding (`BarModule.qml`):**
   Converted `glassBackdropItem` from a static property to a deferred `Qt.binding(...)` evaluated in `Component.onCompleted`. Prevents premature evaluation warnings.
3. **Edge Handoff Timer (`Floating.qml`):**
   Added `handleEdgeHandoff()` with a 400ms timer to ensure smooth sidebar hide transitions without jitter.
4. **Multi-Bluetooth Lightning Beams Cap Raised to 16 (`NetworkPopup.qml` & Shader):**
   Upstream raised beam count from 8 to 16 (`beam8` through `beam15`). Merged QML properties and compiled `assets/shaders/vfx/node_beams_clipped.frag` into `node_beams_clipped.frag.qsb` via `/usr/lib/qt6/bin/qsb`.
5. **Side Music Popout Corner Radius Cleanliness (`SideMusicPopout.qml`):**
   Replaced 8 hardcoded `Rectangle` corner overlaps with dynamic `GlassFillets` and directional corner radii (`flatCorners`).
6. **Installer Dependency Skipped:**
   Upstream attempted to bundle `ski` file manager into launcher and screenshot scripts. Rejected for Dusky; kept authoritative `xdg-open` and desktop-standard file managers.
7. **Version Markers:**
   Synchronized `version.txt` and `~/.local/state/serpantinum/version` to `2.3.1`.

### Testing & Verification
```bash
# Verify shader compilation:
/usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o /tmp/test.qsb ~/.config/quickshell/assets/shaders/vfx/node_beams_clipped.frag
# Expected: exit code 0.

# Verify Quickshell running cleanly with single instance:
qs list --all
```

---

## S-09: Hyprland 0.57.2 Empty Workspace Names & Lua Dispatch Syntax Overhaul

* **Status:** `[FIXED]`
* **Severity:** Critical (Core Navigation & Window Tracking Breakage)
* **Affected Components:** `singletons/system/HyprlandState.qml`, `singletons/system/hypr_event_stream.py`, `WorkspacesFace.qml`, `NumbersFace.qml`, `PillsFace.qml`, `WindowTracker.qml`, `qmldir`
* **Symptoms:**
  - Bar workspace counter completely broke (only workspace 1 or active workspace displayed; other occupied workspaces vanished when `"hideEmptyWorkspaces": true`).
  - Switching workspaces via scroll wheel or click failed or threw Lua syntax errors (`error: 3 [string "return hl.dispatch(workspace 1)"]:1: ')' expected near '1'`).
  - Running app dot indicators in the dock failed to match windows on workspaces 2 through 10 (all windows were incorrectly attributed to workspace 1).
  - Focusing windows by clicking running apps in the dock failed.

### Root Cause Analysis
1. **Hyprland 0.57.2 JSON Schema Breaking Change:**
   On Hyprland 0.57.2 (released November 2026), the JSON representation of normal unnamed workspaces was changed:
   - Prior to 0.57.2: `workspace.name` was populated with the string ID (e.g., `{"id": 2, "name": "2"}`).
   - Hyprland 0.57.2: `workspace.name` is now empty string `""` by default (`{"address": "2", "id": 2, "type": "normal", "name": ""}`).
   - Quickshell's internal C++ Hyprland plugin (`Quickshell.Hyprland`) keyed workspaces internally by `name`. Because `name` was `""` for all numbered workspaces, all windows were erroneously grouped into a single workspace (id 1). Workspaces 2..N reported `toplevels.values.length == 0`.
2. **Hyprland 0.57.2 Strict Lua Dispatch Evaluation:**
   Hyprland 0.57.2 evaluates all socket dispatch requests through its embedded Lua engine. Legacy legacy command strings like `dispatch workspace 1` or `dispatch focuswindow 0x...` cause Lua syntax errors. Hyprland now requires strict Lua table calls: `hl.dsp.focus({ workspace = <id> })` and `hl.dsp.focus({ window = "address:0x..." })`.

### Solution Architecture: Dedicated `HyprlandState` Singleton
To permanently insulate Serpantinum from upstream C++ plugin lag and Hyprland IPC shifts, a dedicated native bridge was built following the proven `MangoState` and `NiriState` architecture:
1. **Real-Time Event Streamer (`singletons/system/hypr_event_stream.py`):**
   - High-performance, zero-dependency Python script using standard library `socket`.
   - Connects to `$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock`.
   - Streams event lines (`workspace>>`, `focusedmon>>`, `activewindowv2>>`, `openwindow>>`, `closewindow>>`) directly to stdout with auto-reconnect.
2. **Hyprland State Singleton (`singletons/system/HyprlandState.qml`):**
   - Registered in `qmldir`: `singleton HyprlandState 1.0 singletons/system/HyprlandState.qml`.
   - Subscribes to `hypr_event_stream.py` via `Process` + `SplitParser`.
   - Reacts instantly to `workspace>>ID` and `focusedmon>>MON,ID` by updating `activeWorkspaceId` and `activeIndex`.
   - Debounces window lifecycle events (35ms) to refresh ground-truth `hyprctl workspaces -j` and `hyprctl clients -j`.
   - Populates `occupiedMap` (`{ [wsIndex]: true }`) directly from workspaces with `windows > 0`.
   - Provides strict Lua dispatches: `focusWorkspace(index)`, `focusWindow(addr)`, and `closeWindow(addr)`.
3. **Workspace Faces Integration (`WorkspacesFace.qml`, `NumbersFace.qml`, `PillsFace.qml`):**
   - `isOccupied(index)` queries `HyprlandState.isOccupied(index)`.
   - `activeIndex` binds directly to `HyprlandState.activeIndex`.
   - `focusWorkspace(index)` delegates to `HyprlandState.focusWorkspace(index)`.
   - `shownIndices` and `targetStart` depend on `HyprlandState.occupiedRevision` for instantaneous reactive redraws.
4. **Window Tracker Overhaul (`WindowTracker.qml`):**
   - `_collectHyprlandWindows()` prioritizes `HyprlandState.clients`. Every window now carries its true `workspace` index (`c.workspace.id - 1`), `address`, `title`, and `focused` state (`c.focusHistoryID === 0`).
   - `_focusHyprland(win)` delegates directly to `HyprlandState.focusWindow(win.nativeId)`.

### Verification
```bash
# Verify hypr_event_stream is running under Python:
pgrep -f "hypr_event_stream.py"
# Expected: Returns active process PID.

# Test Lua dispatch over Hyprland socket:
python3 -c "import os, socket; s=socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.connect(f'{os.environ[\"XDG_RUNTIME_DIR\"]}/hypr/{os.environ[\"HYPRLAND_INSTANCE_SIGNATURE\"]}/.socket.sock'); s.sendall(b'dispatch hl.dsp.focus({ workspace = 1 })'); print(s.recv(1024))"
# Expected: b'ok'
```

---

## S-10: Python 3.15 Early Upgrade Compatibility & C-Extension Wheel Provisioning

* **Status:** `[FIXED]`
* **Severity:** High (Crash Loop & Missing Distro Site-Packages)
* **Affected Components:** `/usr/local/bin/python3`, `focus_daemon.py`, `idle_helper.py`, `dusky_shell_switcher.py`, `dusky_quickpanal.service`
* **Symptoms:**
  - Upgrading to Python 3.15 (`/usr/local/bin/python3` -> 3.15.2) caused system site-packages located in `/usr/lib/python3.14/site-packages` to become invisible to user scripts.
  - `idle_helper.py` failed with `ModuleNotFoundError: No module named 'jeepney'`.
  - Scripts relying on process inspection failed with `ModuleNotFoundError: No module named 'psutil'`.
  - A runaway orphaned systemd user unit `dusky_quickpanal.service` was stuck in an infinite restart loop (2,100+ restart attempts) because `/home/ubaid/user_scripts/dusky_system/quickpanal/dusky_quickpanal.py` did not exist.

### Root Cause Analysis
Arch Linux system packages install Python C-extensions and modules into `/usr/lib/python3.14/site-packages`. When the user compiles or installs a bleeding-edge Python version to `/usr/local/bin/python3` that becomes the default `python3` in `$PATH`, standard distro libraries (`psutil`, `jeepney`, `requests`, `pyyaml`, `setproctitle`) must be provisioned in the Python 3.15 site-packages environment.

### Solution
1. **Killed and Disabled Runaway Service:**
   ```bash
   systemctl --user stop dusky_quickpanal.service
   systemctl --user disable dusky_quickpanal.service
   ```
2. **Provisioned Python 3.15 Dependencies:**
   Built and installed user wheels for Python 3.15 via pip:
   ```bash
   /usr/local/bin/python3 -m pip install --user psutil jeepney requests pyyaml setproctitle
   ```
3. **Hardened Serpantinum Python Scripts:**
   - Verified that `focus_daemon.py`, `get_stats.py`, `clip_fetcher.py`, and `app_rank.py` use only Python standard library modules (`os`, `sys`, `socket`, `sqlite3`, `json`, `time`, `re`, `fcntl`).
   - Verified all Serpantinum helper daemons launch cleanly without warnings under Python 3.15.

---

## S-11: Multi-Shell Hyprland Keybindings Restoration & `SUPER + ESC` Fix

* **Status:** `[FIXED]`
* **Severity:** High (Shortcut Breakage)
* **Affected Components:** `~/.config/hypr/edit_here/source/keybinds.lua`, `smart_sidebar.sh`, `safe_config_merger.py`
* **Symptoms:**
  - Pressing `SUPER + ESC` did nothing or un-fullscreened windows instead of opening the Serpantinum Quickactions sidebar.
  - `SUPER + V` (Clipboard), `ALT + SPACE` (Launcher), and `SUPER + SPACE` (Control Center) bypassed the shell-aware smart scripts and launched Dusky native fallbacks.

### Root Cause Analysis
During a system update on 2026-11-06, a Hyprland configuration backup was created (`hyprland-057-backup-20261106-131624-675155`), which restored stock Dusky keybindings in `~/.config/hypr/source/keybinds.lua` and omitted the multi-shell smart dispatchers in `~/.config/hypr/edit_here/source/keybinds.lua`. Specifically, line 729 bound `SUPER + Escape` to `hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset" })`.

### Solution
1. **Automated Safe Merger Execution:**
   Executed `safe_config_merger.py --merge` to atomically inject the template snippet (`hyprland_keybinds_snippet.lua`) into the user overlay file `~/.config/hypr/edit_here/source/keybinds.lua`.
2. **Keybinding Unbinding Safety:**
   The snippet explicitly calls `pcall(hl.unbind, "SUPER + ESCAPE")` and `pcall(hl.unbind, "SUPER, ESCAPE")` before binding `smart_sidebar.sh` with `submap_universal = true`, `allow_input_capture = true`, and `dont_inhibit = true`.
3. **Config Reload:**
   Reloaded Hyprland configuration via `hyprctl reload`. Verified via `hyprctl binds -j` that `SUPER + ESCAPE` is mapped to `arg: 108` (`smart_sidebar.sh`).

---

## S-12: Dock Obsolete Script Call, Clipboard Keys Warning & Wallpaper Cache Sync

* **Status:** `[FIXED]`
* **Severity:** Medium (Warning Cleanups & Visual Reliability)
* **Affected Components:** `quickactions/actions/Dock.qml`, `Clipboard.qml`, `~/user_scripts/hypr/sync_wallpaper.sh`
* **Symptoms:**
  - `quickactions/actions/Dock.qml` attempted to execute `python3 ~/.config/quickshell/applauncher/app_fetcher.py`, which did not exist (generating silent process exit warnings).
  - Quickshell logged `WARN: Could not attach Keys property to: Clipboard... is not an Item` on every startup.
  - `WallpaperBlur.qml` and `LockBackdrop.qml` logged missing file warnings for `~/.cache/serpantinum/wallpaper/current_wallpaper_eDP-1.png`.

### Solution
1. **Quickactions Dock App Binding (`quickactions/actions/Dock.qml`):**
   Replaced the obsolete `app_fetcher.py` process call with direct bindings to `Config.rawSettings.dock.apps` and Quickshell's built-in `DesktopEntries` model. Added application launch logging through `launcher/app_rank.py`.
2. **Clipboard Keys Property Placement (`Clipboard.qml`):**
   Moved `Keys.onEscapePressed` from the root `PanelWindow` (which is not a QQuickItem) into the inner `Item { id: container }` with `focus: clipboardWindow.isVisible`. Eliminates the QML attachment warning.
3. **Wallpaper Cache Synchronization (`~/user_scripts/hypr/sync_wallpaper.sh`):**
   Updated `sync_wallpaper.sh` to copy the synchronized wallpaper to:
   - `~/.cache/current_wallpaper`
   - `~/.cache/serpantinum/wallpaper/current_wallpaper.png`
   - `~/.cache/serpantinum/wallpaper/current_wallpaper_<monitor>.png` for every active monitor returned by `hyprctl monitors -j`.
   Touched `~/.cache/serpantinum/wallpaper/history.txt` to eliminate FileView warning.

---

## S-13: Dock Smart Autohide Failing on Hyprland 0.57.2

* **Status:** `[FIXED]`
* **Severity:** High (Window Obscuration / Smart Autohide Inoperative)
* **Affected Components:** `~/.config/quickshell/dock/DockWindowState.qml`, `~/.config/quickshell/singletons/system/HyprlandState.qml`, `~/.config/quickshell/dock/DockWindow.qml`
* **Symptoms:**
  - In `~/.config/serpantinum/settings.json`, `"dock": { "autohide": false, "smartAutohide": true, "exclusive": false }`.
  - When applications or terminal windows were opened on the active workspace, the dock remained permanently rendered over the application windows instead of sliding down into the bottom margin.
  - Hovering the edge or leaving the edge did not trigger hiding because `effectiveAutohide` was stuck at `false`.
  - The dock only hid if manual `autohide: true` was forced in settings, breaking the smart autohide UX (where the dock stays visible on clean desktops but hides when windows are present).

### Root Cause Analysis
In `dock/DockWindowState.qml`, the dock autohide state machine is governed by:
```qml
readonly property bool effectiveAutohide: smartAutohide ? isWorkspaceBusy : autohide
```
And `isWorkspaceBusy` was queried directly against Quickshell's internal C++ Hyprland model:
```qml
readonly property bool isWorkspaceBusy: {
    var ws = Hyprland.focusedWorkspace;
    return (ws && ws.toplevels) ? ws.toplevels.values.length > 0 : false;
}
```
In Hyprland 0.57.2:
1. Unnamed workspaces report `name: ""` (empty string). Quickshell 0.3.2 C++ plugin fails to map client toplevels to unnamed workspaces, causing `ws.toplevels.values.length` to evaluate to `0` across all workspaces.
2. `DockWindowState.qml` had no reactive connection to `HyprlandState` or IPC event streams.
3. Because `isWorkspaceBusy` always returned `false`, `effectiveAutohide` evaluated to `false`.
4. In `dock/DockWindow.qml`, `isRevealed` returns `true` whenever `!effectiveAutohide`, locking the dock permanently visible on top of applications.

### Solution
1. **Hyprland Fullscreen Tracking in `HyprlandState.qml`:**
   Added `property bool hasFullscreen: false`. Captured `fullscreen>>` event notifications from `hypr_event_stream.py` and polled `d.hasfullscreen` in `activeWsPoller`.
2. **DockWindowState Integration with HyprlandState (`dock/DockWindowState.qml`):**
   - Bound `activeIndex` to `HyprlandState.activeIndex`:
     ```qml
     property int activeIndex: HyprlandState.activeIndex >= 0 ? HyprlandState.activeIndex : (isHyprland && Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id - 1 : ...)
     ```
   - Connected `HyprlandState` events directly to `configRevision`:
     ```qml
     Connections {
         target: HyprlandState
         function onActiveWorkspaceChanged() { configRevision++; }
         function onWorkspacesUpdated() { configRevision++; }
         function onClientsUpdated() { configRevision++; }
     }
     ```
   - Rewrote `isWorkspaceBusy` to leverage ground-truth `HyprlandState.isOccupied(activeIndex)`:
     ```qml
     readonly property bool isWorkspaceBusy: {
         var _occ = HyprlandState.occupiedRevision;
         var _cls = HyprlandState.clientsRevision;
         var _rev = configRevision;
         if (isHyprland && activeIndex >= 0) {
             return HyprlandState.isOccupied(activeIndex);
         }
         ...
     }
     ```
   - Bound `isHyprlandFullscreen` to `isHyprland && HyprlandState.hasFullscreen`.
   - Maintained `property bool isHyprland` as a mutable property so `DockWindow.qml` line 247 can assign to it without triggering `TypeError: Cannot assign to read-only property`.

### Verification
```bash
# 1. Verify smart autohide setting:
jq -e '.dock.smartAutohide == true' ~/.config/serpantinum/settings.json
# Expected: Returns 0.

# 2. Open an application on the active workspace:
# Expected: Dock automatically slides down off-screen into bottom margin.

# 3. Move cursor to bottom screen edge:
# Expected: Dock smoothly animates upward into view.

# 4. Move cursor away from bottom edge:
# Expected: Dock counts down 1s grace period, then slides down off-screen.

# 5. Switch to an empty workspace (0 open windows):
# Expected: Dock remains visible and anchored at the bottom of the clean desktop.
```

---

## S-14: Volume and Brightness Keys Triggering Redundant Notifications and Sound Effects

* **Status:** `[FIXED]`
* **Severity:** High (Auditory & Visual Pollution)
* **Affected Components:** `~/user_scripts/mako_osd/osd_router/osd_router.sh`, `~/.config/quickshell/notifications/NotificationManager.qml`, `~/.config/quickshell/popouts/Osd.qml`
* **Symptoms:**
  - Pressing hardware volume (`XF86AudioRaiseVolume`, `XF86AudioLowerVolume`), mute, or brightness keys (`XF86MonBrightnessUp`, `XF86MonBrightnessDown`) adjusted the value by 5%, but simultaneously triggered:
    1. A loud notification alert chime (`Sine.wav`) on every single keypress.
    2. A desktop notification card popping up at the top center of the screen on every click.
    3. Multiple notification cards stacking up if keys were pressed rapidly.
    4. Rapid flooding of the notification history in the Quickactions sidebar with redundant "Volume: 50%", "Volume: 55%", etc. entries.
  - Serpantinum's dedicated native OSD widget (`popouts/Osd.qml`) was already active and displayed at the same time, resulting in two conflicting visual indicators.

### Root Cause Analysis
1. In `~/.config/hypr/source/keybinds.lua`, hardware media keys execute `~/user_scripts/mako_osd/osd_router/osd_router.sh --vol-up 5` (or `--bright-up 5`).
2. `osd_router.sh` updates the PipeWire sink volume or display backlight, and then calls `publish_state()` -> `ui_worker()` -> `notify-send -a OSD -h string:x-canonical-private-synchronous:sys-osd ...`.
3. In Dusky Native (Waybar + Mako), Mako renders this `notify-send` call as the desktop OSD because Waybar lacks an internal OSD daemon.
4. In Serpantinum, Quickshell takes ownership of `org.freedesktop.Notifications` and simultaneously runs `OsdController.qml` (which observes PipeWire volume and backlight inotify changes natively, displaying `popouts/Osd.qml`).
5. When `osd_router.sh` dispatched `notify-send -a OSD`, Quickshell's `NotificationServer` received it as a standard desktop notification:
   - `NotificationManager.qml` inserted it into `popupsModel` and `historyModel`.
   - `Notification.qml` evaluated `playPopupSound()`, playing `Sine.wav` on every click.
   - Popups stacked on top of each other.

### Solution
1. **Shell-Aware Notification Suppression in `osd_router.sh` (`~/user_scripts/mako_osd/osd_router/osd_router.sh`):**
   Added an active shell check function `is_quickshell_shell()`:
   ```bash
   is_quickshell_shell() {
       local active_shell_file="${XDG_STATE_HOME:-$HOME/.local/state}/dusky/active_shell"
       if [[ -f "$active_shell_file" ]]; then
           local active_shell
           active_shell=$(< "$active_shell_file")
           active_shell=$(printf '%s' "$active_shell" | tr -d '[:space:]')
           if [[ "$active_shell" == "serpantinum" || "$active_shell" == "inir" ]]; then
               return 0
           fi
       fi
       if pgrep -f "quickshell.*[sS]hell\.qml" >/dev/null 2>&1; then
           return 0
       fi
       return 1
   }
   ```
   Both `notify()` and `publish_state()` immediately return `0` when Quickshell is active. Hardware adjustments still execute instantly, but the unnecessary D-Bus `notify-send` invocation is skipped.
2. **Ingress Filtering in `NotificationManager.qml` (`~/.config/quickshell/notifications/NotificationManager.qml`):**
   Added an ingress guard in `NotificationServer.onNotification`:
   ```qml
   let rawAppName = (n.appName || "").trim().toLowerCase();
   let summaryRaw = (n.summary || "").trim().toLowerCase();
   let rawEntry = (n.desktopEntry || "").trim().toLowerCase();
   if (rawAppName === "osd" || rawAppName === "sys-osd" || rawEntry === "osd" ||
       summaryRaw.startsWith("volume:") || summaryRaw.startsWith("brightness:") ||
       summaryRaw.startsWith("audio muted") || summaryRaw.startsWith("kbd brightness:")) {
       if (typeof n.dismiss === "function") n.dismiss();
       return;
   }
   ```
   Ensures that any external script or background task attempting to send synthetic OSD notifications will not generate popups, sounds, or history clutter.

### Verification
```bash
# 1. Press Volume Up/Down:
~/user_scripts/mako_osd/osd_router/osd_router.sh --vol-up 5
# Expected: Serpantinum native OSD pill appears smoothly; no notification popup appears; no Sine.wav sound plays.

# 2. Test synthetic OSD notification suppression:
notify-send -a OSD "Volume: 50%" && sleep 0.2 && hyprctl layers | grep qs-popups
# Expected: Exit code 1 (no qs-popups layer surface).

# 3. Test genuine application notification:
notify-send -a "Discord" "New Message" "Hello world" && sleep 0.2 && hyprctl layers | grep qs-popups
# Expected: Exit code 0 (notification popup displays normally).
```

---

## S-15: Matugen Palette Desync & Internal Overwrite

* **Status:** `[FIXED]`
* **Severity:** High (Theming Engine Regression)
* **Affected Components:** `~/.config/matugen/config.toml`, `~/.local/state/serpantinum/qs_matugen_colors.json`, `~/.config/quickshell/singletons/theme/ThemeBackend.qml`, `~/.config/quickshell/guide/theme/ThemeTabState.qml`
* **Symptoms:**
  - Serpantinum remained stuck on a stale teal palette even though Matugen was selected in Settings and the system Matugen palette (`~/.config/matugen/generated/dusky.json`) was updated.
  - Selecting **Matugen** in Serpantinum Settings or calling `ipc call theme reloadColors` overwrote `qs_colors.json` and `qs_matugen_colors.json` using Serpantinum's internal `scheme-tonal-spot` run on a stale wallpaper path.

### Root Cause Analysis
1. `~/.config/matugen/config.toml` had lost the `[templates.serpantinum_quickshell]` and `[templates.serpantinum_wallpaper]` blocks after a config update, so system Matugen runs never updated `qs_matugen_colors.json`, `qs_colors.json`, or `current_wallpaper`.
2. `qs_matugen_colors.json` was symlinked to `qs_colors.json`, preventing independent caching of the latest Matugen palette when switching away from static presets.
3. `ThemeBackend.updateColors()` and `ThemeTabState.applyPreset()` unconditionally called `Matugen.generate(...)`, overwriting system Matugen colors whenever the shell reloaded or switched back to Matugen.

### Solution
1. Restored `[templates.serpantinum_quickshell]`, `[templates.serpantinum_wallpaper]`, `[templates.shell_switcher]`, and `[templates.inir_quickshell]` in `~/.config/matugen/config.toml` (using `Shell.qml`, safe env-var JSON quoting, and symlink-safe unlinking before `cp -f`).
2. Updated `ThemeBackend.updateColors()` to passively reload `matugenColorsWatcher` (`qs_matugen_colors.json`) instead of spawning `Matugen.generate(...)`.
3. Updated `ThemeTabState.applyPreset()` to sync `qs_matugen_colors.json` → `qs_colors.json` and call `ThemeBackend.reloadColors()` when Matugen colors are already present, only falling back to `Matugen.generate(...)` if none exist.

### Verification
```bash
grep -E '"bg"|"accent"' ~/.config/matugen/generated/dusky.json
grep -E '"base"|"blue"' ~/.local/state/serpantinum/qs_colors.json
quickshell -p "$HOME/.config/quickshell/Shell.qml" ipc call theme reloadColors
# Expected: Both files report identical hex values before and after reloadColors.
```

---

## S-16: Serpantinum 2.7.4 Upgrade & Rust Daemon Migration

* **Status:** `[FIXED]`
* **Severity:** High (Major Upstream Upgrade: `2.3.0` → `2.7.4`)
* **Affected Components:** `~/.local/bin/serpantinum-{core,audio,gamma}`, `~/.local/bin/serpantinum{,d}`, `~/.config/quickshell/` (excluding `inir/`), `scripts/caching.sh`, `qmldir`, `singletons/system/Compositor.qml`, `dock/DockWindowState.qml`, `Shell.qml`, `singletons/system/Updater.qml`, `guide/AboutTab.qml`
* **Notes:**
  - Upstream `2.7.4` (`6e6d8319`) replaces Python/bash polling helpers with three pinned Rust binaries (verified via `SHA256SUMS` from upstream GitHub releases into `~/.local/bin/`):
    - `serpantinum-core 0.12.0` (`nix/core.nix`)
    - `serpantinum-audio 0.4.2` (`nix/audio.nix`)
    - `serpantinum-gamma 0.7.1` (`nix/gamma.nix`)
  - Upstream assumes `$SERPANTINUM_DIR/quickshell/Shell.qml`, whereas Dusky hosts Serpantinum at `~/.config/quickshell/Shell.qml` alongside `~/.config/quickshell/inir/`.
  - `bin/serpantinum`, `bin/serpantinumd`, and `scripts/caching.sh` were patched to default `SERPANTINUM_DIR` to `~/.config/quickshell` and resolve `Shell.qml` directly under root (with fallback to `quickshell/Shell.qml`).
  - `serpantinumd` keeps the S-06 respawn loop around `quickshell`.
  - Restored custom standalone files (`HyprlandState.qml`, `hypr_event_stream.py`, `bar/faces/power/`, `guide/bar/modules/BarPowerCard.qml`, `DuskyShell.qml`) and hooked `HyprlandState` into the new unified `Compositor.qml` singleton (`activeWorkspaceIndexFor`, `isWorkspaceOccupied`, `focusWorkspace`) and `DockWindowState.qml` (`isWorkspaceBusy`).
  - Reapplied `Shell.qml` `WallpaperEngine` guard + transparent `desktop-backdrop`, `DesktopMenu.qml` → `/usr/bin/skwd-wall-v2`, S-01 (`Clipboard.qml`), S-07 (`Updater.qml` & `AboutTab.qml`), S-14 (`NotificationManager.qml`), S-15 (`ThemeBackend.qml` + `duskyBlurWatcher`, `ThemeTabState.qml`).
  - Updated `dusky_shell_switch.sh` to stop `serpantinum-audio` cleanly when switching away.
  - Note: Upstream 2.7.4 also noticed system `quickshell 0.3.2-1` was built against Qt `6.12.0` while system `qt6-base` is `6.12.1-2` (rebuild/update recommended via pacman/AUR when convenient; no runtime crashes observed).

### Verification
```bash
serpantinum-core --version && serpantinum-audio version && serpantinum-gamma --version
cat ~/.config/quickshell/version.txt
~/user_scripts/hypr/dusky_shell_switch.sh serpantinum
pgrep -af "serpantinumd|Shell\.qml|serpantinum-core|serpantinum-audio|hypr_event_stream"
```

---

## S-17: serpantinum-core Processes Left Behind After a Switch

* **Status:** `[FIXED]`
* **Severity:** Medium (Memory and CPU, grows with every switch)
* **Affected Components:** `dusky_shell_switch.sh`
* **Symptoms:**
  - `pgrep -af serpantinum-core` lists `screentime track` (twice) and `watch locks` for every earlier Serpantinum session, plus one core daemon.

### Root Cause Analysis
`serpantinumd` is stopped with `KILL`, so its own cleanup never runs, and `kill_serpantinum_all` only knew `serpantinum-audio`. The trackers of 2.7.x stayed alive.

### Solution & Remediation
`kill_serpantinum_all` runs `serpantinum-core quit` and then stops what is left of `serpantinum-core screentime`, `watch` and the daemon.

### Verification
```bash
~/user_scripts/hypr/dusky_shell_switch.sh --serpantinum; sleep 5
~/user_scripts/hypr/dusky_shell_switch.sh --dusky; sleep 2
pgrep -af serpantinum-core      # nothing
```

---

## S-18: Alt+9 Does Nothing, Screen Time Counted Twice

* **Status:** `[FIXED]`
* **Severity:** Medium
* **Affected Components:** `smart_bar_toggle.sh`, `dusky_shell_switch.sh`
* **Symptoms:**
  - `Alt + 9` has no effect in Serpantinum since 2.7.4.
  - Two `serpantinum-core screentime track` processes run after every start.

### Root Cause Analysis
1. `qs_manager.sh stop` was removed upstream. The script ignores unknown actions silently.
2. `serpantinumd` starts `launch_daemon.sh` itself since 2.7. The switcher started it a second time.

### Solution & Remediation
1. `Alt + 9` uses `qs_manager.sh bar autohide`. The bar hides after about a second and comes back at the screen edge. Launcher and notifications keep working.
2. The switcher only starts `serpantinumd`.

### Verification
```bash
pgrep -fc '^[^ ]*serpantinum-core screentime'      # 1
```

---

## Diagnostic Guide for AI Agents

When working with Serpantinum:
1. **Always read this document and [00_SERPANTINUM_ISSUE_TRACKER.md](00_SERPANTINUM_ISSUE_TRACKER.md) first before altering any Serpantinum QML files.**
2. When testing QML changes, run Quickshell directly in a test harness:
   ```bash
   quickshell -p ~/.config/quickshell/quickshell/Shell.qml
   ```
3. Whenever an issue is discovered or patched:
   - Append the full root cause, fix, and verification steps to this document.
   - Add the issue entry to `00_SERPANTINUM_ISSUE_TRACKER.md` with status `[FIXED]`.
   - Update the master tracker in `../../troubleshoot/00_MASTER_ISSUE_TRACKER.md`.
   - Commit changes cleanly so other developers and AI agents can sync via `git pull`.
