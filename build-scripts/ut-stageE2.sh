#!/bin/bash
exec > >(tee -a ~/ut-stageE2.log) 2>&1
set -x
cd ~/ut-shiba-port
echo "=== rootfs usage ==="
sudo dumpe2fs -h out-fake/rootfs.img 2>/dev/null | grep -iE "block count|free blocks|block size"
sudo tune2fs -l out-fake/rootfs.img 2>/dev/null | grep -iE "block count|free blocks" || true
echo "=== shrink rootfs to 4500M ==="
sudo e2fsck -f -y out-fake/rootfs.img || true
sudo resize2fs out-fake/rootfs.img 4500M || sudo resize2fs out-fake/rootfs.img 4700M
sudo truncate -s 4500M out-fake/rootfs.img || sudo truncate -s 4700M out-fake/rootfs.img
sudo e2fsck -f -y out-fake/rootfs.img || true
ls -lh out-fake/rootfs.img
FSBYTES=$(stat -c %s out-fake/rootfs.img); echo FS_BYTES=$FSBYTES
echo "=== lpmake retry with resized system ==="
LPM=$HOME/android/halium-gsi/out/host/linux-x86/bin/lpmake
W=~/super-work
$LPM \
  --metadata-size 65536 --metadata-slots 3 --super-name super --virtual-ab \
  --device "super:8531214336" \
  --group "google_dynamic_partitions_a:8527020032" \
  --group "google_dynamic_partitions_b:8527020032" \
  --partition system_a:readonly:0:google_dynamic_partitions_a --image "system_a=$PWD/out-fake/rootfs.img" \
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
echo LPMAKE2_EXIT=$?
ls -lh ~/super.img
$HOME/android/halium-gsi/out/host/linux-x86/bin/lpdump ~/super.img 2>/dev/null | grep -E "Partition name|Size" | head -20
echo STAGEE2_DONE
