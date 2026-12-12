# Kernel and tree edits for shiba (on top of the tegu patch stack)

Base: `lineage-kernel-manifest-tegu` (Lineage GS 6.1 tree) plus the
`kernel-patches-tegu` stack on branch `halium-tegu`, applied with
its `apply-patches.sh` (skip the zumapro-only patch
`0003-google-zumapro-include-hci_vhci-module.patch`).

Manual edits that were needed for zuma/shusky:

1. `private/devices/google/shusky/halium.config` (in this folder):
   copy of the tegu fragment. Wire it into the build by changing
   `defconfig_fragments = ["shusky_defconfig"]` to
   `defconfig_fragments = ["shusky_defconfig", "halium.config"]`
   in `google/shusky/BUILD.bazel`.
2. `private/devices/google/zuma/constants.bzl`: add
   `"drivers/bluetooth/hci_vhci.ko"` to `ZUMA_MODULE_OUTS`
   (after the softdog line). Without this, `CONFIG_BT_HCIVHCI=m`
   fails the build with "modules are built but not copied".
3. Bazel job cap for OOM avoidance on the 32-core / 128 GB build
   VM: `echo "build --jobs=28" > ~/.bazelrc`, plus a 32 GB swapfile
   with `vm.swappiness=10` (see `build-scripts/ut-setup.sh`).

GSI tree edit (Lineage 23.2 base):

4. `hardware/lineage/compat/Android.bp`: remove the four duplicate
   `cc_prebuilt_library_shared` blocks for
   `libprotobuf-cpp-(full|lite)-(3.9.1|21.12)-vendorcompat`.
   Current upstream also defines them in
   `prebuilts/misc/protobuf_vendorcompat/Android.bp`, and soong
   fails with "already defined". Keep the prebuilts copies.

libhybris header fix (Android 16 headers, C compilation):

5. In the extracted headers (`out/libhybris-update/android-headers`),
   strip fixed-underlying-type enum syntax before compiling as C:
   forms like `enum ADataSpace : int32_t {`,
   `typedef enum : uint32_t {` and
   `enum ShadowValues : uint16_t {` become plain `enum ... {`.
   See `build-scripts/fixlibhybris.sh` and
   `build-scripts/fixlibhybris2.sh`.

Everything else in the kernel comes from the tegu patch stack
unchanged: AppArmor series in `aosp/` (including the binder
`secctx` fix in `0014-fixes.patch`), the kleaf
`defconfig_fragments` support and flattened DLKM `etc/` copy in
`build/kernel/`, the common vendor_dlkm flatten enablement, the
prebuilt GKI disable patch, and the Mali GPU PID-namespace guard
in `private/google-modules`.
