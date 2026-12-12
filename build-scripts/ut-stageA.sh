#!/bin/bash
# Stage A: sync kernel tree (tegu manifest = Lineage GS 6.1) + apply
# Halium kernel patches, and sync the Halium GSI tree.
# Reconstructed from the original session script (lost with /tmp),
# with the https-remote fix folded in.
exec > >(tee -a ~/ut-stageA.log) 2>&1
set -x
export PATH=$HOME/bin:$PATH

echo "=== KERNEL SYNC (tegu manifest, Lineage GS 6.1) ==="
mkdir -p ~/.ssh && ssh-keyscan -H -p 222 git.deusch.me >> ~/.ssh/known_hosts 2>/dev/null || true
mkdir -p ~/android/kernel/gs-6.1 && cd ~/android/kernel/gs-6.1
if [ ! -d .repo ]; then
  repo init -u https://git.deusch.me/ubports/lineage-kernel-manifest-tegu.git -b main --no-clone-bundle
fi
# The tegu manifest defines an SSH remote for its own repos. Forgejo SSH
# needs a key even for public repos, so switch that remote to https.
sed -i 's|ssh://git@git.deusch.me:222/ubports|https://git.deusch.me/ubports|g' .repo/manifests/default.xml
for i in 1 2 3; do repo sync -j28 -c --no-tags --optimized-fetch --prune && break; echo "kernel sync retry $i"; sleep 10; done

echo "=== APPLY KERNEL PATCHES (skip zumapro-only 0003) ==="
if [ -f kernel-patches/apply-patches.sh ]; then
  mkdir -p ~/kernel-patches-skip
  mv kernel-patches/private/devices/0003-google-zumapro-include-hci_vhci-module.patch ~/kernel-patches-skip/ 2>/dev/null || true
  bash kernel-patches/apply-patches.sh || echo "APPLY_PATCHES_FAILED"
fi

echo "=== ADD SHUSKY halium.config (adapted from tegu, see kernel-patches/) ==="
cd ~/android/kernel/gs-6.1/private/devices
if [ -f google/tegu/halium.config ] && [ -f google/shusky/BUILD.bazel ]; then
  cp google/tegu/halium.config google/shusky/halium.config
  sed -i 's/defconfig_fragments = \["shusky_defconfig"\]/defconfig_fragments = ["shusky_defconfig", "halium.config"]/' google/shusky/BUILD.bazel
fi
# hci_vhci.ko is built (CONFIG_BT_HCIVHCI=m) but must be listed in module_outs
sed -i '/drivers\/watchdog\/softdog.ko/a \    "drivers/bluetooth/hci_vhci.ko",' google/zuma/constants.bzl
echo "build --jobs=28" > ~/.bazelrc

echo "=== GSI SYNC (Lineage 23.2 depth1 + halium local manifest) ==="
mkdir -p ~/android/halium-gsi && cd ~/android/halium-gsi
cat > /tmp/halium-https.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <remote name="fork" fetch="https://git.deusch.me/ubports" />
  <remote name="halium-gh" fetch="https://github.com" />
  <project path="hybris-patches" name="hybris-patches.git" remote="fork" revision="halium-16.0" />
  <project path="vendor/halium/libhybris" name="libhybris.git" remote="fork" revision="main" />
  <project path="vendor/halium/config" name="android_vendor_halium_config.git" remote="fork" revision="pulse-aidl" />
  <project path="vendor/halium/hardware" name="android_vendor_halium_hardware.git" remote="fork" revision="pulse-aidl" />
  <project path="vendor/halium/selinux_stubs" name="android_external_selinux_stubs.git" remote="fork" revision="halium-16.0" />
  <project path="device/halium/halium" name="android_device_halium_halium.git" remote="fork" revision="halium-16.0" />
  <project path="vendor/halium/droidmedia" name="droidmedia.git" remote="fork" revision="halium-16.0" />
  <project path="vendor/halium/stub_netd" name="Halium/stub_netd" remote="halium-gh" revision="halium-11.0" />
  <project path="external/lvm2" name="Halium/lvm2" remote="halium-gh" revision="halium-13.0" />
  <project path="external/gpg" name="ubports/android_external_gpg" remote="halium-gh" revision="halium-10.0" />
</manifest>
XML
if [ ! -d .repo ]; then repo init -u https://github.com/LineageOS/android.git -b lineage-23.2 --depth=1 --no-clone-bundle; fi
mkdir -p .repo/local_manifests && cp /tmp/halium-https.xml .repo/local_manifests/halium.xml
for i in 1 2 3; do repo sync -j28 -c --no-tags --optimized-fetch --prune --force-sync && break; echo "gsi sync retry $i"; sleep 10; done
echo STAGEA_ALL_DONE
