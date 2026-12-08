# Checkpoint: NEO//TOKYO is not complete

This matrix is implementation evidence, not design approval. The installer completed twice in a disposable Arch CI container. A nested graphical smoke failed at startup, and a dedicated-disk Arch installation and physical GPU checks have **not** run. The later user decision overrides older workspace assignment: apps start manually, windows float by default, and workspaces 1–10 are generic.

| # | Stage | Evidence now | Work still required |
|---|---|---|---|
| 01 | Architecture | `docs/SPECIFICATION.md` | Detailed acceptance and validation |
| 02 | Separate clean Arch | User prerequisite | User's dedicated disk |
| 03 | GPU inventory | None | Physical hardware check |
| 04 | Network/packages | Disposable Arch CI installed pinned upstream/AUR packages and verified Hyprland/Quickshell packages | Dedicated-disk hardware/network check |
| 05 | Backup/recovery | Config backup; `tests/rollback.sh` checks injected copy failure, TERM, successful config install, manual restore | Package/service rollback and interrupted-process smoke on clean Arch |
| 06 | Pinned end-4 | Commit in `install.sh` | Full integration check |
| 07 | Hyprland Lua | `config/hypr/*.lua` | Runtime dispatcher validation |
| 08 | Quickshell | `config/quickshell/neo-tokyo/`, QML CI parse | Diagnose failed nested graphical smoke; real session |
| 09 | Tokyo Night | Palette JSON and QML colors | Central tokens and contrast QA |
| 10 | Floating/manual launch | `rules.lua`, autostart | Real window behavior check |
| 11 | Ten generic spaces | Lua loop, QML buttons | Multi-monitor checks |
| 12 | 26 hotkeys | `keybinds.lua` follows original table; installer removes upstream extra custom bind | Key-by-key and RDP passthrough test |
| 13 | Three islands | Separate `PanelWindow`s | Runtime, responsive layout |
| 14 | Dock/minimize | QML dock, `neoctl window`, persistent pins, saved auto-hide/reveal, window context menu | Runtime pin/launch, menu, minimize/restore and edge reveal interaction |
| 15 | Gallery/radial | QML app list, category and pinned favorites filter, quick actions, search Enter/arrow/Escape navigation | Runtime; cursor placement and keyboard interaction |
| 16 | Widgets/notifications | Journal, Bento metrics, saved notification history, timed popup, playerctl media status/actions, dashboard tasks/calendar | Runtime notification/media interaction, editable placement |
| 17 | Control center | Network/audio/power basics, brightness read and controls, saved Do Not Disturb toggle | Devices, Bluetooth, displays and runtime control check |
| 18 | Wallpaper/app themes | Original SVG | GTK/Qt, Firefox, Dolphin, icons, cursor, fonts, sound |
| 19 | Hyprlock | `config/hypr/hyprlock.conf`, original PNG and working hypridle lock command | Runtime lock/unlock and multi-monitor test |
| 20 | SDDM | None | Tokyo Arrival opt-in and test |
| 21 | GRUB/Plymouth | None | Tokyo Journey guarded opt-in and recovery |
| 22 | Connection Hub | Local SSH/RDP/SFTP/VPN/WinBox records, VPN up/down commands, private target-free recent history and QML list | Runtime, installed WinBox availability, supported NodeDesk bridge |
| 23 | Theme Studio | Profile effects | Preview, import/export, app adapters, undo |
| 24 | Resource Manager | Load/RAM/disk/temperatures/top processes, sysfs GPU/VRAM and active network counters in `neoctl` and QML; profile-based refresh interval | Runtime metric accuracy, shell-specific usage, broader GPU drivers |
| 25 | System Guardian | Disk space, failed units, pending updates, local config backup; validated archive restore with pre-restore backup, rollback and two-step UI | Btrfs snapshots, update workflow, real-session restore UI and broader recovery tests |
| 26 | Dashboard | Date/workspace/window count; saved tasks with add, due date, search, toggle and remove in `neoctl` and QML; month grid marking due tasks | Runtime calendar/task interaction, reminders, export |
| 27 | Three profiles | Config JSON and distinct runtime animation, blur, shadow and corner settings; adaptive Resource Manager interval | Real-session behavior and GPU measurements; broader per-app effects |
| 28 | Update/idempotency/rollback | Repeat dry-run, config backup, injected failure/config rollback test, two installer runs in disposable Arch CI | Full recovery after package/service failures and dedicated-disk repeat |
| 29 | Smoke/integration/GPU | ShellCheck/shfmt/Lua/Python/QML CI; two installer runs in Arch container; nested smoke attempted and failed | Diagnose CI startup, graphical integration and physical GPU |
| 30 | Release acceptance | No release claim | Complete and verify stages 01–29 |

## Next actions

1. Extend installer recovery to package/service failures and test a graphical Arch login on a separate disk or disposable VM.
2. Run a real Quickshell session; fix imports, APIs, layer placement and all click/keyboard flows.
3. Finish the dock, launcher, widgets, full control center and five modules to the functions in `docs/SPECIFICATION.md` and the original design discussion.
4. Add and test Hyprlock, SDDM, app themes and original sound assets. Keep SDDM and boot modifications opt-in.
5. Add GRUB/Plymouth only with explicit disk/EFI guard and recovery. Never touch Windows EFI or format disks.
6. Run dedicated-disk Arch installation; then user-assisted physical GPU and visual acceptance. llvmpipe is not performance evidence.

## 2026-12-07 continuation

- Confirmed `main` at `6eb5a1d` before editing, and inspected the exact pinned end-4 tree. Its `hyprland.lua` loads an upstream custom keybind after the base set; installation now removes that extra binding. No runtime key test has run.
- Config transaction now restores on nonzero exit, including INT/TERM exit paths. A temporary-fixture test injects a copy failure and TERM, checks restoration, completes a config installation, then checks manual rollback. This does not exercise packages, services, or a full installer process.
- Added persistent dock pins (`neoctl pins` / `pin-toggle`) and gallery category/favorites controls, focus styling, and search keyboard actions. Pin IDs now match the pinned upstream Quickshell's extensionless desktop-entry IDs; the backend migrates earlier `.desktop` entries. Backend tests pass; QML interaction remains unverified.
- Connection Hub can disconnect a saved VPN and records recent open/disconnect events without storing targets in the history. The UI shows recent events in a scrollable panel; backend tests pass, runtime remains unverified. The WinBox action still depends on a separately installed executable.
- Notification history now writes up to 100 entries to the existing per-user state directory and reloads them after shell restart; the UI can clear it. QML formatting CI has not yet shown runtime persistence.
- Dock now has a saved auto-hide toggle, bottom-edge reveal region, and a window menu for focus, minimize/restore, close, and app pinning. Input, menu placement, and timing need a graphical session check.
- [Nested graphical smoke #2](https://github.com/RYLE-307/NEO-TOKYO/actions/runs/47709180997) passed package installation and file verification but failed at `CBackend::create()`. [Diagnostic rerun #3](https://github.com/RYLE-307/NEO-TOKYO/actions/runs/47710357787) confirmed Weston Pixman started and Hyprland could not create a backend. [GL rerun #4](https://github.com/RYLE-307/NEO-TOKYO/actions/runs/48020710602) reached Aquamarine: Weston advertised `wl_compositor` v5 while Aquamarine requested v6, and the runner offered no usable DRM seat/allocator. This CI smoke is now non-gating; its failure remains visible. A VM or machine with a DRM render node is required for runtime validation. No Quickshell runtime conclusion is possible until Hyprland starts.
- Resource Manager now reports available DRM sysfs GPU usage/VRAM and active interface cumulative traffic with nulls when unavailable. It refreshes resources every 2/4/7 seconds for Beauty/Balanced/Performance. Synthetic sysfs unit tests pass; physical GPU accuracy is pending.
- Available local Arch environment is an existing WSL distro without Hyprland or Quickshell. The installer was **not** run on the working PC. The disposable Arch CI job installed packages/configs twice and verified the files, Hyprland, and Quickshell. No graphical login, dedicated-disk install, or physical GPU evidence was obtained.

Checks run locally for this continuation: Bash syntax, ShellCheck, shfmt, temporary config transaction test and bridge unit tests. [Disposable Arch CI run](https://github.com/RYLE-307/NEO-TOKYO/actions/runs/47707691673) completed the install and repeat steps; regular CI covers non-root Arch dry-run and QML formatting. Graphical startup was attempted separately and failed before the shell started. Stage 30 remains open.

## 2026-12-08 continuation

- Personal Dashboard now has locally saved tasks, optional ISO due dates, search, completion toggle and removal. The CLI uses an atomic per-user state file with mode 0600. A unit test covers persistence, due-date rejection, toggle and invalid IDs. QML interaction still needs a graphical session.
- A navigable month grid marks dates with open tasks. The QML parser checks syntax but the calendar layout and clicks have not been visually accepted.
- Profile metadata and live commands now agree: Beauty uses blur and animations, Balanced keeps animations but disables blur, Performance disables both and shadows. Corner rounding also differs. Unit tests check the commands, but Hyprland runtime and GPU measurements remain open.
- The widget panel now displays active player metadata and offers previous, play/pause and next through argument-only `playerctl` calls. Backend behavior is unit tested; MPRIS and panel layout need a real session check.
- System Guardian can restore one of its named desktop config archives. The backend rejects traversal, links and oversized archives, stages extraction, saves current configs before replacement and rolls back a failed replace. A temporary-fixture test covers successful restore, injected failure and a malicious path. The QML restore action requires two clicks; its real-session behavior remains unverified.
- Notifications now appear briefly on screen, with a saved Do Not Disturb toggle in the control center. History still records notifications while DND is on. Popup placement and persistence must be checked in a running Quickshell session.
- The resource and installer changes through `408c683` are pushed. [Repeat disposable Arch run](https://github.com/RYLE-307/NEO-TOKYO/actions/runs/48022801095) passed its overall workflow: install/reinstall and file verification succeeded, while its nested graphical step printed a failure. The smoke is deliberately non-gating because the runner cannot provide the required compositor protocol/DRM backend; a green workflow is not graphical acceptance.
- Local checks after the task change: eight Python bridge tests, Bash syntax, ShellCheck, shfmt and the config rollback fixture pass. The installer was not run on the working PC. Dedicated-disk, GPU and visual acceptance remain open.
