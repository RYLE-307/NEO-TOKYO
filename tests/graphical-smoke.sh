#!/usr/bin/env bash
set -Eeuo pipefail
runtime=$(mktemp -d)
chmod 0700 "$runtime"
export XDG_RUNTIME_DIR=$runtime
export WAYLAND_DISPLAY=wayland-neo-ci
export LIBGL_ALWAYS_SOFTWARE=1
export WLR_RENDERER_ALLOW_SOFTWARE=1
export AQ_NO_KMS_REQUIREMENT=1
weston_log="$runtime/weston.log"
hypr_log="$runtime/hyprland.log"
report_error() {
  trap - ERR
  printf '::error::%s\n' "$1"
  local file details
  for file in "$weston_log" "$hypr_log" "$runtime"/hypr/*/hyprland.log "$HOME"/.cache/hyprland/hyprlandCrashReport*.txt; do
    if [[ -s $file ]]; then
      details=$(tail -n 35 "$file" | tr '\r\n' '  ' | cut -c 1-3500)
      printf '::error::%s: %s\n' "$(basename "$file")" "$details"
    fi
  done
}
trap 'report_error "Smoke command failed at line $LINENO"' ERR
weston --backend=headless-backend.so --renderer=gl --socket="$WAYLAND_DISPLAY" >"$weston_log" 2>&1 &
weston_pid=$!
hypr_pid=
# Invoked by the EXIT trap.
# shellcheck disable=SC2329
cleanup() {
  [[ -z $hypr_pid ]] || kill "$hypr_pid" 2>/dev/null || true
  kill "$weston_pid" 2>/dev/null || true
  wait "$weston_pid" 2>/dev/null || true
  [[ -z $hypr_pid ]] || wait "$hypr_pid" 2>/dev/null || true
  rm -rf -- "$runtime"
}
trap cleanup EXIT
for _ in {1..30}; do
  [[ -S $runtime/$WAYLAND_DISPLAY ]] && break
  sleep 1
done
if [[ ! -S $runtime/$WAYLAND_DISPLAY ]]; then
  report_error 'Weston did not create its Wayland socket'
  exit 1
fi
dbus-run-session -- Hyprland >"$hypr_log" 2>&1 &
hypr_pid=$!
for _ in {1..45}; do
  if ! kill -0 "$hypr_pid" 2>/dev/null; then
    report_error 'Hyprland exited before the shell started'
    exit 1
  fi
  if qs -c neo-tokyo ipc call neo controls >/dev/null 2>&1; then
    hyprctl --instance 0 monitors -j >/dev/null
    echo 'Hyprland and NEO Quickshell IPC started'
    exit 0
  fi
  sleep 1
done
report_error 'NEO Quickshell IPC did not become ready'
exit 1
