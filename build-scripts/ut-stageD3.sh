#!/bin/bash
exec > >(tee -a ~/ut-stageD3.log) 2>&1
set -x
df -h / /tmp
cd ~/ut-shiba-port
sed -i 's/deviceinfo_system_partition_size="3500M"/deviceinfo_system_partition_size="5500M"/' deviceinfo
grep system_partition_size deviceinfo
rm -rf /tmp/halium-merge /tmp/system-image ota-fake/rootfs
rm -f out-fake/rootfs.img
sudo ./build/system-image-from-ota.sh "$HOME/ut-shiba-port/ota-fake/ubuntu_command" "$HOME/ut-shiba-port/out-fake"
echo SYSIMG3_EXIT=$?
ls -lh out-fake/
tail -6 /tmp/system-image/system-image-upgrader.log
echo STAGED3_DONE
