# Hardware Support Matrix - Google Pixel 8 (`shiba`)

Empirically verified on physical Google Pixel 8 (`shiba`) hardware running Ubuntu Touch 24.04-2.x (Noble, Halium 16, LineageOS 23.2 Android 16 base, GS 6.1 kernel `6.1.145-android14-11`).

Legend: **✅ Working** · **⚠️ Partial / Caveat** · **❌ Not Working** · **❓ Untested**

---

## Display & Graphics

| Feature | Status | Verification / Notes |
| --- | --- | --- |
| Boot into Lomiri UI | ✅ Working | `lomiri-system-compositor` + `lomiri --mode=full-greeter` + HWC3 (`android.hardware.composer.hwc3-service.pixel`) |
| 60 Hz & 120 Hz refresh rates | ✅ Working | `1080x2400@60` and `1080x2400@120` both verified (`frame_done=122/s`, `te=122/s`, `recovery=0`, `REFRESH_120FPS` hint). Persisted to 120 Hz via `vendor.display.preferred_mode=1080x2400@120` in `prop.halium`. |
| Deterministic `vddd` (`S2MPG14_LDO22`) power rail | ✅ Working | Fixed boot-time probe race via `ramdisk-overlay/etc/modprobe.d/99-shiba-panel-defer.conf` + `S2MPG14_LDO22` wait in `ramdisk-overlay/scripts/halium` (verified across 3/3 consecutive cold boots >38s uptime). |
| Sleep / Wake (power button) | ✅ Working | Hardware `KEY_POWER` toggles panel `Off (LDO22=disabled)` ↔ `On: 1080x2400@120 (LDO22=enabled, power_mode=0x1c, recovery=0)`. |
| Manual brightness | ✅ Working | `/sys/class/backlight/panel0-backlight/brightness` (`0..3827`), verified sweep (`400 → 2600 → 1531`) matches `actual_brightness`. |
| Punch-hole cutout & rounded corners | ✅ Working | Factory Pixel 8 geometry (`CollapsedPanelHeight: 132`, left/center/right `DisplayCutouts*`) configured in `shiba.yaml`; Lomiri loads `Panel/WithCutouts`. |
| OpenGL ES 3.2 (`Mali-G715`) | ✅ Working | ARM Mali-G715 `OpenGL ES 3.2 v1.r54p1`, rendered via `libhybris-common.so.1` TLS preload. |
| Vulkan 1.4 (`Mali-G715`) | ✅ Working | `vkCreateInstance` + `vkEnumeratePhysicalDevices` verified: `Mali-G715`, Vulkan API `1.4.305` (requires `LD_PRELOAD=/lib/aarch64-linux-gnu/libhybris-common.so.1`). |
| Hardware video decode / codecs | ⚠️ Partial | `libgsthybris.so`, `libgsthybrissink.so`, `libgstv4l2codecs.so`, and Android Codec2 HALs running; full end-to-end playback in Morph/Media Player needs further tuning. |
| External DisplayPort over USB-C | ❓ Untested (HAL ready) | `usbdp-gbinder.service` running (`setCallback status=0`, `queryPortStatus status=0`); physical USB-C DP monitor not yet attached. |

---

## Input & Actors

| Feature | Status | Verification / Notes |
| --- | --- | --- |
| Touchscreen (`goodix_ts0`) | ✅ Working | `/dev/input/event4`; `device-hacks` disables GTI co-processor `offload_enabled` and `v4l2_enabled` so Lomiri edge gestures work cleanly. |
| Hardware buttons (Power / Volume) | ✅ Working | `gpio_keys` (`/dev/input/event0`). |
| Vibration / Haptics (`cs40l26`) | ✅ Working | `hfd-service` connected to `android.hardware.vibrator.IVibrator/default` (AIDL); `com.lomiri.hfd.Vibrator.vibrate` verified. |
| Notification LED | N/A | Pixel 8 has no hardware status LED (`HFD_LEDS_IMPL=dummy`). |
| Standalone Torchlight | ❌ Not Working | Pixel 8 flash uses camera LWIS (`lwis-flash-lm3644`), not `/sys/class/leds/`. Camera flash works; standalone quick-toggle torch does not. |
| Double-tap to wake | ❌ Not Working | Not wired to Lomiri/repowerd. |

---

## Audio

| Feature | Status | Verification / Notes |
| --- | --- | --- |
| Loudspeaker (`output-speaker`) | ✅ Working | PulseAudio `module-droid-card-aidl` (`sink.primary-playback`, 48 kHz) verified with `paplay`. |
| Earpiece (`output-earpiece`) | ✅ Working | Verified port switch (`pactl set-sink-port`) + playback. |
| Microphone (`input-builtin_mic`) | ✅ Working | `parecord` captured 48 kHz live non-silent PCM (`174,720` bytes, `peak=95`). |
| Volume control & stability | ✅ Working | `vendor.audio-hal-aidl` RSS delta `+4 kB` across 15 consecutive playback cycles (no leak observed). |
| Bluetooth audio (A2DP / SCO) | ❓ Untested | PulseAudio ports (`output-a2dp`, `output-bluetooth_sco`) and Android Bluetooth Audio HAL present; physical headset not paired yet. |

---

## Camera

| Feature | Status | Verification / Notes |
| --- | --- | --- |
| Rear camera photo + flash | ✅ Working | Captured crisp 495 KB JPEG with flash via `camera.ubports` (`vendor.camera-provider-2-7-google`). |
| Camera enumeration | ✅ Working | 2 logical cameras (rear + front) + physical sub-cameras enumerated cleanly. |
| Video recording & front/rear switch | ❓ Untested | Needs manual interactive test in Camera app (note: `tegu` reported missing audio on video recording). |

---

## Connectivity & Networking

| Feature | Status | Verification / Notes |
| --- | --- | --- |
| Wi-Fi (2.4 GHz & 5 GHz / Wi-Fi 6) | ✅ Working | Verified `5540 MHz`, `1200.5 MBit/s` TX / `1134.0 MBit/s` RX, DNS + internet, radio off/on toggle recovery (10s), and cold-boot auto-connect. `aware_nmi0` kept `unmanaged` to prevent kernel panic. Note: wrong PSK loops silently on DHCP due to `bcmdhd` 4-way offload. |
| Wi-Fi Hotspot (AP mode) | ❓ Untested (Driver ready) | `iw phy0 info` advertises `AP` and `P2P-GO` modes; live hotspot tethering untested. |
| Bluetooth (`hci_vhci` + `bcmbtlinux`) | ✅ Working | `bluebinder.service` + `bluetooth.service` active on cold boot (`hci0`, `94:45:60:4E:0C:E2`, `0` errors); BLE/classic discovery found 4 nearby devices. |
| NFC (`ST21NFC` + `nfcd`) | ⚠️ HAL & Daemon Active | `/dev/st21nfc`, `vendor.st_nfc_hal_service`, and `nfcd` active; `/nfc0` reports `enabled=true, powered=true, modes=15`. Physical tag tap untested. |
| Cellular / Modem (`ofono` + Exynos `g5300i`) | ⚠️ Modem Active (SIM untested) | Restoring `libgbinder.so.1.1.52` brought up both `/slot1` and `/slot2` (`g5300i-251202-260127-B-14784800`, `VoiceCallManager` + `SimManager`). No physical SIM inserted yet, so calls/SMS/LTE data remain untested. |

---

## Sensors

All 7 core sensors verified **live** via `sensorfwd` (`requestSensor` + `start()`):

| Sensor | Status | Live Reading Verified |
| --- | --- | --- |
| Ambient Light (`alssensor`) | ✅ Working | `28 lux` |
| Proximity (`STM VL53L1` / `proximitysensor`) | ✅ Working | `5` (far) |
| Accelerometer (`accelerometersensor`) | ✅ Working | `(-3.94, 6.56, 996.68)` mG |
| Gyroscope (`gyroscopesensor`) | ✅ Working | `(6.76, -10.69, -5.65)` |
| Magnetometer (`magnetometersensor`) | ✅ Working | `(34577, -89640, -37195)` |
| Orientation / Auto-rotation (`orientationsensor`) | ✅ Working | `6` (live rotation events) |
| Barometer (`pressuresensor`) | ✅ Working | `101040 Pa` (`1010.4 hPa`) |

---

## Power, Battery & Thermal

| Feature | Status | Verification / Notes |
| --- | --- | --- |
| Wired USB-C charging & telemetry | ✅ Working | `upower` reports `100%`, `18.1 Wh`, `4.38 V`, `22.4 °C`; `google_battery` + `maxfg` active. |
| Wireless charging | ❓ Untested (Driver ready) | `wireless` power supply (`cap=97`) and `wireless_charger_AIDL` running; Qi pad untested. |
| Idle power consumption (120 Hz screen on) | ✅ Measured | `576.3 mW` total across `s2mpg14` (`468.3 mW`) + `s2mpg15` (`108.0 mW`) ODPM hardware power meters. |
| Sustained thermal load | ✅ Working | 4-core CPU burn at 120 Hz: `27 °C → 52 °C`, `0` decon underruns/CRC/ECC/IDMA errors, `recovery=0`. |
| RTC & NTP time sync | ✅ Working | `rtc0` + `systemd-timesyncd` active, `System clock synchronized: yes`. |
| Shutdown & Cold Reboot | ✅ Working | Verified 3/3 consecutive clean cold reboots with `0` failed systemd units. |

---

## USB, Security, Location & Virtualization

| Feature | Status | Verification / Notes |
| --- | --- | --- |
| USB ADB (`adbd`, `1209:0003`) | ✅ Working | Works automatically when Developer Mode is enabled (`adb shell`, `adb pull`, `adb forward`). |
| USB RNDIS SSH (`10.15.19.82`, `1209:0004`) | ✅ Working | Network over USB active from boot. |
| USB MTP (`mtp-server`) | ❌ Not Working | UT's `mtp-server` opens legacy `/dev/mtp_usb`, which GKI 6.1 removed in favor of FunctionFS (`ffs.mtp`). Use `adb` or `scp`/`sftp` instead. |
| AppArmor confinement | ✅ Working | Fixed `apparmor.service` boot failure; **161 profiles loaded (67 enforce)**, active confinement verified on `media-hub-server`, `telepathy-ofono`, `mission-control-5`. |
| KVM hardware virtualization (`/dev/kvm`) | ✅ Working | Verified `KVM_GET_API_VERSION=12`, `KVM_CREATE_VM`, and `KVM_CREATE_VCPU` as unprivileged `phablet` user (`shiba-kvm-extrausers.service`). |
| Waydroid (Android 13 / LineageOS 20 GAPPS & VANILLA) | ✅ Working | Boots cleanly to `sys.boot_completed=1` on Lomiri Wayland (`wayland-0`, `1080×2268 @ 420dpi`) with networking/DNS, 64-bit audio, Google Play Store, and Lomiri app drawer shortcuts via isolated `anbox-binder`, pure 64-bit `waydroid_arm64_only` MAINLINE vendor, ANGLE + SwiftShader (`vulkan.pastel`), and `images.py` MAINLINE EGL fix. Initialize with `sudo shiba-waydroid-setup [--gapps\|--vanilla]`. |
| Location Services | ⚠️ Network Only | `lomiri-location-service` runs cleanly with `remote::Provider`. Hardware `gps::Provider` crashes because Halium 16 lacks legacy `libubuntu_application_api.so` (Android `android.hardware.gnss.IGnss/default` HAL is running). |
| Fingerprint (`biometryd`) | ❌ Not Working | Halium 16 lacks `libbiometry_fp_api.so` bridge for AIDL biometric HAL (`biometryd.service` masked to prevent boot crash loop). |
| Systemd boot cleanliness | ✅ Working | **`0` failed systemd units** on cold boot; Android `edgetpu_app_service` crash loop masked cleanly. |
