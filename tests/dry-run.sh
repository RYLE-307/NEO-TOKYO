#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."
bash -n install.sh
before=$(find . -maxdepth 2 -type f | sort | sha256sum)
output=$(bash install.sh --dry-run)
after=$(find . -maxdepth 2 -type f | sort | sha256sum)
[[ $before == "$after" ]] || {
  echo 'dry-run modified source tree' >&2
  exit 1
}
grep -q 'Dry run' <<<"$output"
grep -q '21733c3ca7f4edc20faafedea844dc96002c6f7f' <<<"$output"
if grep -Eq '^\[dry-run\] (mkfs|grub-install|mount|efibootmgr|passwd)' <<<"$output"; then
  echo 'unexpected destructive command in dry-run' >&2
  exit 1
fi
echo 'dry-run passed'
