# Ubuntu Touch 24.04 for Google Pixel 8 (shiba)

Community port of Ubuntu Touch 24.04 (Noble, 24.04-2.x rootfs) to the
Google Pixel 8, codename `shiba`, using Halium 16 and a LineageOS 23.2
(Android 16) base.

**Hardware-verified on a physical Pixel 8 (`shiba`).** Boots cleanly into
Lomiri at **120 Hz** with factory punch-hole/rounded-corner cutouts,
deterministic `vddd` (`S2MPG14_LDO22`) display bring-up, `0` failed systemd
units, 161 loaded AppArmor profiles, Wi-Fi 6, Bluetooth, Audio (PulseAudio
AIDL), Rear Camera + flash, Haptics, NFC, Dual-SIM `ofono` modem, all 7
core sensors, ADB, and ARM64 KVM acceleration. See
[`HARDWARE_STATUS.md`](HARDWARE_STATUS.md) for the full empirically
verified hardware matrix, [`EDGE_CASE_TESTING.md`](EDGE_CASE_TESTING.md)
for all 20 edge-case stress tests and bring-up fixes, and
[`PERFORMANCE.md`](PERFORMANCE.md) for the 30-sprint 120 Hz performance
and anti-frame-drop optimization report, and
[`INSTALL.md`](INSTALL.md) for the verified from-scratch flashing guide.

## Screenshots

<p align="center">
  <img src="screenshots/01_lomiri_desktop.png" width="280" alt="Ubuntu Touch 24.04 Lomiri on Google Pixel 8 (shiba)" />
  &nbsp;&nbsp;
  <img src="screenshots/02_system_information.png" width="280" alt="Ubuntu Touch 24.04 System Information on Google Pixel 8 (shiba)" />
</p>

## Hardware Status Overview

| Working (Verified on Pixel 8) | Partial / Untested | Not Working (Halium 16 / GKI 6.1) |
|---|---|---|
| Display (60 Hz & 120 Hz, cutouts, sleep/wake, brightness) | Cellular (`ofono` `/slot1` & `/slot2` active; SIM calls/data untested) | Fingerprint (`biometryd` missing AIDL bridge) |
| GPU (Mali-G715 OpenGL ES 3.2 & Vulkan 1.4.305) | NFC (`/nfc0` enabled & powered; physical tag untested) | Hardware GPS (`gps::Provider` missing legacy hybris lib; network location works) |
| Touchscreen (`goodix_ts0`, GTI edge-gesture fix) | External USB-C DP (`usbdp-gbinder` active; monitor untested) | Standalone Torchlight (camera LWIS flash works; no `/sys/class/leds` torch) |
| Wi-Fi 6 (2.4/5 GHz, DNS, auto-connect), Bluetooth (`hci_vhci`) | Hardware video codecs (`gst-hybris` + C2 HALs present) | USB MTP (`mtp-server` expects `/dev/mtp_usb` removed in GKI 6.1; use ADB/SSH) |
| Audio (Speaker, Earpiece, Mic via PulseAudio AIDL), Haptics (`cs40l26`) | Camera video recording & front/rear switching | Double-tap to wake |
| Rear Camera photo + flash, All 7 Sensors (`sensorfwd`), Charging/RTC/NTP | Wireless charging, Wi-Fi Hotspot, Bluetooth audio | - |
| AppArmor (161 profiles, 67 enforce), KVM (`/dev/kvm`), Waydroid (Android 13 GAPPS/VANILLA via `sudo shiba-waydroid-setup`), ADB & USB SSH | - | - |

> **Latest release:**
> [v24.04-20261227-r2](https://github.com/Kenneth-Cho-InfoSec/ubuntu_touch_24.04_for_pixel_8_shiba/releases/tag/v24.04-20261227-r2)
> (clean-flash verified from scratch on a LineageOS-wiped Pixel 8) bakes all
> `master` overlay fixes directly into `super.img` and `init_boot.img`.
> Earlier pre-overlay releases (`v24.04-20261212`, `v24.04-20261227`) are superseded.

## What is in this build

| Component | Source |
|---|---|
| Ubuntu rootfs | Ubuntu Touch 24.04-2.x `android9plus` arm64 rootfs (UBports CI) |
| Halium GSI (`android-rootfs.img`) | Built from LineageOS 23.2 (Android 16) plus Halium 16 hybris patches, lunch `lineage_halium_arm64-bp4a-userdebug` |
| Kernel | GS 6.1 (Lineage kernel manifest, tegu patch stack adapted for zuma/shusky), AppArmor enabled, built with Bazel/Kleaf via `build_shusky.sh` |
| Vendor partitions | LineageOS 23.2 for shiba built locally: `vendor`, `system_ext`, `product` |
| Boot images | `boot.img`, `init_boot.img`, `vendor_boot.img` repacked with halium-generic-adaptation-build-tools; `vendor_kernel_boot.img` and `dtbo.img` from the kernel build |
| Super image | `super.img` assembled with `lpmake` using the stock shiba layout (super 8531214336 bytes, group 8527020032 bytes) |

Device-specific port files (deviceinfo, overlays, ramdisk overlays,
bootconfig, build scripts) live in this repository root and in
`build-scripts/`.

## Download and reassemble

The release zip is split into two parts. Download both parts, then
join them in order:

```bash
cat ubuntu-touch-shiba-flashable.zip.part-00 ubuntu-touch-shiba-flashable.zip.part-01 > ubuntu-touch-shiba-flashable.zip
sha256sum ubuntu-touch-shiba-flashable.zip
# expected: 5c7699d02a1bd504e5a6a7d95763707266290fa0af54a988af3a068b40dcf03b
unzip ubuntu-touch-shiba-flashable.zip
```

Inside the zip you will also find `SHA256SUMS` for the individual
images, `flash-all.sh`, the port source tarball (`port-source/`),
build logs (`logs/`), and `README-PORT.md` from the build.

## Flashing tutorial

You need: a Pixel 8 (`shiba`), a USB cable, `fastboot` on your
computer, and an unlocked bootloader.

1. Flash the latest stock **Android 16** factory image for shiba
   and boot it once. This build expects the Android 16 firmware
   and vendor generation.
2. Unlock the bootloader (this erases the phone):

   ```bash
   adb reboot bootloader
   fastboot flashing unlock
   ```

3. Unzip the flashable zip, enter the directory, and run:

   ```bash
   ./flash-all.sh
   ```

   This flashes, in order: `boot`, `init_boot`, `vendor_boot`,
   `vendor_kernel_boot`, `dtbo`, `super`, then erases `userdata`
   and reboots.

4. First boot can take several minutes. If it drops to a fastboot
   or recovery screen, see "Mistakes to avoid" below.

### Mistakes to avoid (flashing)

- **Do not downgrade Android.** Shiba units updated past the
  May 2025 monthly release have anti-rollback protection. Flashing
  an older Android build can hard-brick the device.
- **Do not mix images from different builds.** `boot`,
  `vendor_boot`, `vendor_kernel_boot`, `dtbo` and everything inside
  `super` must come from the same zip. A kernel module mismatch
  (for example a stock vendor_dlkm with this kernel) will fail at
  boot when modules refuse to load.
- **Do not skip the userdata erase.** The script erases userdata
  for a reason: a stock Android userdata partition stops Ubuntu
  Touch from booting cleanly on first start.
- **Do not flash `super.img` from a different device.** The super
  layout (8531214336 bytes) is specific to this device family.
- **Do not relock the bootloader** with this build installed.
- **Verify the joined zip checksum before flashing.** Reassemble
  the split parts on a filesystem, check the hash above, and only
  then unzip. A truncated part produces a corrupt `super.img`.

## Source layout

- `deviceinfo` - shiba device definition (kernel cmdline with
  AppArmor LSM order and `console=tty0`, boot image header v4,
  offsets, Halium 16, Ubuntu Touch 24.04-2.x).
- `overlay/`, `ramdisk-overlay/`, `vendor-ramdisk-overlay/`,
  `ramdisk-recovery-overlay/` - rootfs and ramdisk overlays adapted
  from the tegu port.
- `scripts/` - port scripts adapted from tegu:
  `prepare-device-tarball.sh` (boot images + device tarball),
  `package-halium-system.sh`, `assemble-final-image.sh`,
  `build-super-image.sh` (lpmake super assembly).
- `build-scripts/` - the exact stage scripts used on the build VM
  (kernel sync and patches, GSI sync and build, vendor image build,
  device tarball, fake OTA system image generation, super assembly,
  packaging). Stage letters match `ut-stageA` to `ut-stageF`.
- `kernel-patches/` - the shusky `halium.config` fragment, a one-command
  `apply.sh` helper, and `PATCHES.md` listing every upstream source repo
  and manual kernel/tree edit on top of the tegu patch stack.
- `LICENSE` - Arcturus Public License v1.0 (ArcPL-1.0) for port scripts, overlays, and docs
  (upstream Linux kernel/LineageOS/UBports components keep their licenses).
- `HARDWARE_STATUS.md` - empirically verified Pixel 8 hardware
  compatibility matrix across all subsystems.
- `EDGE_CASE_TESTING.md` - all 20 edge-case stress tests, root
  causes, and bring-up fixes verified across consecutive cold boots.
- `PERFORMANCE.md` - 30-sprint 120 Hz performance, anti-frame-drop,
  real-time display pipeline, stress, thermal soak, and idle ODPM power
  optimization report.

## Build mistakes we made (and how to avoid them)

- **Kernel `hci_vhci` module not copied.** The halium config sets
  `CONFIG_BT_HCIVHCI=m`, which builds `drivers/bluetooth/hci_vhci.ko`.
  Bazel then fails with "modules are built but not copied" unless
  the module is added to `module_outs` (for zuma:
  `ZUMA_MODULE_OUTS` in `google/zuma/constants.bzl`).
- **Shusky config fragment not wired.** Copying `halium.config`
  into `google/shusky/` does nothing until it is added to
  `defconfig_fragments` in `google/shusky/BUILD.bazel`.
- **Duplicate protobuf vendorcompat modules.** Lineage 23.2 moved
  these prebuilt modules to `prebuilts/misc/protobuf_vendorcompat`
  while copies remained in `hardware/lineage/compat/Android.bp`.
  Soong fails with "already defined". Remove the compat blocks.
- **LFS pointer instead of the real WebView APK.** Depth-1 syncs
  can leave `prebuilt/arm64/webview.apk` as a 134-byte LFS pointer
  file; signing then fails with "zip END header not found". Pull
  the LFS object (`git lfs pull` in that project, using its real
  git dir under `.repo/projects/`) and verify the sha256.
- **Missing `device/google/gs-common`.** Syncing only the obvious
  device trees misses transitive dependencies. The symptoms are
  missing modules such as `dump_modem` and
  `android.hardware.boot-service.default-pixel` in
  PRODUCT_PACKAGES. Let `breakfast` resolve dependencies or sync
  the full manifest.
- **Rootfs partition too small.** The tegu `deviceinfo` value of
  3500M fills up when the Halium GSI and libhybris overlay are
  applied ("No space left on device" inside the loop-mounted
  rootfs). We used 5500M to generate, then shrank the filesystem
  to 4500M so it fits the 8527020032-byte super group together
  with the Lineage vendor, product and system_ext partitions.
- **Stale loop mounts after a failed generation.** A failed
  `system-image-from-ota.sh` run leaves the rootfs loop-mounted.
  Unmount everything under `/tmp/system-image` and delete the
  stale temp dir before retrying, or every retry fails with
  "Device or resource busy".
- **`img2simg: command not found`.** Install
  `android-sdk-libsparse-utils` before generating the system
  image; the final sparse conversion needs it.
- **Local file passed where a URL is expected.**
  `package-halium-system.sh` downloads its first argument with
  curl. For a local file use a `file://` URL, not a plain path.
- **Android 16 headers use C++ enum syntax in C files.**
  Extracted headers contain forms like `enum X : int32_t {` and
  `typedef enum : uint32_t {`, which fail when compiled as C.
  Strip the fixed underlying type in the extracted headers (see
  `build-scripts/fixlibhybris2.sh`).
- **GitHub release asset limit is 2 GiB.** A 2.34 GB zip does not
  upload. Split with `split -b 1900m -d`, publish every part,
  and document the `cat` join order plus the whole-zip checksum.

## For maintainers: uploading a new build

1. Build everything (see `build-scripts/`), assemble `super.img`,
   and create the flashable zip.
2. Record checksums: whole-zip sha256 plus the inner `SHA256SUMS`.
3. If the zip is over 2 GiB, split it:

   ```bash
   split -b 1900m -d ubuntu-touch-shiba-flashable.zip ubuntu-touch-shiba-flashable.zip.part-
   # produces .part-00, .part-01, ... (byte split, reassemble with cat in order)
   ```

4. Create the release with every part in one command:

   ```bash
   gh release create v<version>-<date> <part1> <part2> \
     --title "Ubuntu Touch <version> for Pixel 8 (shiba)" \
     --notes-file RELEASE_NOTES.md
   ```

5. Mistakes to avoid when uploading:
   - **Do not commit the zip to git.** Use release assets.
   - **Do not upload only the first split part.** Users cannot
     reassemble a partial zip, and the checksum will not match.
   - **Do not reuse a release tag** for a rebuilt zip.
   - **Do not forget the join instructions and checksum** in the
     release notes and README.

## Credits

- UBports community (Ubuntu Touch, Halium, halium-generic
  adaptation tools): https://ubports.com
- The Pixel 9a (tegu) Halium 16 port by Steffen Deusch, used as
  the template for this port: https://git.deusch.me/ubports/device-google-tegu
- LineageOS project (base OS, shiba device trees, kernel
  manifests): https://lineageos.org
- Droidian/Halium discussions on Halium 14/16 for Pixel devices,
  which informed the GSI-based approach.
