#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."
first=$(bash install.sh --dry-run | sed -E 's@backups/[0-9]{8}T[0-9]{6}-[0-9]+@backups/RUN_ID@')
second=$(bash install.sh --dry-run | sed -E 's@backups/[0-9]{8}T[0-9]{6}-[0-9]+@backups/RUN_ID@')
[[ $first == "$second" ]] || {
  echo 'dry-run plan changed on repeat' >&2
  exit 1
}
echo 'repeat dry-run passed'
