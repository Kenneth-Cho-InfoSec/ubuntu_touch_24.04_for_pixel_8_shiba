#!/bin/bash
exec > >(tee -a ~/ut-stageD.log) 2>&1
set -x
cd ~/ut-shiba-port
echo "=== package halium system from our GSI ==="
head -30 scripts/package-halium-system.sh
mkdir -p ~/gsi-pkg ota ota-fake out-fake
cp -f ~/android/halium-gsi/out/target/product/halium_arm64/system.img ~/gsi-pkg/
(cd ~/gsi-pkg && zip -q ~/system.img.zip system.img)
./scripts/package-halium-system.sh "$HOME/system.img.zip" "$HOME/ut-shiba-port/ota/halium_halium_arm64-16.tar.xz" "$HOME/ut-shiba-port/workdir/halium-system"
echo PKG_HALIUM_EXIT=$?
ls -lh ota/
cp -f ota/halium_halium_arm64-16.tar.xz ota-fake/halium_halium_arm64.tar.xz
echo "=== prepare fake ota (downloads 24.04-2.x rootfs) ==="
./build/prepare-fake-ota.sh "$HOME/ut-shiba-port/out/device_shiba.tar.xz" "$HOME/ut-shiba-port/ota-fake"
echo PREPFAKE_EXIT=$?
ls -lh ota-fake/ | head -20
echo "=== system image from ota (needs sudo loop mounts) ==="
sudo ./build/system-image-from-ota.sh "$HOME/ut-shiba-port/ota-fake/ubuntu_command" "$HOME/ut-shiba-port/out-fake"
echo SYSIMG_EXIT=$?
ls -lh out-fake/
echo STAGED_DONE
