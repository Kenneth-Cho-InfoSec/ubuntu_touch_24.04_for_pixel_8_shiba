#!/bin/bash
set -x
SRC=$HOME/android/halium-gsi
W=$SRC/out/libhybris-update
# strip C++ fixed-underlying-type enum syntax for C compilation
grep -rlE "enum [A-Za-z0-9_]+ : (u)?int(32|64)_t" $W/android-headers | while read f; do
  sed -i -E 's/enum ([A-Za-z0-9_]+) : (u)?int(32|64)_t/enum \1/g' "$f"
  echo patched $f
done
cd $W/build
make -j28 > ~/libhybris-make.log 2>&1
echo MAKE_EXIT=$?
tail -5 ~/libhybris-make.log
if [ -f Makefile ]; then
  make DESTDIR=$W/install install >> ~/libhybris-make.log 2>&1
  echo INSTALL_EXIT=$?
  mkdir -p $W/overlay/system
  cp -a $W/install/usr $W/overlay/system/
  tar -C $W/overlay --owner=root --group=root -cJf $W/libhybris-16-update.tar.xz system/
  ls -lh $W/libhybris-16-update.tar.xz
fi
echo FIXLIB_DONE
