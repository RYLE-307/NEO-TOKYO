#!/usr/bin/env bash
set -Eeuo pipefail

VERSION=0.1.0-alpha
UPSTREAM_URL=https://github.com/end-4/dots-hyprland.git
UPSTREAM_COMMIT=21733c3ca7f4edc20faafedea844dc96002c6f7f
YAY_COMMIT=a2812a593d4017a657bbedf98761db78072b5e4c
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
STATE=${XDG_STATE_HOME:-$HOME/.local/state}/neo-tokyo
CACHE=${XDG_CACHE_HOME:-$HOME/.cache}/neo-tokyo
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
DRY=0
ROLLBACK=
PROFILE=Balanced
for arg in "$@"; do
  case "$arg" in
  --dry-run) DRY=1 ;;
  --rollback=*) ROLLBACK=${arg#*=} ;;
  --profile=Beauty | --profile=Balanced | --profile=Performance) PROFILE=${arg#*=} ;;
  --help)
    printf 'Usage: bash install.sh [--dry-run] [--profile=Beauty|Balanced|Performance] [--rollback=RUN_ID]\n'
    exit 0
    ;;
  *)
    printf 'Unknown option: %s\n' "$arg" >&2
    exit 2
    ;;
  esac
done

log() { printf '[NEO//TOKYO] %s\n' "$*"; }
run() { if ((DRY)); then
  printf '[dry-run]'
  printf ' %q' "$@"
  printf '\n'
else "$@"; fi; }
fail() {
  log "ERROR: $*" >&2
  exit 1
}
preflight() {
  [[ $(uname -s) == Linux ]] || {
    ((DRY)) && {
      log 'Linux required for installation'
      return
    }
    fail 'Linux required'
  }
  [[ -f /etc/arch-release ]] || {
    ((DRY)) && {
      log 'Arch Linux required for installation'
      return
    }
    fail 'Arch Linux required'
  }
  ((EUID != 0)) || fail 'Run as regular user with sudo, never root'
  command -v sudo >/dev/null || fail 'sudo is required'
  command -v pacman >/dev/null || fail 'pacman is required'
  command -v git >/dev/null || fail 'git is required'
  command -v sha256sum >/dev/null || fail 'sha256sum is required'
  [[ $HOME != /root && -w $HOME ]] || fail 'Writable non-root HOME required'
  ((DRY)) || sudo -v
  log "Preflight OK; profile=$PROFILE"
}
backup_target() {
  local rel=$1 target="$CONFIG/$1"
  if [[ -e $target || -L $target ]]; then
    run mkdir -p "$BACKUP/$(dirname "$rel")"
    run cp -a -- "$target" "$BACKUP/$rel"
    printf '%s\n' "$rel" >>"$MANIFEST"
  else
    printf 'NEW:%s\n' "$rel" >>"$MANIFEST"
  fi
}
restore() {
  local id=$1 dir="$STATE/backups/$1" line target
  [[ $id =~ ^[0-9]{8}T[0-9]{6}-[0-9]+$ ]] || fail 'Invalid rollback ID'
  [[ -f $dir/manifest ]] || fail "No backup manifest: $id"
  while IFS= read -r line; do
    if [[ $line == NEW:* ]]; then
      target="$CONFIG/${line#NEW:}"
      run rm -rf -- "$target"
    else
      target="$CONFIG/$line"
      run rm -rf -- "$target"
      run mkdir -p "$(dirname "$target")"
      run cp -a -- "$dir/$line" "$target"
    fi
  done <"$dir/manifest"
  log "Config rollback complete: $id (packages were not removed)"
}
rollback_on_error() {
  local exit_code=$?
  trap - EXIT
  if [[ ${INSTALL_STARTED:-0} == 1 && ${INSTALL_COMMITTED:-0} == 0 ]]; then
    log 'Installation interrupted; restoring backed-up configs'
    restore "$BACKUP_ID" || log 'Automatic rollback failed; use docs/RECOVERY.md'
  fi
  exit "$exit_code"
}
install_dependencies() {
  local -a packages=(base-devel git rsync hyprland hyprlock hypridle hyprsunset xorg-xwayland
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk kitty dolphin fuzzel firefox
    pipewire wireplumber pipewire-pulse networkmanager polkit-kde-agent python btop
    telegram-desktop remmina wf-recorder
    qt6-wayland qt6-5compat qt6-imageformats qt6-svg qt6-multimedia qt6-positioning
    qt6-quicktimeline qt6-sensors qt6-tools qt6-translations qt6-virtualkeyboard
    kirigami kdialog syntax-highlighting wl-clipboard cliphist grim slurp
    brightnessctl playerctl pamixer pavucontrol noto-fonts noto-fonts-cjk
    noto-fonts-emoji ttf-jetbrains-mono-nerd)
  run sudo pacman -Syu --needed --noconfirm "${packages[@]}"
  # end-4 uses an exact Quickshell git revision; build its pinned PKGBUILD as user.
  if ! command -v yay >/dev/null; then
    local yaydir="$CACHE/yay-bin"
    if [[ ! -d $yaydir/.git ]]; then run git clone https://aur.archlinux.org/yay-bin.git "$yaydir"; fi
    run git -C "$yaydir" fetch origin "$YAY_COMMIT"
    run git -C "$yaydir" checkout --detach "$YAY_COMMIT"
    if ((DRY)); then log "Would inspect/build yay-bin as non-root"; else
      (cd "$yaydir" && makepkg -si --noconfirm)
    fi
  fi
  local name pkgdir
  for name in basic audio backlight hyprland portal python screencapture toolkit widgets quickshell-git; do
    pkgdir="$CACHE/end-4/sdata/dist-arch/illogical-impulse-$name"
    if ((DRY)); then
      log "Would resolve/build upstream package $name as non-root"
      continue
    fi
    [[ -f $pkgdir/PKGBUILD ]] || fail "Missing upstream PKGBUILD: $name"
    local -a deps=()
    # PKGBUILD comes from the verified, pinned upstream commit.
    mapfile -t deps < <(
      declare -a depends=() makedepends=()
      # shellcheck source=/dev/null
      source "$pkgdir/PKGBUILD"
      printf '%s\n' "${depends[@]}" "${makedepends[@]}" | sed '/^$/d'
    )
    if ((${#deps[@]})); then yay -S --needed --noconfirm --asdeps "${deps[@]}"; fi
    (cd "$pkgdir" && makepkg -fsi --noconfirm)
  done
}
check_hyprland() {
  if ((DRY)); then
    log 'Would verify Hyprland >= 0.55 with Lua'
    return
  fi
  local version
  version=$(pacman -Q hyprland | awk '{print $2}')
  (($(vercmp "$version" 0.55) >= 0)) || fail "Hyprland $version lacks required Lua configuration"
}
fetch_upstream() {
  local dir="$CACHE/end-4" head
  if [[ ! -d $dir/.git ]]; then run git clone "$UPSTREAM_URL" "$dir"; fi
  run git -C "$dir" fetch origin "$UPSTREAM_COMMIT"
  run git -C "$dir" checkout --detach "$UPSTREAM_COMMIT"
  if ((DRY == 0)); then
    head=$(git -C "$dir" rev-parse HEAD)
    [[ $head == "$UPSTREAM_COMMIT" ]] || fail 'Pinned upstream commit mismatch'
    git -C "$dir" submodule update --init --recursive
  fi
}
install_configs() {
  local src="$CACHE/end-4/dots/.config" rel
  for rel in hypr quickshell kitty neo-tokyo; do backup_target "$rel"; done
  for rel in hypr quickshell kitty; do
    run rm -rf -- "$CONFIG/$rel"
    run mkdir -p "$CONFIG/$rel"
    run rsync -a "$src/$rel/" "$CONFIG/$rel/"
  done
  # The upstream custom keybind adds an extra action; keep the NEO set exclusive.
  run rm -f -- "$CONFIG/hypr/custom/keybinds.lua"
  run install -m 0644 "$ROOT/config/hypr/execs.lua" "$CONFIG/hypr/hyprland/execs.lua"
  run install -m 0644 "$ROOT/config/hypr/hyprlock.conf" "$CONFIG/hypr/hyprlock.conf"
  run install -m 0644 "$ROOT/config/hypr/hypridle.conf" "$CONFIG/hypr/hypridle.conf"
  run install -m 0644 "$ROOT/config/hypr/keybinds.lua" "$CONFIG/hypr/hyprland/keybinds.lua"
  run install -m 0644 "$ROOT/config/hypr/rules.lua" "$CONFIG/hypr/hyprland/rules.lua"
  if [[ $PROFILE == Performance ]]; then
    run install -m 0644 "$ROOT/config/hypr/general-Performance.lua" "$CONFIG/hypr/custom/general.lua"
  else
    run install -m 0644 "$ROOT/config/hypr/general.lua" "$CONFIG/hypr/custom/general.lua"
  fi
  run rm -rf -- "$CONFIG/neo-tokyo"
  run mkdir -p "$CONFIG/neo-tokyo"
  run install -m 0644 "$ROOT/config/neo-tokyo/palette.json" "$CONFIG/neo-tokyo/palette.json"
  run install -m 0644 "$ROOT/config/neo-tokyo/profile-$PROFILE.json" "$CONFIG/neo-tokyo/profile.json"
  run mkdir -p "$CONFIG/quickshell/neo-tokyo" "$CONFIG/neo-tokyo/bin"
  run rsync -a "$ROOT/config/quickshell/neo-tokyo/" "$CONFIG/quickshell/neo-tokyo/"
  run install -m 0755 "$ROOT/bin/neoctl" "$CONFIG/neo-tokyo/bin/neoctl"
  local profile
  for profile in Beauty Balanced Performance; do
    run install -m 0644 "$ROOT/config/neo-tokyo/profile-$profile.json" "$CONFIG/neo-tokyo/profile-$profile.json"
  done
}
main() {
  preflight
  if [[ -n $ROLLBACK ]]; then
    restore "$ROLLBACK"
    return
  fi
  local id
  id="$(date +%Y%m%dT%H%M%S)-$$"
  BACKUP="$STATE/backups/$id"
  MANIFEST="$BACKUP/manifest"
  if ((DRY)); then
    log 'Dry run: no packages, files, services, EFI or bootloader changed'
    log "Would back up config to $BACKUP"
    fetch_upstream
    install_dependencies
    log 'Would install end-4 config plus NEO//TOKYO Lua overlay'
    return
  fi
  mkdir -p "$BACKUP" "$CACHE" "$STATE/logs"
  exec > >(tee -a "$STATE/logs/$id.log") 2>&1
  log "Starting $VERSION; run ID $id"
  fetch_upstream
  install_dependencies
  check_hyprland
  BACKUP_ID=$id
  : >"$MANIFEST"
  INSTALL_STARTED=1
  INSTALL_COMMITTED=0
  trap rollback_on_error EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  install_configs
  INSTALL_COMMITTED=1
  trap - EXIT INT TERM
  log "Installed. Backup ID: $id"
  log 'Log out and select Hyprland. Review docs/RECOVERY.md before reboot.'
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
