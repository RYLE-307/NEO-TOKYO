#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."
# Exercise the config transaction without packages, services, or a real HOME.
# shellcheck source=install.sh
source ./install.sh
temporary=$(mktemp -d)
trap 'rm -rf -- "$temporary"' EXIT
CONFIG="$temporary/config"
STATE="$temporary/state"
CACHE="$temporary/cache"
BACKUP_ID=20260101T000000-1
BACKUP="$STATE/backups/$BACKUP_ID"
MANIFEST="$BACKUP/manifest"
mkdir -p "$CONFIG" "$BACKUP" "$CACHE/end-4/dots/.config"
: >"$MANIFEST"
for rel in hypr quickshell kitty; do
  mkdir -p "$CONFIG/$rel" "$CACHE/end-4/dots/.config/$rel"
  printf 'original %s\n' "$rel" >"$CONFIG/$rel/original"
  printf 'upstream %s\n' "$rel" >"$CACHE/end-4/dots/.config/$rel/upstream"
done
mkdir -p "$CACHE/end-4/dots/.config/hypr/hyprland" "$CACHE/end-4/dots/.config/hypr/custom"
inject_failure=1
run() {
  if [[ $1 == rsync ]]; then
    cp -a -- "$3/." "$4/"
  elif [[ $inject_failure != 0 && $1 == install && $2 == -m && $4 == *hyprlock.conf ]]; then
    if [[ $inject_failure == term ]]; then
      kill -TERM "$BASHPID"
    else
      return 42
    fi
  else
    command "$@"
  fi
}
set +e
(
  set -e
  INSTALL_STARTED=1
  INSTALL_COMMITTED=0
  trap rollback_on_error EXIT
  install_configs
) >/dev/null 2>&1
result=$?
set -e
if ((result == 0)); then
  echo 'injected config failure unexpectedly succeeded' >&2
  exit 1
fi
for rel in hypr quickshell kitty; do
  [[ $(cat "$CONFIG/$rel/original") == "original $rel" ]]
  [[ ! -e $CONFIG/$rel/upstream ]]
done
[[ ! -e $CONFIG/neo-tokyo ]]
BACKUP_ID=20260101T000002-1
BACKUP="$STATE/backups/$BACKUP_ID"
MANIFEST="$BACKUP/manifest"
mkdir -p "$BACKUP"
: >"$MANIFEST"
inject_failure=term
set +e
(
  set -e
  INSTALL_STARTED=1
  INSTALL_COMMITTED=0
  trap rollback_on_error EXIT
  trap 'exit 143' TERM
  install_configs
  INSTALL_COMMITTED=1
) >/dev/null 2>&1
result=$?
set -e
[[ $result == 143 ]]
for rel in hypr quickshell kitty; do
  [[ $(cat "$CONFIG/$rel/original") == "original $rel" ]]
  [[ ! -e $CONFIG/$rel/upstream ]]
done
[[ ! -e $CONFIG/neo-tokyo ]]
BACKUP_ID=20260101T000001-1
BACKUP="$STATE/backups/$BACKUP_ID"
MANIFEST="$BACKUP/manifest"
mkdir -p "$BACKUP"
: >"$MANIFEST"
inject_failure=0
install_configs
[[ -f $CONFIG/neo-tokyo/bin/neoctl ]]
[[ -f $CONFIG/hypr/hyprland/keybinds.lua ]]
restore "$BACKUP_ID" >/dev/null
for rel in hypr quickshell kitty; do
  [[ $(cat "$CONFIG/$rel/original") == "original $rel" ]]
  [[ ! -e $CONFIG/$rel/upstream ]]
done
[[ ! -e $CONFIG/neo-tokyo ]]
echo 'config failure, TERM, install, and manual rollback passed'
