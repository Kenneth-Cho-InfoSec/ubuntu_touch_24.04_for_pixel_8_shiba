#!/bin/bash
exec > >(tee -a ~/ut-stageD2.log) 2>&1
set -x
cd ~/ut-shiba-port
./scripts/package-halium-system.sh "file:///home/kenneth/system.img.zip" "$HOME/ut-shiba-port/ota/halium_halium_arm64-16.tar.xz" "$HOME/ut-shiba-port/workdir/halium-system2"
echo PKG2_EXIT=$?
ls -lh ota/
# merge libhybris update overlay into the halium tar staging and retar
rm -rf /tmp/halium-merge && mkdir -p /tmp/halium-merge
tar -xJf ota/halium_halium_arm64-16.tar.xz -C /tmp/halium-merge
tar -xJf ~/android/halium-gsi/out/libhybris-update/libhybris-16-update.tar.xz -C /tmp/halium-merge
tar -C /tmp/halium-merge --owner=root --group=root -cJf ota-fake/halium_halium_arm64.tar.xz system/
ls -lh ota-fake/halium_halium_arm64.tar.xz
rm -f out-fake/rootfs.img out-fake/system.img
sudo ./build/system-image-from-ota.sh "$HOME/ut-shiba-port/ota-fake/ubuntu_command" "$HOME/ut-shiba-port/out-fake"
echo SYSIMG2_EXIT=$?
ls -lh out-fake/
echo STAGED2_DONE
