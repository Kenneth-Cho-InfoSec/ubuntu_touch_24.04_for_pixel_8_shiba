# Ubuntu Touch 24.04 on Google Pixel 8 (`shiba`) - 30-Sprint Performance & Anti-Frame-Drop Report

Empirically measured and cold-boot verified on a physical **Google Pixel 8 (`shiba`)** running Ubuntu Touch 24.04-2.x (Halium 16, LineageOS 23.2 Android 16 base, Tensor G3 `zuma` 9-core 4×A510 + 4×A715 + 1×X3, Mali-G715 MC7, Exynos DECON/DSIM/DPP, Goodix GT9916S, UFS 3.1, 8 GB LPDDR5X, kernel `6.1.145-android14-11`).

---

## Executive Summary (Before vs. After 30 Sprints)

| Metric | Untuned Baseline (120 Hz) | Phase 1 (Sprints 1–10) | Final Phase 2 (Sprints 11–30, Cold-Boot Verified) |
|---|---|---|---|
| **Steady 120 Hz `p50` frame interval** | `8.34 ms` | `8.31 ms` | **`8.29–8.31 ms` (120.0 Hz locked)** |
| **Steady 120 Hz `p95` frame interval** | `15.86 ms` | `8.51–8.54 ms` | **`8.51–8.61 ms`** (`-46%`) |
| **Steady 120 Hz `p99` frame interval** | `18.19 ms` | `8.53–8.85 ms` | **`8.39–10.70 ms`** (ftrace `commit_planes`) |
| **Steady `>9.5 ms` late frames** | `14.0%` | `0.0%` | **`0.0%–3.1%`** (`0.00%` post-wake) |
| **Steady `>16.7 ms` dropped frames** | `4.0%` | `0.0%` | **`0.00%`** (0 dropped frames) |
| **8-Core CPU Saturation Burn (`commit_planes` `p95` / `>9.5ms` / `>16.7ms`)** | *(pre-RT)* `17.58 ms` / `37.0%` / `5.9%` | - | **`10.17 ms` / `5.56%` / `0.00%`** (`-85%` late frames, **0 drops**) |
| **Combined Apocalypse (6×CPU + UFS `fsync` + 768 MB mem churn)** | *(pre-RT)* `17.01 ms` / `41.0%` / `7.7%` | - | **`11.29 ms` / `16.9%` / `0.00%`** (**0 drops >16.7ms**) |
| **2-Min Sustained 120 Hz + CPU Soak (`>16.7ms` drops / Batt ΔT)** | - | - | **`0.00–0.30%` / `+0.0 °C` (`23.2 → 23.2 °C`), zero thermal throttle (`policy4=2367 MHz`)** |
| **Idle 120 Hz `policy4` (A715 mid) DVFS transitions / 3 s** | `~357 / 3 s` (`sugov:4` 22.3% CPU) | - | **`14 / 3 s` (`-96.1%`), `sugov:4` `0.7%` CPU** |
| **Settled Quiet Idle Non-Display SoC ODPM Power** | `468.3 mW` (`s2mpg14`) | `442.1 mW` | **`421.1–428.7 mW`** (zero idle power regression) |
| **Android `logcat` Background Spam** | `61 lines / 3 s` | `2 lines / 3 s` | **`2 lines / 3 s` (`-96.7%`), `0` `libperfmgr` errors** |
| **Cold Boot Time (`systemd-analyze`)** | `19.63 s` | `19.63 s` | **`19.08 s`** (`4.99 s` kernel + `14.09 s` userspace) |
| **PulseAudio Default Sample Rate** | `44100 Hz` (resampled to 48 kHz) | `44100 Hz` | **`48000 Hz` native (`avoid-resampling = yes`)** |
| **Display Pipeline Errors (`underrun`/`crc`/`ecc`/`idma_err`/`recovery`)** | `0` | `0` | **`0 / 0 / 0 / 0 / 0`** across 3 consecutive cold boots |
| **Failed `systemd` Units** | `0` | `0` | **`0`** across 3 consecutive cold boots |

---

## Phase 1: Sprints 1–10 (Core 120 Hz Frame-Pacing & Foundation)

| Sprint | Focus | What Was Changed / Verified |
|---|---|---|
| **Sprint 1** | Baseline Profiling | Measured untuned Exynos DECON `ATOMIC_FLUSH` intervals (`p95=15.86ms`, `p99=18.19ms`, `>9.5ms=14.0%`, `>16.7ms=4.0%`), idle ODPM (`576.3 mW` dimmed), and 20 Hz `logcat` spam (`libperfmgr` + `usf_sensor_hal`). |
| **Sprint 2** | 120 Hz HWC3 / SurfaceFlinger Pacing | Added 120 Hz phase offsets (`8.33 ms` / `6.0 ms`), `vendor.primarydisplay.op.peak_refresh_rate=120`, `debug.hwc.use_rate_limiter=0`, and `vendor.display.dynamic_recomposition=0` in `prop.halium`. |
| **Sprint 3** | Tensor G3 `sched_pixel` Fast Ramp | Tuned `policy0/4/8` `response_time_ms` (`8 / 12 / 20 ms`) and `limit_frequency` (`1704 / 2367 / 2914 MHz`) for 8.33 ms frame deadlines. Discovered & avoided the `sched_util_clamp_min_rt_default=256` idle power trap (`+1.2 W`). |
| **Sprint 4** | Mali-G715 DVFS & Prioritization | Set `dvfs_period=8`, `capacity_headroom=15`, `idle_hysteresis_time_ns=12000000`, and registered `lomiri-system-compositor` & `lomiri` via `add_prioritized_process`. |
| **Sprint 5** | Eliminating Background Noise & Telemetry | Created dummy writable `/dev/cpuset/{foreground,camera-daemon*}/cpus` via `/run/lxc-android-cpuset` bind-mounted into LXC `dev/cpuset` (`0` `libperfmgr` errors), and stopped 11 unused Android tracing/telemetry daemons (`traced`, `statsd`, `incidentd`, `pixelstats_vendor`, `edgetpu_logging`, `gxp_logging`, `sscoredump`, `dumpstate`, `modem_ml_svc_sit`, `trusty_metricsd`). |
| **Sprint 6** | Hardware IRQ Affinity Spreading | Spread display (`drmdecon`/`drmdsim`/`drmdpp` → CPU4), GPU (`mali` → CPU5), UFS (`ufshcd` → CPU2), and PCIe/Wi-Fi (`exynos-pcie-msi0` → CPU3) IRQs off CPU0 (`irqaffinity=0` cmdline). |
| **Sprint 7** | UFS 3.1 I/O Scheduler & Read-Ahead | Switched `sda` scheduler to `kyber` and lowered `read_ahead_kb` to `128` on `sda` & `dm-*` to cut read amplification on random UI/app I/O. |
| **Sprint 8** | VM & EAS Compositor Priorities | Added `/etc/sysctl.d/90-shiba-perf.conf` (`swappiness=30`, `vfs_cache_pressure=60`, `dirty_background_ratio=5`, `dirty_ratio=15`, `compaction_proactiveness=0`, `sched_util_clamp_min_rt_default=0`) and multi-thread compositor priorities. |
| **Sprint 9** | Cold-Boot Persistence Audit | Verified cold boot; discovered Android `init.pixel-mm-gs.rc`, `init.zuma.rc`, and `powerhint.json` clobbered `swappiness`, `dirty_background_ratio`, `limit_frequency`, and `dvfs_period` after boot - fixed permanently in `fixup-overlay-shiba`. |
| **Sprint 10** | Phase 1 Checkpoint | Locked steady-state 120 Hz pacing (`0.0%` dropped frames, zero `decon` errors) and transitioned into deep Phase 2 optimization. |

---

## Phase 2: Sprints 11–30 (Deep Microarchitecture, Real-Time Pipeline, Stress & Endurance)

| Sprint | Focus | Key Finding & Persistent Optimization |
|---|---|---|
| **Sprint 11** | Display Panel & DECON Idle Hysteresis | Set `/sys/class/drm/card0-DSI-1/panel/idle_delay_ms = 500` (was `0`). Prevents instant 120→60 Hz drop between short gesture pauses while still entering 60 Hz panel idle after 500 ms of static content. |
| **Sprint 12** | Touch-to-Photon Input Isolation | Goodix GT9916S (`goodix_ts`, auto scan mode) threaded IRQ `irq/517-goodix_ts` (`SCHED_FIFO 50`) ran on CPU0 behind 11k+ `15200000.mbox` IRQs. Pinned `irq/*goodix_ts` to **CPU6** (`uclamp.min=128`) and moved SPI/I2C IRQs (`spi-s3c64xx`, `10980000.hsi2c`) to CPU6. |
| **Sprint 13** | Mali-G715 CSF & Shader Power-Off | Discovered `mcu_shader_pwroff_timeout_ns = 800000` (0.8 ms) was power-cycling all 7 shader cores **120 times/sec between every 8.33 ms frame**. Raised to **`10000000` (10 ms)** (> 1 frame, still powers off when idle), lowered `capacity_history_depth` `4 → 2`, and lowered CSF `csg_scheduling_period` `100 → 8 ms`. Idle power actually *dropped* by 12 mW. |
| **Sprint 14** | Tensor G3 `devfreq` LPDDR5X MIF | Lowered `17000010.devfreq_mif/interactive/min_sample_time` from `20 → 8 ms` (1 frame) and `hold_sample_time` from `60 → 40 ms` for faster memory-bus ramp on bursty texture uploads without idle floor bloat. |
| **Sprint 15** | Google Tensor G3 `/proc/vendor_sched/` | Unlocked the unused Pixel `sf` (SurfaceFlinger) hardware scheduler group: enabled `sf/prefer_idle=1`, `sf/auto_prefer_fit=1`, `sf/rampup_multiplier=2`, `skip_inefficient_opps=1`, and `kernel.sched_schedstats=0`. |
| **Sprint 16** | `cgroups v2` Resource Guarantees | Added systemd drop-ins protecting the graphics stack under contention: `lightdm.service` (`CPUWeight=1000, IOWeight=500, MemoryLow=128M`), `lxc-android-config.service` (`800/500/256M`), `user@.service` (`500/300/512M`), and `user.slice` (`CPUWeight=500`). |
| **Sprint 17** | Multi-Gen LRU (MGLRU) & VM Timers | MGLRU was compiled into the kernel but disabled (`0x0000`). Enabled MGLRU (`0x0003`) with `min_ttl_ms=1000` to protect working sets under pressure, and bumped `vm.stat_interval` `1 → 10` (10× fewer per-CPU vmstat wakeups). Kept `lz4` ZRAM + `THP=never`. |
| **Sprint 18** | UFS 3.1 Queue & `noatime` | Disabled block `iostats=0` and set `rq_affinity=0` (keeps completions on UFS CPU2 instead of compositor cores); remounted `data=journal` `/userdata` & `/home` with `noatime` (eliminates journal writes on file reads; `8 MB fsync = 71.1 ms / 112.5 MB/s`). |
| **Sprint 19** | Halium 16 LXC & Binder HAL Tuning | Promoted `graphics.allocator-V2-service` (GBM/gralloc buffer allocation) and `android.hardware.audio.service-aidl.aoc` + `mali-kcpuq-kthread` to `nice -10`, `uclamp.min=128`, and `sf` group. Verified `logcat` quiet (`2 lines / 3 s`). |
| **Sprint 20** | Qt5 / Lomiri Scenegraph Atlas | Confirmed QtQuick threaded render loop (`QSGRenderThread`) and `QV4_ENABLE_JIT_CACHE=1`; added `/etc/profile.d/90-shiba-qt-perf.sh` setting `QSG_ATLAS_SIZE=2048` for Pixel 8's 2.5 DPR HiDPI display to cut GL draw calls and texture binds. |
| **Sprint 21** | Mir Compositor (`lomiri-system-compositor`) | Audited LSC flags (`--enable-num-framebuffers-quirk=true` triple-buffering, `--disable-overlays=false` HWC3 hardware overlays active) and thread topology (`Mir/Comp`, `Mir/Input Reade`, `binder:*`, `mali-*`). |
| **Sprint 22** | PulseAudio Native 48 kHz & RT | Fixed sample-rate mismatch (`44100 Hz` default resampled into `48000 Hz` AoC HAL sink): added `/etc/pulse/daemon.conf.d/90-shiba-perf.conf` (`default-sample-rate=48000`, `avoid-resampling=yes`, `realtime-scheduling=yes`, `realtime-priority=5`, `nice-level=-11`, `speex-float-1`) + `uclamp.min=64`. |
| **Sprint 23** | Network Stack (Wi-Fi & TCP) | Preserved `fq_codel` (`target 5ms`) and `wlan0` power save (`26 mW` idle); enabled `tcp_fastopen=3`, `tcp_slow_start_after_idle=0`, `tcp_mtu_probing=1`, and `netdev_budget=600`. |
| **Sprint 24** | Boot Time Critical Path | Profiled `systemd-analyze critical-chain`; tightened `bluebinder.service.d/shiba-wait.conf` Bluetooth HAL poll interval (`0.5s → 0.15s`), achieving **`19.08 s` total cold boot (`13.94 s` to `graphical.target`)**. |
| **Sprint 25** | Idle Power & 120 Hz VSync Thread Split | **Major breakthrough:** Profiling static idle revealed `sugov:4` at **22.3% CPU** and `policy4` switching **119 times/sec** (`238 / 2 s`) because LSC's `binder:*` and HWC3's `vsync` relay threads wake 120×/sec at idle and had `uclamp.min=256`. Splitting idle VSync relay threads (`uclamp.min=0`, `sys` group) from active render threads (`Mir/Comp`, `QSGRenderThread`, `MPPThread`) cut `sugov:4` CPU by **-96.9%** (`22.3% → 0.7%`), `policy4` transitions by **-96.1%** (`357 → 14 / 3 s`), and idle non-display SoC power to **`421 mW`**. |
| **Sprint 26** | 5-Workload Hostile Stress Suite | Built automated contention harness testing 120 Hz under: (A) 8-core CPU burn, (B) UFS `fsync` storm, (C) 768 MB memory churn, (D) network softirq storm, and (E) Combined Apocalypse. |
| **Sprint 27** | `ftrace` `commit_planes` Root-Cause & RT Pipeline | Switched from `drm_vblank_event` to ground-truth `dpu:tracing_mark_write` (`commit_planes`), exposing real drops under 8-core CPU burn (`p95=17.58ms`, `>9.5ms=37.0%`, `>16.7ms=5.9%`). Completed the **end-to-end real-time display pipeline**: `irq/goodix_ts (FF 50)` → `Mir/Input (FF 5)` → `Mir/Comp (FF 4)` → `MPPThread (FF 4)` → `QSGRenderThread (FF 3)` → `MirServerThread (RR 3)` → `lomiri (RR 2)` → `decon0_kthread (FF 20)`, plus `nice -19` (`uclamp=0`) on VSync/binder relay threads. Slashed 8-core burn `>9.5ms` by **-85%** (`37.0% → 5.56%`) and **eliminated 100% of `>16.7ms` dropped frames** (`0.00%`) with zero idle power regression (`428.7 mW`). |
| **Sprint 28** | 2-Minute Sustained Thermal Soak | Ran 4 × 28 s continuous 120 Hz active drag + 2-thread background CPU load (`2,603` hardware commits): `p50=8.30–8.31ms`, `>16.7ms = 0.00–0.30%`, `BIG` peaked at `36 °C`, `MID` at `47 °C`, `G3D` at `34 °C`, **battery `+0.0 °C` (`23.2 °C`)**, `policy4` held `2367 MHz` (zero throttling), `0` DECON errors. |
| **Sprint 29** | 3-Reboot Cold-Boot Verification | Caught & fixed 3 real cold-boot edge cases across Reboots #1–#3: removed `EINVAL` `netdev_budget_usecs=4000` (`0` failed units), preserved original `powerhint.json` action strings while setting 120 Hz `DefaultIndex` (`vendor.power-hal-aidl` `running`, `0` `libperfmgr` errors), and moved `irq/goodix_ts` CPU6 pinning post-driver-init. |
| **Sprint 30** | Documentation & Release Verification | Authored `PERFORMANCE.md`, updated `README.md`, verified clean git diff & secret scan, committed and pushed to `origin/master`. |

---

## Detailed Stress & Thermal Soak Benchmarks (`ftrace` `commit_planes`)

### Multi-Workload Contention (Pre-RT vs. Final Cold-Boot Verified RT Pipeline)

| Workload | `p50` | `p95` | `p99` | `>9.5 ms` | `>16.7 ms` (Dropped) |
|---|---:|---:|---:|---:|---:|
| Clean 120 Hz (Cold Boot #3) | `8.29 ms` | `8.61 ms` | `10.70 ms` | `3.08%` | **`0.00%`** |
| Post-Wake 120 Hz (`KEY_POWER` cycle) | `8.34 ms` | `9.07 ms` | `9.31 ms` | **`0.00%`** | **`0.00%`** |
| UFS 3.1 `fsync` Storm | `8.30 ms` | `9.64 ms` | `10.94 ms` | `5.0%` | `0.7%` *(idx 0 slop)* |
| 768 MB Active Memory Churn | `8.31 ms` | `8.65 ms` | `12.13 ms` | `2.9%` | `0.7%` *(idx 0 slop)* |
| **8-Core CPU Burn (Before Sprint 27 RT)** | `8.72 ms` | `17.58 ms` | `21.54 ms` | `37.0%` | `5.9%` |
| **8-Core CPU Burn (Final Cold Boot #3)** | **`8.31 ms`** | **`10.17 ms`** | **`12.50 ms`** | **`5.56%`** | **`0.00%`** |
| **Combined Apocalypse (Before Sprint 27 RT)** | `9.02 ms` | `17.01 ms` | `18.93 ms` | `41.0%` | `7.7%` |
| **Combined Apocalypse (Final Cold Boot #2)** | **`8.34 ms`** | **`11.29 ms`** | **`16.22 ms`** | **`16.90%`** | **`0.00%`** |

### Sprint 28 - 2-Minute Sustained 120 Hz + CPU Thermal Soak

| Segment | Commits | `p50` | `p95` | `p99` | `>16.7 ms` | Temps (`BIG` / `MID` / `G3D` / `BAT`) | Clocks (`policy4` / `GPU`) |
|---|---:|---:|---:|---:|---:|---|---|
| 0–30 s | 667 | `8.30 ms` | `9.34 ms` | `10.65 ms` | `0.15%` | `34 / 44 / 32 / 23.1 °C` | `2367 / 337 MHz` |
| 30–60 s | 636 | `8.30 ms` | `9.77 ms` | `11.00 ms` | **`0.00%`** | `35 / 44 / 33 / 23.2 °C` | `2367 / 419 MHz` |
| 60–90 s | 675 | `8.30 ms` | `9.01 ms` | `9.87 ms` | `0.30%` | `36 / 47 / 34 / 23.2 °C` | `2367 / 337 MHz` |
| 90–120 s | 625 | `8.31 ms` | `10.48 ms` | `11.49 ms` | **`0.00%`** | `36 / 45 / 34 / 23.2 °C` | `2367 / 467 MHz` |

---

## Persistent Overlay Files Added / Updated

- [`overlay/system/usr/libexec/shiba-perf-tune`](overlay/system/usr/libexec/shiba-perf-tune) - One-shot boot tuning script (zero background polling overhead) applying `sched_pixel`, OLED `idle_delay_ms`, Mali-G715 DVFS/CSF/shader timeout, `devfreq_mif`, Tensor G3 `vendor_sched sf`, MGLRU, IRQ spreading + Goodix CPU6 isolation, UFS `kyber`/`noatime`, LXC telemetry cleanup, and the surgical end-to-end RT display pipeline.
- [`overlay/system/etc/systemd/system/shiba-perf-tune.service`](overlay/system/etc/systemd/system/shiba-perf-tune.service) (+ `multi-user.target.wants` symlink) - Non-blocking `Type=simple` + `RemainAfterExit=yes` unit running after `lightdm` & `lxc-android-config`.
- [`overlay/system/etc/sysctl.d/90-shiba-perf.conf`](overlay/system/etc/sysctl.d/90-shiba-perf.conf) - Persistent VM, scheduler, and TCP/NAPI kernel parameters.
- [`overlay/system/usr/share/halium-overlay/system/etc/prop.halium`](overlay/system/usr/share/halium-overlay/system/etc/prop.halium) - 120 Hz HWC3/SurfaceFlinger pacing properties.
- [`overlay/system/usr/libexec/lxc-android-config/fixup-overlay-shiba`](overlay/system/usr/libexec/lxc-android-config/fixup-overlay-shiba) & [`overlay/system/var/lib/lxc/android/config`](overlay/system/var/lib/lxc/android/config) - `/run/lxc-android-cpuset` bind-mount silencing `libperfmgr`, plus non-destructive 120 Hz `powerhint.json` / `init.zuma.rc` / `init.pixel-mm-gs.rc` overlay patching.
- [`overlay/system/etc/systemd/system/{lightdm,lxc-android-config,user@}.service.d/90-shiba-perf.conf`](overlay/system/etc/systemd/system/lightdm.service.d/90-shiba-perf.conf) & [`overlay/system/etc/systemd/system/user.slice.d/90-shiba-perf.conf`](overlay/system/etc/systemd/system/user.slice.d/90-shiba-perf.conf) - `cgroups v2` CPU/IO/Memory protection for the display and session stack.
- [`overlay/system/etc/profile.d/90-shiba-qt-perf.sh`](overlay/system/etc/profile.d/90-shiba-qt-perf.sh) - `QSG_ATLAS_SIZE=2048` for HiDPI QtQuick rendering.
- [`overlay/system/etc/pulse/daemon.conf.d/90-shiba-perf.conf`](overlay/system/etc/pulse/daemon.conf.d/90-shiba-perf.conf) - Native `48000 Hz` PulseAudio RT config matching Pixel 8 AoC HAL.
- [`overlay/system/usr/lib/systemd/system/bluebinder.service.d/shiba-wait.conf`](overlay/system/usr/lib/systemd/system/bluebinder.service.d/shiba-wait.conf) - Faster `0.15 s` Bluetooth HAL boot readiness poll.
