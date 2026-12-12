#!/bin/bash
exec > >(tee -a ~/ut-stageC.log) 2>&1
set -x
cd ~/ut-shiba-port
echo "=== kernel zip ==="
(cd ~/android/kernel/gs-6.1/out/shusky/dist && zip -qr ~/kernel-shiba.zip .)
ls -lh ~/kernel-shiba.zip
echo "=== adapt deviceinfo tegu -> shiba ==="
python3 - <<'PY'
import re
p="deviceinfo"; s=open(p).read()
s=s.replace('"Google Pixel 9a"','"Google Pixel 8"')
s=s.replace('deviceinfo_codename="tegu"','deviceinfo_codename="shiba"')
s=s.replace('google-tegu.dtb','google-shiba.dtb')
s=s.replace('deviceinfo_ubuntu_touch_release="24.04-1.x"','deviceinfo_ubuntu_touch_release="24.04-2.x"')
s=s.replace('deviceinfo_bootimg_os_patch_level="2026-03"','deviceinfo_bootimg_os_patch_level="2026-08"')
s=s.replace(' exynos_drm.dp_rate=2','')
open(p,"w").write(s)
print(open(p).read())
PY
echo "=== rename tegu->shiba in scripts and overlay filenames ==="
sed -i 's/tegu/shiba/g' scripts/prepare-device-tarball.sh scripts/build-super-image.sh scripts/assemble-final-image.sh
find overlay ramdisk-overlay vendor-ramdisk-overlay ramdisk-recovery-overlay -name "*tegu*" 2>/dev/null | while read f; do mv "$f" "$(echo $f | sed 's/tegu/shiba/g')"; echo renamed $f; done
grep -RIn "tegu" overlay ramdisk-overlay vendor-ramdisk-overlay deviceinfo bootconfig scripts/prepare-device-tarball.sh 2>/dev/null | head -20
echo "=== overlay libhybris update ==="
mkdir -p /tmp/libhybris-overlay && tar -xJf ~/android/halium-gsi/out/libhybris-update/libhybris-16-update.tar.xz -C /tmp/libhybris-overlay
cp -a /tmp/libhybris-overlay/system/usr overlay/system/ 2>/dev/null || true
ls overlay/system/usr/lib/aarch64-linux-gnu/libhybris* 2>/dev/null | head -5
echo "=== make recovery ramdisk download optional (patch prepare script) ==="
grep -n ramdisk-recovery scripts/prepare-device-tarball.sh
echo "=== RUN prepare-device-tarball ==="
./scripts/prepare-device-tarball.sh "file:///home/kenneth/kernel-shiba.zip" "$HOME/ut-shiba-port/out" "$HOME/ut-shiba-port/workdir/device-tarball"
echo "PREPARE_EXIT=$?"
ls -lh out/ 2>/dev/null | head -20
echo STAGEC_DONE
