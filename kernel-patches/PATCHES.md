# Kernel and Tree Edits for Pixel 8 (`shiba`)

## Upstream Sources (GPL / Attribution)

| Component | Repository | Branch |
|---|---|---|
| Kernel manifest (Lineage GS 6.1) | https://git.deusch.me/ubports/lineage-kernel-manifest-tegu.git | `main` |
| Kernel Halium patch stack | https://git.deusch.me/ubports/kernel-patches-tegu.git | `halium-tegu` |
| Android / GSI base (LineageOS 23.2) | https://github.com/LineageOS/android.git | `lineage-23.2` |
| Halium 16 hybris patches | https://git.deusch.me/ubports/hybris-patches.git | `halium-16.0` |
| libhybris | https://git.deusch.me/ubports/libhybris.git | `main` |
| Halium config (PulseAudio AIDL) | https://git.deusch.me/ubports/android_vendor_halium_config.git | `pulse-aidl` |
| Halium hardware (PulseAudio AIDL) | https://git.deusch.me/ubports/android_vendor_halium_hardware.git | `pulse-aidl` |
| Halium device tree | https://git.deusch.me/ubports/android_device_halium_halium.git | `halium-16.0` |
| SELinux stubs | https://git.deusch.me/ubports/android_external_selinux_stubs.git | `halium-16.0` |
| Droidmedia | https://git.deusch.me/ubports/droidmedia.git | `halium-16.0` |
| Stub netd | https://github.com/Halium/stub_netd | `halium-11.0` |
| LVM2 | https://github.com/Halium/lvm2 | `halium-13.0` |
| GPG | https://github.com/ubports/android_external_gpg | `halium-10.0` |

> **Note:** Before running `kernel-patches/apply-patches.sh` from the upstream
> `kernel-patches-tegu` stack, skip the `zumapro`-only patch
> `0003-google-zumapro-include-hci_vhci-module.patch`.

## Quick Apply (Pixel 8 / `shusky` / `zuma` Edits)

From the root of this repository:

```bash
./kernel-patches/apply.sh /path/to/android/kernel/gs-6.1
```

## Manual Changes Performed

1. **`private/devices/google/shusky/halium.config`:**
   Copied from `kernel-patches/halium.config` and wired into
   `google/shusky/BUILD.bazel` by changing
   `defconfig_fragments = ["shusky_defconfig"]` to
   `defconfig_fragments = ["shusky_defconfig", "halium.config"]`.
2. **`private/devices/google/zuma/constants.bzl`:**
   Added `"drivers/bluetooth/hci_vhci.ko"` to `ZUMA_MODULE_OUTS`
   (after the `softdog` line). Without this, `CONFIG_BT_HCIVHCI=m`
   fails the build with *"modules are built but not copied"*.
3. **Bazel job cap (OOM avoidance on 32-core / 128 GB build VM):**
   `echo "build --jobs=28" > ~/.bazelrc`, plus a 32 GB swapfile
   with `vm.swappiness=10` (see `build-scripts/ut-setup.sh`).

### GSI Tree Edit (LineageOS 23.2 Base)

4. **`hardware/lineage/compat/Android.bp`:**
   Remove the four duplicate `cc_prebuilt_library_shared` blocks for
   `libprotobuf-cpp-(full|lite)-(3.9.1|21.12)-vendorcompat`.
   Current upstream also defines them in
   `prebuilts/misc/protobuf_vendorcompat/Android.bp`, and Soong fails
   with *"already defined"*. Keep the `prebuilts` copies.

### libhybris Header Fix (Android 16 Headers, C Compilation)

5. In the extracted headers (`out/libhybris-update/android-headers`),
   strip fixed-underlying-type enum syntax before compiling as C:
   forms like `enum ADataSpace : int32_t {`,
   `typedef enum : uint32_t {` and
   `enum ShadowValues : uint16_t {` become plain `enum ... {`.
   See `build-scripts/fixlibhybris.sh` and
   `build-scripts/fixlibhybris2.sh`.

Everything else in the kernel comes from the `kernel-patches-tegu` stack
unchanged: AppArmor series in `aosp/` (including the binder `secctx` fix
in `0014-fixes.patch`), the Kleaf `defconfig_fragments` support and
flattened DLKM `etc/` copy in `build/kernel/`, the common `vendor_dlkm`
flatten enablement, the prebuilt GKI disable patch, and the Mali GPU
PID-namespace guard in `private/google-modules`.
