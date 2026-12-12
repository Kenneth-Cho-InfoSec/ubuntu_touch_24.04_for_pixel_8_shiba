#!/bin/bash
set -x
W=$HOME/android/halium-gsi/out/libhybris-update
grep -rlE "enum[[:space:]]+([A-Za-z0-9_]+[[:space:]]*)?:[[:space:]]*(u)?int(8|16|32|64)_t[[:space:]]*\{" $W/android-headers | while read f; do
  sed -i -E 's/enum([[:space:]]+[A-Za-z0-9_]+)?[[:space:]]*:[[:space:]]*(u)?int(8|16|32|64)_t[[:space:]]*\{/enum\1 {/g' "$f"
  echo patched $f
done
cd $W/build
make -j28 > ~/libhybris-make2.log 2>&1
echo MAKE_EXIT=$?
grep -n "error:" ~/libhybris-make2.log | head -8
if [ $MAKE_EXIT -eq 0 ]; then
  rm -rf $W/install $W/overlay
  make DESTDIR=$W/install install >> ~/libhybris-make2.log 2>&1
  echo INSTALL_EXIT=$?
  mkdir -p $W/overlay/system
  cp -a $W/install/usr $W/overlay/system/
  tar -C $W/overlay --owner=root --group=root -cJf $W/libhybris-16-update.tar.xz system/
  ls -lh $W/libhybis-16-update.tar.xz $W/libhybris-16-update.tar.xz 2>/dev/null
fi
echo FIX2_DONE
