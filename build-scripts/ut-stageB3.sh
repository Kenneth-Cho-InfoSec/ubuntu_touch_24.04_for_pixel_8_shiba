#!/bin/bash
exec > >(tee -a ~/ut-stageB3.log) 2>&1
set -x
export PATH=$HOME/bin:$PATH
cd ~/android/halium-gsi
cat >> .repo/local_manifests/shiba.xml <<'XML'
XML
# insert gs-common project before closing manifest tag
python3 - <<'PY'
p=".repo/local_manifests/shiba.xml"
s=open(p).read()
if "gs-common" not in s:
    s=s.replace("</manifest>", '  <project path="device/google/gs-common" name="LineageOS/android_device_google_gs-common" remote="github" revision="lineage-23.2" />\n</manifest>')
    open(p,"w").write(s)
print(open(p).read())
PY
for i in 1 2 3; do repo sync -j28 -c --no-tags device/google/gs-common && break; echo "gs-common sync retry $i"; sleep 10; done
grep -RIn "dump_modem\|boot-service.default" device/google/gs-common/bootctrl/aidl/Android.bp device/google/gs-common/*/Android.bp 2>/dev/null | head -8
set +u
source build/envsetup.sh
breakfast shiba
set -u
echo "BUILD_START $(date -u)"
mka vendorimage systemextimage productimage -j28
echo "VENDOR_EXIT=$? $(date -u)"
ls -lh out/target/product/shiba/vendor.img out/target/product/shiba/system_ext.img out/target/product/shiba/product.img 2>&1
echo STAGEB3_DONE
