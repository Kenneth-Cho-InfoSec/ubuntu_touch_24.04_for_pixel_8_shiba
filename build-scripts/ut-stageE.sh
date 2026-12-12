#!/bin/bash
exec > >(tee -a ~/ut-stageE.log) 2>&1
set -x
export PATH=$HOME/bin:$PATH
echo "=== locate/build lpmake ==="
find ~/android/halium-gsi/out/host ~/android/halium-gsi/prebuilts -name lpmake -type f 2>/dev/null | head -3
if ! find ~/android/halium-gsi/out -name lpmake -type f 2>/dev/null | grep -q .; then
  cd ~/android/halium-gsi && set +u && source build/envsetup.sh && lunch lineage_halium_arm64-bp4a-userdebug && set -u && mka lpmake lpdump -j28
fi
LPM=$(find ~/android/halium-gsi/out -name lpmake -type f | head -1); echo LPM $LPM; $LPM --version 2>&1 | head -2 || true
LPD=$(find ~/android/halium-gsi/out -name lpdump -type f | head -1); echo LPD $LPD
echo "=== flatten images ==="
W=~/super-work; rm -rf $W; mkdir -p $W
flat() { if file "$1" | grep -qi "Android sparse"; then simg2img "$1" "$2"; else cp "$1" "$2"; fi; ls -lh "$2"; }
flat ~/ut-shiba-port/out-fake/system.img $W/system.flat.img
flat ~/android/kernel/gs-6.1/out/shusky/dist/system_dlkm.img $W/system_dlkm.flat.img
flat ~/android/kernel/gs-6.1/out/shusky/dist/vendor_dlkm.flatten.img $W/vendor_dlkm.flat.img
flat ~/android/halium-gsi/out/target/product/shiba/vendor.img $W/vendor.flat.img
flat ~/android/halium-gsi/out/target/product/shiba/system_ext.img $W/system_ext.flat.img
flat ~/android/halium-gsi/out/target/product/shiba/product.img $W/product.flat.img
echo "=== lpmake super (shiba layout) ==="
$LPM \
  --metadata-size 65536 --metadata-slots 3 --super-name super --virtual-ab \
  --device "super:8531214336" \
  --group "google_dynamic_partitions_a:8527020032" \
  --group "google_dynamic_partitions_b:8527020032" \
  --partition system_a:readonly:0:google_dynamic_partitions_a --image "system_a=$W/system.flat.img" \
  --partition system_ext_a:readonly:0:google_dynamic_partitions_a --image "system_ext_a=$W/system_ext.flat.img" \
  --partition product_a:readonly:0:google_dynamic_partitions_a --image "product_a=$W/product.flat.img" \
  --partition vendor_a:readonly:0:google_dynamic_partitions_a --image "vendor_a=$W/vendor.flat.img" \
  --partition vendor_dlkm_a:readonly:0:google_dynamic_partitions_a --image "vendor_dlkm_a=$W/vendor_dlkm.flat.img" \
  --partition system_dlkm_a:readonly:0:google_dynamic_partitions_a --image "system_dlkm_a=$W/system_dlkm.flat.img" \
  --partition system_b:readonly:0:google_dynamic_partitions_b \
  --partition system_ext_b:readonly:0:google_dynamic_partitions_b \
  --partition product_b:readonly:0:google_dynamic_partitions_b \
  --partition vendor_b:readonly:0:google_dynamic_partitions_b \
  --partition vendor_dlkm_b:readonly:0:google_dynamic_partitions_b \
  --partition system_dlkm_b:readonly:0:google_dynamic_partitions_b \
  --output ~/super.img --sparse
echo LPMAKE_EXIT=$?
ls -lh ~/super.img
[ -n "$LPD" ] && $LPD ~/super.img 2>/dev/null | head -30
echo "=== package flashable ==="
P=~/ut-shiba-flash; rm -rf $P; mkdir -p $P/port-source $P/logs
K=~/android/kernel/gs-6.1/out/shusky/dist
cp ~/ut-shiba-port/out-fake/boot.img ~/ut-shiba-port/out-fake/init_boot.img ~/ut-shiba-port/out-fake/vendor_boot.img $P/
cp $K/vendor_kernel_boot.img $K/dtbo.img $P/
cp ~/super.img $P/
cat > $P/flash-all.sh <<'EOS'
#!/bin/bash
set -e
cd "$(dirname "$0")"
fastboot flash boot boot.img
fastboot flash init_boot init_boot.img
fastboot flash vendor_boot vendor_boot.img
fastboot flash vendor_kernel_boot vendor_kernel_boot.img
fastboot flash dtbo dtbo.img
fastboot flash super super.img
fastboot erase userdata
fastboot reboot
EOS
chmod +x $P/flash-all.sh
cat > $P/README-PORT.md <<'EOF'
# Ubuntu Touch for Google Pixel 8 (shiba) - community port, WIP

First from-scratch build (Dec 2026), adapted from the Pixel 9a (tegu)
Halium 16 community port. **UNTESTED on hardware** - no physical
Pixel 8 was available during the build. Flash at your own risk;
bootloader must be unlocked and stock Android 16 (CP1A) firmware
flashed first (anti-rollback: do not downgrade below the bootloader
already on the device).

## Contents
- boot.img / init_boot.img / vendor_boot.img - Halium boot images (halium.config kernel, DTB embedded)
- vendor_kernel_boot.img / dtbo.img - from the GS 6.1 kernel build (AppArmor enabled)
- super.img - UT rootfs system (24.04-2.x android9plus, 5500M partition) +
  LineageOS 23.2 vendor/system_ext/product + kernel system_dlkm/vendor_dlkm.flatten
- flash-all.sh - fastboot flashing script (see below)
- port-source/ - ut-shiba-port source tree (deviceinfo, overlays, scripts)

## Flashing
Stock Android 16 first, unlock bootloader, then:
    ./flash-all.sh
(or unzip and run flash-all.sh in this directory)

## Known caveats
- No hardware validation: display/audio/camera/sensors/WiFi/cellular
  are adapted from tegu (zumapro) + Lineage shiba trees and WILL need
  on-device debugging.
- Vendor partitions are LineageOS 23.2 (Android 16) built locally.
- Recovery is the Halium unified ramdisk in vendor_boot (experimental).
EOF
cp ~/kernel-build-ut2.log ~/gsi-build2.log ~/ut-stageB2.log ~/ut-stageC.log ~/ut-stageD4.log $P/logs/ 2>/dev/null || true
cp ~/ut-stage*.log $P/logs/ 2>/dev/null || true
(cd ~/ut-shiba-port && tar -cJf $P/port-source/ut-shiba-port-source.tar.xz --exclude=.git --exclude=build --exclude=workdir --exclude=out --exclude=ota --exclude=ota-fake --exclude=out-fake --exclude=artifacts .)
cd $P && sha256sum boot.img init_boot.img vendor_boot.img vendor_kernel_boot.img dtbo.img super.img > SHA256SUMS && cat SHA256SUMS
cd ~ && rm -f ubuntu-touch-shiba-flashable.zip && (cd ut-shiba-flash && zip -r ~/ubuntu-touch-shiba-flashable.zip . >/dev/null)
ls -lh ~/ubuntu-touch-shiba-flashable.zip
sha256sum ~/ubuntu-touch-shiba-flashable.zip
unzip -l ~/ubuntu-touch-shiba-flashable.zip | head -25
echo STAGEE_DONE
