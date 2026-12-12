#!/bin/bash
exec > >(tee -a ~/ut-stageD4.log) 2>&1
set -x
cd ~/ut-shiba-port
grep system_partition_size deviceinfo
findmnt -rn -o TARGET | grep system-image || true
for m in $(findmnt -rn -o TARGET | grep system-image); do sudo umount -l "$m" 2>/dev/null; echo unmounted $m; done
sleep 2
sudo rm -rf /tmp/system-image
sudo rm -f out-fake/rootfs.img
df -h / | tail -1
sudo ./build/system-image-from-ota.sh "$HOME/ut-shiba-port/ota-fake/ubuntu_command" "$HOME/ut-shiba-port/out-fake"
echo SYSIMG4_EXIT=$?
ls -lh out-fake/
sudo tail -8 /tmp/system-image/system-image-upgrader.log 2>/dev/null || tail -8 /tmp/system-image/system-image-upgrader.log 2>/dev/null
echo STAGED4_DONE
