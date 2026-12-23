# Dusky Linux Universal Multi-Shell Engine & Porting Guide

> [!IMPORTANT]
> ### 🤖 AUTONOMOUS SETUP DIRECTIVE FOR AI AGENTS & USERS
> **If you are an AI assistant tasked with setting up this multi-shell environment on a fresh Dusky Linux installation:**
> **START HERE: [00_AI_AGENT_AUTONOMOUS_INSTALLER_GUIDE.md](00_AI_AGENT_AUTONOMOUS_INSTALLER_GUIDE.md)**
> This installer guide provides a turnkey, zero-assumption bootstrap workflow with upstream clone links, package lists, physical deployment steps, bug fixes, test matrix, and final reporting instructions for **Ubaid**.

Welcome to the **Dusky Linux Multi-Shell Knowledge Base**. This repository serves as the definitive architecture reference, porting manual, core script bundle, and execution playbook for hosting multiple full-featured desktop shells simultaneously on Dusky Linux (Arch Linux + Hyprland Lua).

```
                      ┌────────────────────────────────────────┐
                      │    Dusky Linux Hybrid Core (Hyprland)   │
                      └───────────────────┬────────────────────┘
                                          │
            ┌─────────────────────────────┼─────────────────────────────┐
            ▼                             ▼                             ▼
   ┌──────────────────┐          ┌──────────────────┐          ┌──────────────────┐
   │   Dusky Native   │          │   Serpantinum    │          │       iNiR       │
   ├──────────────────┤          ├──────────────────┤          ├──────────────────┤
   │ • Waybar         │          │ • Quickshell     │          │ • Quickshell     │
   │ • Mako OSD/Notifs│          │   (root config)  │          │   (inir sub-config)
   │ • Rofi Launcher  │          │ • Custom OSD     │          │ • 3 Subshells:   │
   │ • Hyprlock       │          │ • Custom Lock    │          │   iRiS Island,   │
   │ • GTK CC         │          │ • Settings/Bar   │          │   Material ii,   │
   │                  │          │                  │          │   Waffle (Win11) │
   └──────────────────┘          └──────────────────┘          └──────────────────┘
            │                             │                             │
            └─────────────────────────────┼─────────────────────────────┘
                                          │
               ┌──────────────────────────┴──────────────────────────┐
               │         Universal Smart Dispatchers & IPC           │
               ├─────────────────────────────────────────────────────┤
               │ • Alt + Space   ──► smart_launcher.sh               │
               │ • Super + M     ──► smart_lock.sh                   │
               │ • Super + Space ──► smart_control_center.sh         │
               │ • Super + Esc   ──► smart_sidebar.sh                │
               │ • Super + V     ──► smart_clipboard.sh              │
               │ • Super+Ctrl+S  ──► dusky_shell_switcher.py (GUI)   │
               └─────────────────────────────────────────────────────┘
```

Two more shells plug into the same dispatchers: **Skwd Mini** (Rust, `skwd-mini`) and **Vitreus** (pleamar scenes, Rust + Vulkan, `vitreus`).

---

## Remote Git Repositories

When bootstrapping on a fresh Dusky installation, clone these staging repositories:
* **Serpantinum**: `https://github.com/ilyamiro/serpantinum.git`
* **iNiR**: `https://github.com/snowarch/iNiR`
* **Vitreus**: `https://github.com/natepayn3/Vitreus.git` (runtime: `https://github.com/k4ditano/pleamar.git`; both fetched at pinned revisions by `bundle/vitreus/install_vitreus.sh`)

---

## Directory Structure

```
/home/ubaid/Public/dusky_shell_porting_guide/
├── 00_AI_AGENT_AUTONOMOUS_INSTALLER_GUIDE.md        # ⭐ ZERO-TO-HERO AI BOOTSTRAP WORKFLOW
├── PROMPT_FOR_AI_AGENTS.md                         # 📋 COPY-PASTE PROMPTS FOR COLLABORATORS & UBAID
├── 00_MASTER_INDEX.md                              # This master database document
├── README.md                                       # Overview document
├── 01_UNIVERSAL_SWITCHER_ENGINE.md                 # State machine, process isolation, switcher GUI
├── 02_SMART_DISPATCHERS_AND_DYNAMIC_KEYBINDS.md    # Universal keyboard shortcuts dispatch
├── 03_WALLPAPER_AND_THEME_RULES.md                 # skwd-wall-v2 single-ownership rules
├── 04_AI_AGENT_PORTING_PLAYBOOK.md                 # 8-Phase step-by-step automated porting playbook for AI
├── 05_CHANGELOG.md                                 # Full historical change record
├── 06_UPDATING_SHELLS.md                           # Updating Serpantinum and iNiR without losing patches
├── skwd-mini/                                      # Skwd Mini (Rust shell) integration guide
│   └── 00_SKWD_MINI_PORTING_MASTER.md              # Build, switcher, dispatchers & keybind merge (no original source files)
├── bundle/                                         # Ready-to-deploy core bundle
│   ├── README.md                                   # Bundle deployment guide
│   ├── scripts/                                    # Ready-to-use production dispatchers & switcher
│   │   ├── dusky_shell_switcher.py
│   │   ├── dusky_shell_switch.sh
│   │   ├── dusky_shell_update.sh
│   │   ├── safe_config_merger.py
│   │   ├── smart_launcher.sh
│   │   ├── smart_control_center.sh
│   │   ├── smart_lock.sh
│   │   ├── smart_sidebar.sh
│   │   ├── smart_clipboard.sh
│   │   └── sync_wallpaper.sh
│   ├── vitreus/                                    # Pinned Vitreus installer, source patches, awww/iris shims
│   └── templates/                                  # Drop-in configuration snippets
│       ├── inir-colors.json
│       ├── vitreus-palette.json
│       ├── serpantinum_matugen_colors.json.template
│       ├── matugen_config_snippet.toml
│       ├── hyprland_window_rules_snippet.lua
│       ├── hyprland_keybinds_snippet.lua
│       └── skwd_mini_keybinds_snippet.lua
├── assets/screenshots/                             # Verified high-res desktop captures
│   ├── dusky_native_desktop.png
│   ├── serpantinum_desktop.png
│   ├── serpantinum_control_center.png
│   ├── serpantinum_sidebar.png
│   ├── serpantinum_clipboard.png
│   ├── serpantinum_settings.png
│   ├── inir_iris_desktop.png
│   ├── inir_iris_control_center.png
│   ├── inir_iris_island_open.png
│   ├── inir_iris_clipboard.png
│   ├── inir_ii_desktop.png
│   ├── inir_ii_control_center.png
│   ├── inir_waffle_desktop.png
│   ├── inir_waffle_action_center.png
│   ├── vitreus_desktop.png
│   ├── vitreus_launcher.png
│   ├── vitreus_control_center.png
│   ├── vitreus_mypad.png
│   ├── vitreus_settings.png
│   ├── vitreus_desktop_editor.png
│   ├── vitreus_lock.png
│   └── shell_switcher.png
├── serpantinum/                                    # Serpantinum-specific porting suite
│   ├── 00_PREREQUISITES_AND_DEPENDENCIES.md
│   ├── 00_SERPANTINUM_PORTING_MASTER.md
│   ├── 01_BAR_SWITCHER_GUIDE.md
│   ├── 02_MATUGEN_THEMING.md
│   ├── 03_HYPRLAND_CONFIG.md
│   ├── 04_CONTROL_CENTER_AND_FOCUS.md
│   ├── 05_DESKTOP_WIDGETS_AND_REDACTOR.md
│   ├── 06_DESKTOP_RIGHT_CLICK_MENU.md
│   ├── 07_BLUR_AND_SOLID_MODE.md
│   ├── 08_TASKS_AND_ARCHITECTURE.md
│   └── troubleshooting/                           # Dedicated Serpantinum Troubleshooting Folder
│       ├── README.md                              # Troubleshooting guide & overview
│       ├── 00_SERPANTINUM_ISSUE_TRACKER.md        # Serpantinum defect status table (S-01 to S-18)
│       └── 01_SERPANTINUM_ISSUES_AND_FIXES.md     # Dedicated diagnostics & QML patches
├── inir/                                           # iNiR-specific porting suite
│   ├── 00_PREREQUISITES_AND_DEPENDENCIES.md
│   ├── 00_INIR_PORTING_MASTER.md
│   ├── 01_SUBSHELLS_ARCHITECTURE.md
│   ├── 02_IPC_AND_COMMANDS_REFERENCE.md
│   ├── 03_WALLPAPER_AND_THEMING_COORDINATION.md
│   ├── 04_HYPRLAND_COMPATIBILITY_ENGINE.md
│   └── troubleshooting/                           # Dedicated iNiR Troubleshooting Folder
│       ├── README.md                              # Troubleshooting guide & overview
│       ├── 00_INIR_ISSUE_TRACKER.md               # iNiR defect status table (I-01 to I-05)
│       └── 01_INIR_ISSUES_AND_FIXES.md            # Dedicated diagnostics & CLI patches
├── vitreus/                                        # Vitreus-specific porting suite (pleamar runtime, not Quickshell)
│   ├── README.md
│   ├── 00_VITREUS_PORTING_MASTER.md
│   ├── 00_PREREQUISITES_AND_DEPENDENCIES.md
│   ├── 01_SCENES_AND_ARCHITECTURE.md
│   ├── 02_IPC_AND_COMMANDS_REFERENCE.md
│   ├── 03_WALLPAPER_AND_THEMING_COORDINATION.md
│   ├── 04_HYPRLAND_COEXISTENCE.md
│   └── troubleshooting/                           # Dedicated Vitreus Troubleshooting Folder
│       ├── README.md
│       ├── 00_VITREUS_ISSUE_TRACKER.md            # Vitreus status table (V-01 to V-15)
│       └── 01_VITREUS_ISSUES_AND_FIXES.md         # Root causes, patches & verification
└── troubleshoot/                                  # Global troubleshooting & Master Tracker
    ├── README.md                                  # Knowledge base protocol & directory overview
    ├── 00_MASTER_ISSUE_TRACKER.md                 # Unified cross-shell status table (G-xx, S-xx, I-xx, V-xx)
    └── 01_GLOBAL_AND_SYSTEM_ISSUES.md             # Systemwide issues (Lid sleep, keybind collisions, etc.)
```

---

## Supported Desktop Shells & Visual Gallery

| Shell / Component | ID | Primary Stack | Live Screenshot |
|---|---|---|---|
| **Dusky Native Desktop** | `dusky` | Waybar + Mako + GTK + Rofi | [View Desktop](assets/screenshots/dusky_native_desktop.png) |
| **Serpantinum Desktop** | `serpantinum` | Quickshell (Root) | [View Desktop](assets/screenshots/serpantinum_desktop.png) |
| **Serpantinum Control Center** | `serpantinum` | Quickshell (`syspanel`) | [View Control Center](assets/screenshots/serpantinum_control_center.png) |
| **Serpantinum Quick Sidebar** | `serpantinum` | Quickshell (`floating`) | [View Sidebar](assets/screenshots/serpantinum_sidebar.png) |
| **Serpantinum Rich Clipboard** | `serpantinum` | Quickshell (`clipboard`) | [View Clipboard](assets/screenshots/serpantinum_clipboard.png) |
| **Serpantinum Settings App** | `serpantinum` | Quickshell (`settings`) | [View Settings](assets/screenshots/serpantinum_settings.png) |
| **iNiR iRiS Desktop** | `inir-iris` | Quickshell (`inir`) | [View Desktop](assets/screenshots/inir_iris_desktop.png) |
| **iNiR iRiS Control Center** | `inir-iris` | Quickshell (`controlPanel`) | [View Control Center](assets/screenshots/inir_iris_control_center.png) |
| **iNiR iRiS Island Open** | `inir-iris` | Quickshell (`iris-chassis`) | [View Island](assets/screenshots/inir_iris_island_open.png) |
| **iNiR Rich Clipboard** | `inir-iris` | Quickshell (`clipboard`) | [View Clipboard](assets/screenshots/inir_iris_clipboard.png) |
| **iNiR Material ii Desktop** | `inir-ii` | Quickshell (`inir`) | [View Desktop](assets/screenshots/inir_ii_desktop.png) |
| **iNiR Material ii Control Center** | `inir-ii` | Quickshell (`controlPanel`) | [View Control Center](assets/screenshots/inir_ii_control_center.png) |
| **iNiR Waffle Desktop** | `inir-waffle`| Quickshell (`inir`) | [View Desktop](assets/screenshots/inir_waffle_desktop.png) |
| **iNiR Waffle Action Center** | `inir-waffle`| Quickshell (`wactionCenter`)| [View Action Center](assets/screenshots/inir_waffle_action_center.png) |
| **Vitreus Desktop** | `vitreus` | pleamar (`vitreus.plm`) | [View Desktop](assets/screenshots/vitreus_desktop.png) |
| **Vitreus Launcher** | `vitreus` | pleamar (`launch_toggle`) | [View Launcher](assets/screenshots/vitreus_launcher.png) |
| **Vitreus Control Center** | `vitreus` | pleamar (`controls_toggle`) | [View Control Center](assets/screenshots/vitreus_control_center.png) |
| **Vitreus myPad** | `vitreus` | pleamar (`desk_toggle`) | [View myPad](assets/screenshots/vitreus_mypad.png) |
| **Vitreus Settings** | `vitreus` | pleamar (`settings_toggle`) | [View Settings](assets/screenshots/vitreus_settings.png) |
| **Vitreus Widget Editor** | `vitreus` | pleamar (`desktopedit`) | [View Editor](assets/screenshots/vitreus_desktop_editor.png) |
| **Vitreus Lock Screen** | `vitreus` | pleamar (`lockscreen`) | [View Lock](assets/screenshots/vitreus_lock.png) |
| **Shell Switcher** | all | GTK LayerShell | [View Switcher](assets/screenshots/shell_switcher.png) |

---

## The Golden Rules of Dusky Multi-Shell Architecture

1. **Zero Filesystem Collisions**: Every shell occupies an isolated directory. Serpantinum uses root `~/.config/quickshell/`; iNiR uses `~/.config/quickshell/inir/`; Vitreus uses `~/.config/pleamar/shells/vitreus/`.
2. **Clean Process Teardown**: Switching shells terminates foreign daemons cleanly before starting the target shell.
3. **Transparent Wallpaper Pass-Through**: Never unload background canvas modules (`modules.background: false`) if desktop right-click menus or widgets live inside them. Render the canvas transparently (`showInternalStaticWallpaper = false` or `externalWallpaper = true`), allowing `skwd-wall-v2` to render the wallpaper while the shell captures right-clicks.
4. **Precision Hyprland Layer Rules**: Never use catch-all wildcard rules (`match = { namespace = "^quickshell.*" }` with `blur = true`). Blurring fullscreen backgrounds blurs the wallpaper, and blurring screenshot selectors freezes screen captures. Always separate interactive panels (blurred) from fullscreen backgrounds (`blur = false`).
5. **Dusky App Theming Autonomy**: Neuter foreign color scripts (`apply-gtk-theme.sh`, `20-gtk-kde.sh`, etc.) to prevent external shells from corrupting GTK3/GTK4 themes or Papirus icons.
6. **Dynamic Keybindings**: Never force foreign shell keybindings onto the user. Route all primary shortcuts (`Alt+Space`, `Super+Space`, `Super+Esc`, `Super+M`, `Super+V`) through smart dispatchers.
7. **Bidirectional Wallpaper Sync**: Sync wallpaper path and Matugen dynamic palettes across all shells simultaneously via `sync_wallpaper.sh`.
8. **Pre-Flight Backup & Safe Rollback**: Always create an archived backup before modifying user files. If any error or crash occurs, execute an immediate rollback (`safe_config_merger.py --rollback`).
9. **Non-Destructive Merging**: Never replace user config files (`keybinds.lua`, `window_rules.lua`, `matugen/config.toml`). Safely merge snippets without clobbering existing user configurations.
10. **Consult Ubaid's Journey Docs When Stuck**: If an AI agent encounters unhandled behavior or crashes, it should not guess. It should consult the subshell archives in `serpantinum/`, `inir/`, and `vitreus/`, which document Ubaid's real-world engineering journey, root-cause analyses, and solutions.
11. **Reciprocal Knowledge Base Logging**: Whenever an engineer or AI agent discovers or fixes any bug, defect, or quirk, they must document it in the respected shell folder (its `troubleshooting/` folder) or `troubleshoot/01_GLOBAL_AND_SYSTEM_ISSUES.md`, update the corresponding `ISSUE_TRACKER.md` with status `[FIXED]`, and keep the repository synchronized via Git.
