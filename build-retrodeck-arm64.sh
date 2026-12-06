#!/usr/bin/env bash

set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
LOG_DIR="$WORKSPACE_DIR/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/arm-build-$(date +%Y%m%d-%H%M%S).log"

exec > >(tee -a "$LOG_FILE") 2>&1

printf 'Build started: %s\n' "$(date --iso-8601=seconds)"
printf 'Working directory: %s\n' "$SCRIPT_DIR"
printf 'Log file: %s\n' "$LOG_FILE"

# Keep Flatpak remotes and installed SDKs in the writable workspace directory.
export FLATPAK_USER_DIR="${FLATPAK_USER_DIR:-$WORKSPACE_DIR/.flatpak-user}"
export FLATPAK_BUILDER_STATE_DIR="${FLATPAK_BUILDER_STATE_DIR:-$WORKSPACE_DIR/.flatpak-builder-state}"
mkdir -p "$FLATPAK_USER_DIR" "$FLATPAK_BUILDER_STATE_DIR"
printf 'Flatpak user directory: %s\n' "$FLATPAK_USER_DIR"
printf 'Flatpak Builder state directory: %s\n' "$FLATPAK_BUILDER_STATE_DIR"

flatpak --user remote-add --if-not-exists flathub \
  https://flathub.org/repo/flathub.flatpakrepo || {
  status=$?
  printf 'Failed to configure the Flathub user remote (exit %s).\n' "$status"
  printf 'See the log for details: %s\n' "$LOG_FILE"
  exit "$status"
}

cd "$SCRIPT_DIR" || {
  status=$?
  printf 'Failed to enter build directory (exit %s).\n' "$status"
  exit "$status"
}

flatpak-builder \
  --user \
  --state-dir="$FLATPAK_BUILDER_STATE_DIR/retrodeck" \
  --force-clean \
  --disable-rofiles-fuse \
  --jobs="4" \
  --arch=aarch64 \
  --default-branch=arm-0.11.0 \
  --install-deps-from=flathub \
  --repo=repo-arm64 \
  build-arm64 \
  net.retrodeck.retrodeck.arm64.yml

status=$?
printf 'Build finished: %s (exit %s)\n' "$(date --iso-8601=seconds)" "$status"
exit "$status"
