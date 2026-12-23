# Vitreus Troubleshooting Knowledge Base

Root causes, patches and verification steps for every issue met while porting **Vitreus** to Dusky Linux.

---

## Directory Inventory

1. [00_VITREUS_ISSUE_TRACKER.md](00_VITREUS_ISSUE_TRACKER.md): status registry (`V-01` to `V-15`) and regression commands.
2. [01_VITREUS_ISSUES_AND_FIXES.md](01_VITREUS_ISSUES_AND_FIXES.md): detailed diagnostics and fixes.

---

## First Checks

```bash
~/user_scripts/hypr/dusky_shell_switch.sh --status
pgrep -af 'pleamar --scene'                                   # one line per scene
tail -n 40 ~/.local/share/pleamar/vitreus/vitreus.log         # main scene
ls ~/.local/share/pleamar/vitreus/logs/                       # the others
pleamar --check ~/.config/pleamar/shells/vitreus/vitreus.plm  # does it load?
```

| Symptom | Look at |
| :--- | :--- |
| "Vitreus is not installed" | Run `bundle/vitreus/install_vitreus.sh` |
| Wrong or old colours | V-03, V-04, then `~/user_scripts/hypr/sync_wallpaper.sh` |
| The switcher refuses to switch | V-11: the screen lock is active |
| Right click on the desktop does nothing | V-13 |
| Installer: "these patches no longer fit" | Upstream changed: adjust that patch in `dusky_patches.py` |

---

## AI Agent Directives
- Edit `bundle/vitreus/dusky_patches.py`, not only the installed copy: the next install replaces the folder.
- After a change, leave Vitreus, run the installer, and switch back.
- pleamar reloads saved scenes, but environment, shims and `surface` lines need a restart.
- New issue: write it up in [01_VITREUS_ISSUES_AND_FIXES.md](01_VITREUS_ISSUES_AND_FIXES.md), register it in [00_VITREUS_ISSUE_TRACKER.md](00_VITREUS_ISSUE_TRACKER.md) and in the [master tracker](../../troubleshoot/00_MASTER_ISSUE_TRACKER.md).
