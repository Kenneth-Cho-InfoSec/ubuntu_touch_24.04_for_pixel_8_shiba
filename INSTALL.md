# Installation Guide: Ubuntu Touch 24.04 for Google Pixel 8 (`shiba`)

This guide was verified end-to-end on a physical Google Pixel 8 (`shiba`) starting from a freshly wiped LineageOS installation using only the `v24.04-20261227-r2` GitHub release archive.

## Prerequisites

- **Device:** Google Pixel 8 (`shiba`) with an **unlocked bootloader**
- **Firmware baseline:** Stock **Android 16** (or compatible LineageOS 23/24) installed on the device
  - **Anti-rollback warning:** Do not downgrade Android below the bootloader version already on the device (e.g., `ripcurrent-16.4`). Downgrading can permanently brick the phone.
- **Host PC:** Linux/macOS/WSL with `fastboot`, `unzip`, `sha256sum`, and at least **12 GB of free disk space** in your working directory (do **not** extract into a small `/tmp` tmpfs; `super.img` is ~8.0 GB unpacked)
- **USB data cable**

## 1. Download and Reassemble the Release

Download both split parts from the [v24.04-20261227-r2 release](https://github.com/Kenneth-Cho-InfoSec/ubuntu_touch_24.04_for_pixel_8_shiba/releases/tag/v24.04-20261227-r2) into a folder with plenty of free space, join them in order, and verify the checksum:

```bash
cat ubuntu-touch-shiba-flashable.zip.part-00 ubuntu-touch-shiba-flashable.zip.part-01 > ubuntu-touch-shiba-flashable.zip
sha256sum ubuntu-touch-shiba-flashable.zip
# expected: 5c7699d02a1bd504e5a6a7d95763707266290fa0af54a988af3a068b40dcf03b
```

Extract and verify every individual image:

```bash
unzip ubuntu-touch-shiba-flashable.zip -d ut-shiba
cd ut-shiba
sha256sum -c SHA256SUMS
```

Every line must report `OK`:
- `boot.img: OK`
- `init_boot.img: OK`
- `vendor_boot.img: OK`
- `vendor_kernel_boot.img: OK`
- `dtbo.img: OK`
- `super.img: OK`

## 2. Boot into Fastboot Mode

Power off the Pixel 8, then hold **Power + Volume Down** until the fastboot bootloader screen appears. (From Android, you can also run `adb reboot bootloader`.)

Confirm your host sees the device and the bootloader is unlocked:

```bash
fastboot devices
fastboot getvar product       # shiba
fastboot getvar unlocked      # yes
```

If `unlocked` is `no`, unlock it first (this erases all user data):

```bash
fastboot flashing unlock
```

## 3. Flash Ubuntu Touch

From inside the extracted `ut-shiba/` directory, run:

```bash
./flash-all.sh
```

The script flashes in order:
1. `boot.img`
2. `init_boot.img` (includes the `S2MPG14_LDO22` display panel-defer fix)
3. `vendor_boot.img`
4. `vendor_kernel_boot.img`
5. `dtbo.img`
6. `super.img` (sent as 23 sparse chunks, ~3 minutes total)
7. `fastboot erase userdata` (required on first install)
8. `fastboot reboot`

## 4. First Boot

First boot takes roughly 30 to 60 seconds and lands on the Ubuntu Touch 24.04 Lomiri setup wizard at **1080x2400 @ 120 Hz** with factory punch-hole and rounded-corner cutouts already configured.

Expected out-of-the-box checks on first boot:
- `PRETTY_NAME="Ubuntu 24.04.5 LTS"`
- `0` failed systemd units (`systemctl --failed`)
- `fixup-overlay-shiba.service`, `shiba-perf-tune.service`, and `lightdm.service` active
- `S2MPG14_LDO22 wait done (000ms), loading panel-google-bigsurf` and `panel vddd found` in `dmesg`
- `1080x2400@120hz` active in `exynos-decon[0]`
- `159` AppArmor profiles loaded

## 5. Post-Install Tips

- **Enable ADB / Developer Mode:** Open **System Settings -> About -> Developer mode** (requires a lockscreen passcode/PIN).
- **Optional Waydroid (Android 13 apps):** Run `sudo shiba-waydroid-setup` once connected to Wi-Fi.
- **Do not relock the bootloader** while running Ubuntu Touch.

## Troubleshooting

- **`write error (disk full?)` during `unzip`:** Your target directory (commonly `/tmp` on systems using `tmpfs`) does not have enough space for the ~8.0 GB `super.img`. Re-extract under your home directory (`~/ut-shiba`).
- **`fastboot` stuck on `< waiting for any device >`:** Check your USB cable/port and confirm you are on the bootloader screen (not Ubuntu Touch or recovery).
- **Boot loops after flashing from an older install:** Make sure you did not skip `fastboot erase userdata` and that all 6 images come from the same release zip.
- **`ofono` shows 0 modems on `v24.04-20261227-r2`:** The clean-flash test caught that `libgbinder.so.1.1` / `libgbinder-radio.so.1.6` can point to older `1.1.45` / `1.6.1` instead of the installed `1.1.52` / `1.6.6`. Fix once in a root shell (and already fixed in `master`'s `fixup-overlay-shiba`):

  ```bash
  sudo mount -o remount,rw /
  sudo ln -sf libgbinder.so.1.1.52 /usr/lib/aarch64-linux-gnu/libgbinder.so.1.1
  sudo ln -sf libgbinder-radio.so.1.6.6 /usr/lib/aarch64-linux-gnu/libgbinder-radio.so.1.6
  sudo ldconfig && sudo systemctl restart ofono
  ```
