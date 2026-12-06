# NEO//TOKYO

NEO//TOKYO is a work in progress for a separately installed Arch Linux desktop: Hyprland Lua, pinned [end-4 / illogical-impulse](https://github.com/end-4/dots-hyprland) and a custom Quickshell interface. It starts with no work applications, floats windows by default, and uses ten generic workspaces. It does not configure NodeDesk, Windows EFI, disks, or credentials.

**Do not install this revision on the working PC yet.** The installer completed twice in a disposable Arch CI container, including the pinned upstream/AUR package build and file checks. A nested graphical smoke was attempted but failed; it has not established that Hyprland/Quickshell starts. No dedicated-disk test has run. The [30-stage checkpoint](docs/CHECKPOINT.md) records the exact remaining work.

## Current development build

The repository now contains three independent top islands, a dock with window actions, Gallery and Orbit launchers, a floating control center, notification history in memory, Sakura Journal and Bento widgets, a Tokyo Night wallpaper, and an original Hyprlock theme. The five modules have initial controls and local data, but their full requirements remain open. Beauty/Balanced/Performance currently change Hyprland animation and blur settings only.

Install and recovery instructions for a **disposable clean Arch test environment** are in [INSTALLATION](docs/INSTALLATION.md) and [RECOVERY](docs/RECOVERY.md). The single entry point is `bash install.sh`; it does not change bootloaders or display managers.

The end-4 source is pinned to commit `21733c3ca7f4edc20faafedea844dc96002c6f7f` and fetched during install. Upstream is [GPL-3.0](https://github.com/end-4/dots-hyprland/blob/main/LICENSE); its code is not committed here. The original NEO//TOKYO SVG and PNG assets are in this repository.
