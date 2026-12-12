#!/bin/bash
# stop running stageB2 build tree (by patterns that don't match this script's own argv)
for p in $(pgrep -f "ckati.*lineage_shiba"); do kill $p 2>/dev/null; done
for p in $(pgrep -f "soong_ui.*lineage_shiba"); do kill $p 2>/dev/null; done
for p in $(pgrep -f "ninja.*lineage_shiba"); do kill $p 2>/dev/null; done
sleep 2
cd ~/android/halium-gsi
echo "--- manifest project ---"
grep -A3 -B1 chromium-webview .repo/manifest.xml | head -12
echo "--- git dirs ---"
find .repo/projects/external/chromium-webview -maxdepth 3 \( -name HEAD -o -name "*.git" \) 2>/dev/null | head
ls -la .repo/projects/external/chromium-webview/
ls -la external/chromium-webview/
cat external/chromium-webview/prebuilt/arm64/webview.apk
