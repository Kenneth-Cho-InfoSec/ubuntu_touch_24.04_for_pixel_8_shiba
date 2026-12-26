# Edge-Case Testing & Bring-Up Fix Log (`shiba`)

This document records the 20 complex edge-case tests executed on physical Google Pixel 8 (`shiba`) hardware across iterative bring-up sprints, every bug uncovered, and the verified fixes committed to this repository.

---

## Test Summary (20 Edge Cases)

| # | Test Case | Initial Result | Final Result | Root Cause & Fix |
| --- | --- | --- | --- | --- |
| **1** | Rapid hardware sleep/wake cycles (`KEY_POWER`) at 120 Hz | ✅ Pass (after `vddd` bound) | ✅ **PASS** | `Off (LDO22=disabled)` ↔ `On: 1080x2400@120 (LDO22=enabled, pm=0x1c, rec=0)` across consecutive cycles. |
| **2** | Cold boot past 38s unused-regulator cleanup (`S2MPG14_LDO22` race) | ❌ Intermittent pitch-black screen at ~30s | ✅ **PASS** | `panel-google-bigsurf` probed concurrently via udev before `s2mpg14-regulator` registered `LDO22M`, dropping optional `vddd`. Fixed by blacklisting `panel-google-bigsurf` from udev (`ramdisk-overlay/etc/modprobe.d/99-shiba-panel-defer.conf`) and waiting for `S2MPG14_LDO22` in `ramdisk-overlay/scripts/halium`, repacked as single-stream gzip + AVB-footnoted `init_boot`. |
| **3** | Display punch-hole cutout & rounded corner layout | ❌ Indicators overlapped camera; clock clipped | ✅ **PASS** | Extracted Pixel 8 factory cutout geometry from `FrameworkResOverlayVendorShiba.apk` (`478.5..600.5, h=132`; corner curve `96.5 px`) into `shiba.yaml` (`CollapsedPanelHeight: 132`, `DisplayCutouts*`, `PrettyName: "Google Pixel 8"`). Lomiri now loads `Panel/WithCutouts`. |
| **4** | Wi-Fi radio off/on toggle, reconnect, DNS & `aware_nmi0` panic guard | ⚠️ Wrong-PW silent DHCP loop | ✅ **PASS** | Radio toggle recovered in 10s (`192.168.0.115/24`, 5 GHz `1200 MBit/s`, 0% loss to `ubports.com`), `aware_nmi0` stayed `unmanaged`. Documented `bcmdhd` 4-way offload wrong-PSK UX quirk. |
| **5** | Audio playback (`paplay`) & live microphone capture (`parecord`) | ✅ Pass | ✅ **PASS** | 48 kHz stereo playback + live non-silent mic capture (`174,720 B`, `peak=95`) through `module-droid-card-aidl`. |
| **6** | Multi-sensor, battery/UPower & Android AIDL HAL readiness | ✅ Pass | ✅ **PASS** | `sensorfwd`, `upower` (`100%`, `18.1 Wh`, `4.38 V`, `22.4 °C`), and all core Android AIDL HALs active. |
| **7** | Camera photo + flash & Android LXC crash-loop audit | ❌ `edgetpu_app_service` SIGABRT every 5s | ✅ **PASS** | Rear camera + flash captured crisp 495 KB JPEG; masked `vendor.google.edgetpu_app_service@1.0-service.rc` with `/dev/null` bind-mount in `fixup-overlay-shiba` (0 looping crashes). |
| **8** | Bluetooth (`hci_vhci`) discovery & Cellular modem (`ofono` / RIL) | ❌ `ofono` modems empty (`[]`) | ✅ **PASS** | Bluetooth discovered 4 nearby devices (`0` errors). Deleted stale `libgbinder.so.1.1.45` overlay so UT 24.04's `libgbinder.so.1.1.52` loads (`gbinder_writer_finish_parcelable`); both `/slot1` and `/slot2` (`g5300i` baseband) immediately came online. |
| **9** | Security (`AppArmor`), Location, KVM, Storage & Systemd health | ❌ 5 failed systemd units | ✅ **PASS (`0` failed)** | Fixed `apparmor.service` (`z-10-ignore-wipe-rc.conf` → **161 profiles loaded, 67 enforce**); fixed `lomiri-location-service` (`z-20-shiba-remote-only.conf`); masked `console-setup`, `biometryd`, and `systemd-backlight@`. |
| **10** | USB gadget (`usb-moded` / ADB / RNDIS / MTP) & LXC stability | ⚠️ MTP unsupported on GKI 6.1 | ⚠️ **PARTIAL** | ADB (`1209:0003`) & RNDIS (`1209:0004`) pass; UT's `mtp-server` requires legacy `/dev/mtp_usb` absent in GKI 6.1. |
| **11** | Sustained 4-core CPU + 120 Hz display stress (decon/thermal) | ✅ Pass | ✅ **PASS** | `27 °C → 52 °C`, `0` decon underruns/CRC/ECC/IDMA errors, `recovery=0`. |
| **12** | Consecutive cold-boot determinism stress (3/3 cold boots >38s) | — | ✅ **PASS (3/3)** | Every boot logged `S2MPG14_LDO22 wait done (000ms)` → `panel vddd found`, `1080x2400@120`, `rec=0`, `0` failed units, `161` AppArmor profiles, `2` ofono modems, Wi-Fi auto-connected, `Panel/WithCutouts`. |
| **13** | Haptics (`cs40l26` / `hfd-service`) & Torchlight (`lwis-flash-lm3644`) | ✅ Haptics / ❌ Torch | ⚠️ **PARTIAL** | `com.lomiri.hfd.Vibrator.vibrate` succeeds via AIDL `IVibrator/default`; standalone sysfs torch unavailable (camera LWIS flash only). |
| **14** | NFC (`ST21NFC` / `nfcd`) daemon & adapter state | ✅ Pass | ✅ **PASS** | `/nfc0` registered with `enabled=true`, `powered=true`, `modes=15`. |
| **15** | Live active sensor reads (`sensorfwd` `requestSensor` + `start()`) & brightness sweep | ✅ Pass | ✅ **PASS** | ALS (`28 lux`), Proximity (`5`), Accel (`-3.94, 6.56, 996.68`), Gyro (`6.76, -10.69, -5.65`), Magnetometer (`34577, -89640, -37195`), Orientation (`6`), Barometer (`101040 Pa`); manual brightness `400 → 2600 → 1531` exact match. |
| **16** | Vulkan GPU enumeration (`libvulkan1-hybris`) & GStreamer codecs | ✅ Pass | ✅ **PASS** | `vkCreateInstance` + `vkEnumeratePhysicalDevices` verified `Mali-G715`, Vulkan `1.4.305` (with `LD_PRELOAD=/lib/aarch64-linux-gnu/libhybris-common.so.1`). |
| **17** | PulseAudio AIDL port-switching (`speaker` ↔ `earpiece`) & RSS leak stress (15x plays) | ✅ Pass | ✅ **PASS** | Port switching succeeded cleanly; `vendor.audio-hal-aidl` RSS delta `+4 kB` across 15 consecutive plays (no leak). |
| **18** | Real AppArmor process confinement, `ofono` `SimManager` & Bluetooth controller | ✅ Pass | ✅ **PASS** | `media-hub-server`, `mediascanner-service-2.0`, `telepathy-ofono`, `mission-control-5` running in `(enforce)` mode; `SimManager` responds (`Present: false`); `bluetoothd` powered on at boot. |
| **19** | Hardware ODPM power rail measurement (`s2mpg14` + `s2mpg15`) at idle 120 Hz | ✅ Pass | ✅ **PASS** | `576.3 mW` total (`s2mpg14=468.3 mW`, `s2mpg15=108.0 mW`) at idle 120 Hz screen-on. |
| **20** | Real ARM64 KVM VM/vCPU creation as unprivileged `phablet` + overlay `tegu` audit | ✅ Pass (5 stale comments) | ✅ **PASS** | `KVM_GET_API_VERSION=12`, `KVM_CREATE_VM`, `KVM_CREATE_VCPU` succeeded as `phablet`; cleaned all remaining `tegu`/`Pixel 9a` strings in `usbdp-gbinder.service`, `device-hacks`, `ofono/binder.d/shiba.conf`, `pulse/touch.pa`, and `bluebinder.service.d/shiba-wait.conf`. |

---

## Critical Boot & Build Bugs Fixed During Bring-Up

1. **Truncated `system_a` (`ut-stageE2.sh`):** `resize2fs` fell back to `4700M`, then `truncate -s 4500M` unconditionally chopped 200 MiB off `rootfs.img`, causing `EXT4-fs: bad geometry (1203200 > 1152000 blocks)` in initrd. Fixed by truncating to exact `Block count * Block size` from `dumpe2fs`.
2. **Stale `tegu` service/overlay references:** Fixed 5 critical `tegu` → `shiba` paths/props (`fixup-overlay-shiba.service`, `shiba-kvm-extrausers.service`, `shiba.yaml`, `product/etc/build.prop`, `prop.halium`) plus 5 secondary comments/descriptions.
3. **Android 16 LXC mount propagation & permissions (`fixup-overlay-shiba`):**
   - Added `mount --make-rprivate /var/lib/lxc/android/rootfs` before `umount -l` so unmounting never propagates back into `/android` and wipes `/android/apex` or `/android/vendor`.
   - Mounted writable `tmpfs` on `/android/{mnt,linkerconfig,bootstrap-apex,metadata}` to satisfy Android 16 `SetupMountNamespaces()`.
   - Mounted `product` and `system_ext` *after* `/android/system` overlayfs.
   - Added `chmod -R go-w` on init `.rc` directories so Android `init` does not skip `0664` overlaid `.rc` files as insecure.
4. **Boot-time `vddd` (`S2MPG14_LDO22`) display probe race (`ramdisk-overlay/`):** Deterministic panel defer + `S2MPG14_LDO22` wait eliminates intermittent ~30s black screen (`exynos-decon[0]: framestart timeout`). Note: Pixel 8 `abl` requires an AVB hash footer (`avbtool add_hash_footer --partition_size 8388608`) on repacked `init_boot.img`.
5. **Broken cellular (`ofono`) from stale `libgbinder` overlay:** Removed `libgbinder.so.1.1.45` override so Ubuntu Touch 24.04's `1.1.52` is used.
