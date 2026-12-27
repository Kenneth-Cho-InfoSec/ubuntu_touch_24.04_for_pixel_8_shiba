#!/usr/bin/env bash
# Apply Pixel 8 (shiba / shusky / zuma) Halium 16 kernel edits on top of the
# Lineage GS 6.1 kernel tree after applying the upstream kernel-patches-tegu stack.
#
# Usage:
#   ./kernel-patches/apply.sh /path/to/android/kernel/gs-6.1
set -euo pipefail

KERNEL_ROOT="${1:-.}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -d "$KERNEL_ROOT/private/devices/google" ]]; then
  echo "Error: expected Lineage GS 6.1 kernel root at '$KERNEL_ROOT' (missing private/devices/google)" >&2
  exit 1
fi

SHUSKY_DIR="$KERNEL_ROOT/private/devices/google/shusky"
ZUMA_CONSTANTS="$KERNEL_ROOT/private/devices/google/zuma/constants.bzl"

echo "[1/2] Installing shusky halium.config and wiring defconfig_fragments..."
cp "$SCRIPT_DIR/halium.config" "$SHUSKY_DIR/halium.config"
if grep -q 'defconfig_fragments = \["shusky_defconfig"\]' "$SHUSKY_DIR/BUILD.bazel"; then
  sed -i 's/defconfig_fragments = \["shusky_defconfig"\]/defconfig_fragments = ["shusky_defconfig", "halium.config"]/' "$SHUSKY_DIR/BUILD.bazel"
elif ! grep -q '"halium.config"' "$SHUSKY_DIR/BUILD.bazel"; then
  echo "Warning: could not auto-wire halium.config in $SHUSKY_DIR/BUILD.bazel; add it to defconfig_fragments manually." >&2
fi

echo "[2/2] Ensuring drivers/bluetooth/hci_vhci.ko is listed in ZUMA_MODULE_OUTS..."
if [[ -f "$ZUMA_CONSTANTS" ]] && ! grep -q 'drivers/bluetooth/hci_vhci.ko' "$ZUMA_CONSTANTS"; then
  sed -i '/drivers\/watchdog\/softdog.ko/a \    "drivers/bluetooth/hci_vhci.ko",' "$ZUMA_CONSTANTS"
fi

echo "Done. Pixel 8 (shiba) kernel edits applied cleanly."
