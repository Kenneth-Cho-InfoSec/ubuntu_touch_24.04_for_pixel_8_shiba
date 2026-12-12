#!/bin/bash
exec > >(tee -a ~/ut-stageB2.log) 2>&1
set -x
cd ~/android/halium-gsi
set +u
source build/envsetup.sh
breakfast shiba
set -u
echo "BUILD_START $(date -u) TARGET=$TARGET_PRODUCT"
mka vendorimage systemextimage productimage -j28
echo "VENDOR_EXIT=$? $(date -u)"
ls -lh out/target/product/shiba/vendor.img out/target/product/shiba/system_ext.img out/target/product/shiba/product.img 2>&1
echo STAGEB2_DONE
