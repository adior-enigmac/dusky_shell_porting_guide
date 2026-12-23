# Updating Shells Without Losing Dusky's Patches

Every ported shell carries Dusky's own patches. Upstream's updaters (`install.sh`, `serpantinum update`, `inir update`, `inir hub update`) overwrite them, so they must never be used here ([S-07](serpantinum/troubleshooting/01_SERPANTINUM_ISSUES_AND_FIXES.md#s-07-upstream-updater-overwrite-trap--permanent-neutralization)).

| Shell | Update with |
| :--- | :--- |
| Serpantinum, iNiR (base, families, runtime) | `~/user_scripts/hypr/dusky_shell_update.sh` |
| Vitreus | `bundle/vitreus/install_vitreus.sh`, see [vitreus/](vitreus/00_VITREUS_PORTING_MASTER.md) |
| Skwd Mini | by hand, see [skwd-mini/](skwd-mini/00_SKWD_MINI_PORTING_MASTER.md) |

---

## 1. Daily Use

```bash
cd ~/user_scripts/hypr
./dusky_shell_update.sh --check                  # what is installed, what is new, which files are patched
./dusky_shell_update.sh serpantinum --dry-run    # merge only, change nothing
./dusky_shell_update.sh serpantinum              # update, asks before going live
./dusky_shell_update.sh all                      # Serpantinum, then iNiR
./dusky_shell_update.sh --rollback serpantinum   # undo the last update (up to two in a row)
```

| Option | Effect |
| :--- | :--- |
| `--to REF` | A tag or commit instead of the newest upstream. Older versions work too. |
| `--yes` | Do not ask before going live. |
| `--no-test` | Do not start the shell afterwards. |
| `--patches SHELL` | Print Dusky's patches as one diff. |

The start test switches the screen to the updated shell for a few seconds (iNiR: Iris, ii and Waffle, about 25 s), then returns to the shell that was active. The first run per shell clones upstream and takes about a minute.

---

## 2. What It Does

1. **Records the live files** in a private git repository, so your own later edits count as patches too.
2. **Fetches upstream** and lays it out the way it is installed here.
3. **Merges** old upstream, new upstream and the live files (three-way), outside the live folders.
4. **Checks** the syntax of every changed shell script, Python file and JSON file.
5. **Downloads the programs** this version pins, only if they changed, and checks their SHA-256.
6. **Backs up** to `~/.config/dusky_multishell_backups/<shell>_update_<TIMESTAMP>/`.
7. **Copies only the changed files**, then compares the result with the merge.
8. **Starts the shell** through the switcher: the process must stay up and draw its surfaces.
9. **Undoes everything** if step 7 or 8 fails.

Upstream installers are never run. Nothing outside the shell's own files, programs and version records is changed.

| Path | Content |
| :--- | :--- |
| `~/.local/share/dusky-shell-update/<shell>/repo` | Branches `upstream` (untouched releases) and `dusky` (live files) |
| `~/.local/share/dusky-shell-update/<shell>/upstream` | Clone of the upstream project |
| `~/.local/share/dusky-shell-update/<shell>/state.json` | Upstream commit and plugin versions now installed |

### What belongs to each shell
- **Serpantinum**: `~/.config/quickshell/` without `inir/`, `~/.local/bin/serpantinum{,d}`, and the daemons `serpantinum-{core,audio,gamma}` at the versions in upstream's `nix/*.nix`.
- **iNiR**: `~/.config/quickshell/inir/`, the families in `~/.local/share/inir/plugins/` (from the iNiR hub, only versions that fit the base), and the `inir`, `qs-rs` and `inir-accel` programs from `sdata/prebuilt.json`. New `appearance.wallpaperTheming.enable*` switches are added as `false` (I-05).

---

## 3. When Upstream Changed the Same Lines

The script stops with exit code 3 and lists the files. **Nothing live has changed.** Edit the listed files under `~/.local/share/dusky-shell-update/<shell>/merge/`, remove the `<<<<<<<`, `=======` and `>>>>>>>` marks, then:

```bash
./dusky_shell_update.sh --continue serpantinum
./dusky_shell_update.sh --abort serpantinum      # or give up
```

The part between `<<<<<<<` and `=======` is Dusky's version, the part below is upstream's. Keep Dusky's behaviour as described in the issue the patch belongs to (S-xx, I-xx).

---

## 4. If Something Goes Wrong

| Message | Meaning |
| :--- | :--- |
| `update undone, you are where you were` | The new version did not start. The lines above show the error. |
| `the last update was cut off half way` | Power loss or a kill while copying. Run `--rollback SHELL`. |
| `matches no upstream version` | First run only: too many files differ to find the upstream commit they came from. |
| `starts, with log messages not seen before` | The shell works. Look at the listed warnings. |
| `new in upstream and not installed by this script` | Upstream added a top-level folder. Decide whether this port needs it. |

A merge without conflicts proves that the text fits, not that every feature works. After an update, run through the regression matrix in the shell's `troubleshooting/` folder.
