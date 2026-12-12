#!/bin/bash
exec > >(tee -a ~/ut-stageB.log) 2>&1
set -x
export PATH=$HOME/bin:$PATH
cd ~/android/halium-gsi
cat > .repo/local_manifests/shiba.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <project path="device/google/shiba" name="LineageOS/android_device_google_shiba" remote="github" revision="lineage-23.2" />
  <project path="device/google/shusky" name="LineageOS/android_device_google_shusky" remote="github" revision="lineage-23.2" />
  <project path="device/google/zuma" name="LineageOS/android_device_google_zuma" remote="github" revision="lineage-23.2" />
  <project path="device/google/shusky-kernels" name="LineageOS/android_device_google_shusky-kernels" remote="github" revision="lineage-23.2" />
</manifest>
XML
for i in 1 2 3; do repo sync -j28 -c --no-tags --optimized-fetch device/google/shiba device/google/shusky device/google/zuma device/google/shusky-kernels && break; echo "device sync retry $i"; sleep 10; done
if [ ! -d vendor/google/shiba ]; then
  git clone --depth 1 -b lineage-23.2 https://github.com/TheMuppets/proprietary_vendor_google_shiba.git vendor/google/shiba
  git -C vendor/google/shiba lfs pull || true
fi
echo "=== copy UT kernel dist into shusky-kernels/6.1 ==="
cp -a ~/android/kernel/gs-6.1/out/shusky/dist/. device/google/shusky-kernels/6.1/
ls device/google/shusky-kernels/6.1/*.ko | wc -l
grep -E "SUPER|DYNAMIC" device/google/zuma/BoardConfig-common.mk device/google/shusky/BoardConfigCommon.mk 2>/dev/null | head -20
echo "=== build vendor/system_ext/product images ==="
set +u
source build/envsetup.sh
lunch lineage_shiba-userdebug
set -u
echo "BUILD_START $(date -u)"
mka vendorimage systemextimage productimage -j28
echo "VENDOR_EXIT=$? $(date -u)"
ls -lh out/target/product/shiba/vendor.img out/target/product/shiba/system_ext.img out/target/product/shiba/product.img 2>&1
echo STAGEB_DONE
