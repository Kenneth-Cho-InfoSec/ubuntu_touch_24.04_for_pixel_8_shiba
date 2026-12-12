#!/bin/bash
exec > >(tee -a ~/ut-stageF.log) 2>&1
set -x
P=~/ut-shiba-flash
cp -f ~/super.img $P/super.img
ls -lh $P/
cd $P && sha256sum boot.img init_boot.img vendor_boot.img vendor_kernel_boot.img dtbo.img super.img > SHA256SUMS && cat SHA256SUMS
cd ~ && rm -f ubuntu-touch-shiba-flashable.zip && (cd ut-shiba-flash && zip -r ~/ubuntu-touch-shiba-flashable.zip . | tail -3)
ls -lh ~/ubuntu-touch-shiba-flashable.zip
sha256sum ~/ubuntu-touch-shiba-flashable.zip | tee ~/ut-shiba-flashable.zip.sha256
unzip -l ~/ubuntu-touch-shiba-flashable.zip | tail -30
echo STAGEF_DONE
