# Vitreus Porting Documentation Index

This directory contains the technical archive, patch list and architectural reference for porting **Vitreus** (a liquid-glass desktop shell) to Dusky Linux.

> [!IMPORTANT]
> Vitreus is **not** a Quickshell shell. It is a set of `.plm` scenes with Luau logic, drawn by its own Rust + Vulkan runtime, **pleamar**. `qs list`, QML patches and `quickshell` process patterns do not apply to it.

## Documentation Manifest

1. [00_VITREUS_PORTING_MASTER.md](00_VITREUS_PORTING_MASTER.md) - Master playbook: installation, patches, switcher, dispatchers, updating and removal.
2. [00_PREREQUISITES_AND_DEPENDENCIES.md](00_PREREQUISITES_AND_DEPENDENCIES.md) - Packages, pinned sources, fonts, and what must not be installed.
3. [01_SCENES_AND_ARCHITECTURE.md](01_SCENES_AND_ARCHITECTURE.md) - pleamar, the scenes, their keepers, start and teardown order, files on disk.
4. [02_IPC_AND_COMMANDS_REFERENCE.md](02_IPC_AND_COMMANDS_REFERENCE.md) - `pleamar --say` reference and the commands behind each shortcut.
5. [03_WALLPAPER_AND_THEMING_COORDINATION.md](03_WALLPAPER_AND_THEMING_COORDINATION.md) - `skwd-wall-v2` ownership, Matugen palette, the `awww` and `iris` shims.
6. [04_HYPRLAND_COEXISTENCE.md](04_HYPRLAND_COEXISTENCE.md) - Layers, gaps, borders, hypridle, polkit, notifications, screen lock.
7. [troubleshooting/](troubleshooting/README.md) - Dedicated troubleshooting folder:
   - [00_VITREUS_ISSUE_TRACKER.md](troubleshooting/00_VITREUS_ISSUE_TRACKER.md) - Status of every Vitreus issue (`V-01` to `V-15`) and regression commands.
   - [01_VITREUS_ISSUES_AND_FIXES.md](troubleshooting/01_VITREUS_ISSUES_AND_FIXES.md) - Root causes, patches and verification.

## Installer Files

| Path | Purpose |
| :--- | :--- |
| [`bundle/vitreus/install_vitreus.sh`](../bundle/vitreus/install_vitreus.sh) | Pinned installer (`--rebuild`, `--remove`) |
| [`bundle/vitreus/dusky_patches.py`](../bundle/vitreus/dusky_patches.py) | The 18 source patches, all or nothing |
| [`bundle/vitreus/dusky-bin/`](../bundle/vitreus/dusky-bin/) | `awww` and `iris` shims, visible to Vitreus only |
| [`bundle/templates/vitreus-palette.json`](../bundle/templates/vitreus-palette.json) | Matugen template |
