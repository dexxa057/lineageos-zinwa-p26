# LineageOS 24.0 (Android 17) — Zinwa P26 Community Build

Custom-built **LineageOS 24.0 (`lineage-24.0`)** ROM for the **Zinwa P26** (MediaTek Helio G99 `MT6789`, 12 GB RAM, 256 GB UFS, BlackBerry Passport Q30 housing), incorporating verified hardware fixes on top of the official LineageOS 24.0 trees, Zinwa's `20261212` stock firmware calibration, and Samsung ISOCELL JN1 (`S5KJN1`) camera hardware capabilities ported from the Galaxy A15 (`MT6789`).

> **TouchSuite Compatibility Note:** Input device names and kernel modules (`touch_kbd`, `P26-keyboard` / `aw95016`, `synaptics_dsx_keyboard`) remain **100% preserved** in `v24.0-20261229` so existing **TouchSuite** installations continue working out of the box without regression.

---

## Key Fixes Included in `20261229` (`v24.0-20261229`)

### 1. Rear Camera Overhaul — Samsung ISOCELL JN1 (`S5KJN1`) `26 MHz` MCLK, `60/120 FPS` Video, `16 s` Hardware Long Exposure & `DW9714` VCM Damping *(New in `20261229`)*
- **Kernel — `S5KJN1` `26 MHz` MCLK Fix, `60/120 FPS` Sensor Modes, `64x` Analog Gain & `16 s` Hardware Long Exposure ([`patches/kernel-xelex-mt6789-0004-imgsensor-s5kjn1-unlock-high-fps-and-mclk.patch`](patches/kernel-xelex-mt6789-0004-imgsensor-s5kjn1-unlock-high-fps-and-mclk.patch)):**
  - Fixes `imgsensor_info.mclk` from `24 MHz` to **`26 MHz`** to match the sensor's `EXTCLK` PLL dividers (`0x0136 = 0x001A`, `563.33 MHz` / `598.00 MHz`), restoring accurate frame rates and `50/60 Hz` anti-flicker timing.
  - Ports Samsung ISOCELL JN1 (`SM-A155F`, `MT6789`) binned high-speed register tables: **`custom1` (`2032×1524 @ 60 FPS`**, average binning) and **`hs_video` (`2032×1148 @ 120 FPS`**, 4-sum binning), unlocks **`64x` native Tetracell analog gain** (`max_gain = 4096`), and reduces `pre_delay_frame` / `custom1_delay_frame` to `1` frame.
  - Ports Samsung's non-stop hardware long-exposure engine (`FLL_LSHIFT` `0x0702` / `CIT_LSHIFT` `0x0704`, dynamic shift `0..11`, `max_frame_length = 0x1F0000` ≈ `18.75 s`) across both `write_shutter()` and 32-bit `set_shutter_frame_length()` without stopping MIPI streaming (`0x0100`).
  - Keeps `custom2` synced with `2×2`-binned `12.5 MP` (`4080×3060`) capture (`IMAGE_NORMAL` / `RAW_Gr`) to prevent uncalibrated 4-cell Quad-Bayer color artifacts on modules without factory XTC OTP.
- **Kernel — `DW9714AF` VCM Hardware Linear Slope Control (`LSC`) & Soft-Landing ([`patches/kernel-xelex-mt6789-0005-lens-dw9714af-lsc-damping.patch`](patches/kernel-xelex-mt6789-0005-lens-dw9714af-lsc-damping.patch)):**
  - Enables `DW9714` hardware Linear Slope Control (`0xEC/0xA3`, `0xA1=0x05`, `0xF2=0x00`, `0xDC/0x51`, `S[3:0]=0x05` `1` DAC code / `~126 µs`) to eliminate mechanical voice-coil spring ringing during contrast AF steps, and adds gentle lens soft-landing (`200 → 80 → PD=1`) on camera close to eliminate click noise.
- **Kernel — `S5KJN1` `cam_cal` Registration & Multi-Address I2C EEPROM Probe ([`patches/kernel-xelex-mt6789-0006-cam-cal-s5kjn1-eeprom-probe.patch`](patches/kernel-xelex-mt6789-0006-cam-cal-s5kjn1-eeprom-probe.patch)):**
  - Registers `S5KJN1_SENSOR_ID` (`0x38e1`) in `cam_cal_list.c` and adds `s5kjn1_mtk_eeprom.c` (`camera_eeprom.ko`) probing `0xA0..0xB0` safely while keeping uncalibrated fallback active when no physical external EEPROM is populated.
- **CameraService, Aperture & MediaTek ISP6s HAL / 3A Tuning:**
  - **Standard Camera2 `24/60 FPS` HFPS Bridge, `CONSTRAINED_HIGH_SPEED_VIDEO` (`120 FPS`) & `16.0 s` Long Exposure Metadata ([`patches/frameworks-av-0001-cameraservice-mtk-hfps-60fps.patch`](patches/frameworks-av-0001-cameraservice-mtk-hfps-60fps.patch), [`patches/device-xelex-P26-0005-ApertureResDevice-overlay.patch`](patches/device-xelex-P26-0005-ApertureResDevice-overlay.patch), [`patches/vendor-xelex-P26-0002-media-profiles-unlock-60-120fps.patch`](patches/vendor-xelex-P26-0002-media-profiles-unlock-60-120fps.patch), [`patches/vendor-xelex-P26-0003-pipelinepolicy-camerax-hfps60.patch`](patches/vendor-xelex-P26-0003-pipelinepolicy-camerax-hfps60.patch)):** Bridges standard Camera2 `[60, 60]` requests and CameraX `SurfaceTexture` pipelines (including LineageOS Aperture `24/30/60 FPS` SD/HD/FHD) to MediaTek `hfpsMode = 1`, raises H.264/HEVC `VideoEncoderCap` to `120 FPS`, exposes `CONSTRAINED_HIGH_SPEED_VIDEO` (`720p120` & `1080p120` at zero-drop `119.39 FPS`), and unlocks `16.0 s` (`[100000, 16000000000]` ns) `exposureTimeRange` & `maxFrameDuration`.
  - **Full-EV `60 FPS` & `120 FPS` Low-Light Auto-Exposure Curves + Video Continuous AF Stabilization ([`patches/vendor-xelex-P26-0004-s5kjn1-hfps60-ae-pline.patch`](patches/vendor-xelex-P26-0004-s5kjn1-hfps60-ae-pline.patch), [`patches/vendor-xelex-P26-0005-s5kjn1-video-caf-stability.patch`](patches/vendor-xelex-P26-0005-s5kjn1-video-caf-stability.patch), [`patches/vendor-xelex-P26-0006-s5kjn1-16s-longexp-and-120fps-ae.patch`](patches/vendor-xelex-P26-0006-s5kjn1-16s-longexp-and-120fps-ae.patch)):** Expands `60 FPS` (`eAETableID = 4`, `<= 16.60 ms`) and `120 FPS` (`eAETableID = 24`, `<= 8.33 ms`, +2 EV / 4× brighter indoor slow-motion) `strAETable` curves to full `147`-step EV ranges (`-4.4..10.2 BV`), and adds 1-frame VCM contrast settle delay (`i4FSCFrameDelay = 1`, `i4AfDoneDelay = 1`) + `AF_0003` Scene Change Detector hysteresis to stop continuous AF hunting while filming.

### 2. Wi-Fi Deep-Sleep Standby & Official `mmd` LZ4 ZRAM / HAL Sync
- **Kernel — Wi-Fi IPv6 MLD Suspend Wakelock Fix ([`patches/kernel-xelex-mt6789-0003-gen4m-skip-rx-wakelock-mld-suspend.patch`](patches/kernel-xelex-mt6789-0003-gen4m-skip-rx-wakelock-mld-suspend.patch), Gerrit [`#524004`](https://review.lineageos.org/c/LineageOS/android_kernel_xelex_mt6789/+/524004)):** Delivers router IPv6 MLD multicast queries during suspend without holding a `300 ms` `gen4m` RX wakelock.
- **Official `mt6789-common` (`77e348e`) & `hardware/mediatek` (`657bceb`) Sync:** Android 17 `mmd` ZRAM (`25%` ≈ `3 GB` in `LZ4`), USB Audio HAL (`audio.usb.default`), AIDL ClearKey DRM, KeyMint/Attest + `camera.front` permissions, smartphone Bluetooth CoD (`90,2,12`), and MediaTek BLE advertising fix.

### 3. Safe USB-C Rp (`15 W`), USB-PD 9V (`18 W`), and PE5 `UPM6722` PPS (`~23 W`) Fast-Charging Fixes
- **Fixes 6 charger bottlenecks in `android_kernel_xelex_mt6789` ([`patches/kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch`](patches/kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch)):** Unlocks USB-C 5V/3A Rp non-BC1.2 adapters (`15 W`), PE5 → USB-PD 9V fallback (`18 W` up to `90%` SOC), PE5 `UPM6722` 2:1 PPS Direct Charge (`~23 W`) with `4.53 V` Li-HV OVP alignment (`4,600 / 4,660 mV`), and `upm6922` / `upm6722` precharge & mutex bugfixes while keeping all stock `thermal.conf` / JEITA limits and `4.53 V` CV untouched.

### 4. Audio, Dual `OCA72390` Smart-PA, Battery Gauge (`3,860 / 3,900 mAh`), 5 GHz Wi-Fi & Diagnostics
- **Complete Zinwa `20261212` Audio Calibration:** Dual `OCA72390` Smart-PA `ocs72xxx_cf.bin`, `PlaybackACF`, `PlaybackDRC`, `SpeechVol` (`+4 dB` top earpiece `RCV`), and `RingbackVol`.
- **Battery & Power Profile:** Real `3,860 mAh` / `4.53 V` Li-HV DTBO ([`kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch`](patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch)) + Helio G99 `6×A55 + 2×A76` `power_profile.xml` (`3,900 mAh`, approved `Code-Review +2` upstream on Gerrit [`#524075`](https://review.lineageos.org/c/LineageOS/android_device_xelex_mt6789-common/+/524075)).
- **Dynamic Dual-Band 5 GHz Wi-Fi BSSID Selection** (`WifiResDevice`) & **Offline 32 MB `logpersistd` Diagnostic Buffer** ([`tools/collect-p26-logs.sh`](tools/collect-p26-logs.sh)).

---

## Installation & Upgrade Instructions

> **Signing Keys (`/O=P26-Community/OU=LineageOS/CN=Zinwa-P26`):**
> - **Upgrading from an earlier `P26-Community` release (`v24.0-20261225`, `v24.0-20261227`, or `v24.0-20261228`)?** **No data wipe is needed.** Dirty-flash directly via `adb sideload` (Section A below).
> - **Using Google Apps (`MindTheGapps 17.0`)?** Because the Zinwa P26 uses A/B Seamless Updates and `MindTheGapps 17.0` does not yet ship an `addon.d` survival script for Android 17, **re-sideload `MindTheGapps` onto the new slot before booting Android** (Step A.4 below) so Play Store / Play Services never crash after an OTA.
> - **Switching from Zinwa Stock OS or Official LineageOS for the first time?** A one-time **Clean Flash (`Format data` in Recovery)** is **mandatory** due to Android key signature verification (Section B or C below).

### A. Dirty-Flash Upgrade from `P26-Community` `v24.0-20261225` / `20261227` / `20261228` (Keeps All Data)
1. Verify checksums (`sha256sum -c SHA256SUMS.txt`).
2. Reboot into Lineage Recovery (`adb reboot recovery` or `adb reboot sideload`).
3. Tap **Apply update** → **Apply from ADB**, then run:
   ```bash
   adb sideload lineage-24.0-20261229-UNOFFICIAL-P26.zip
   ```
4. *(If you have GApps installed)* Tap **Advanced** → **Reboot to recovery** (switches recovery to the newly updated A/B slot), then **Apply update** → **Apply from ADB**, re-sideload your `MindTheGapps-17.0.0-arm64-*.zip` (tap **`Yes`** on the signature prompt), and wait for completion.
5. Tap **Reboot system now**.

### B. First-Time Install from Official LineageOS 24.0 (Clean Flash)
1. Back up your personal data and verify SHA-256 checksums (`sha256sum -c SHA256SUMS.txt`).
2. Reboot into Lineage Recovery (`adb reboot recovery`).
3. Tap **Factory reset** → **Format data / factory reset** → **Format data**.
4. Return to main menu: **Apply update** → **Apply from ADB**, then run:
   ```bash
   adb sideload lineage-24.0-20261229-UNOFFICIAL-P26.zip
   ```
   *(On the first switch from Official LineageOS Recovery, tap **`Yes`** when prompted `Signature verification failed — Install anyway?`. If installing GApps, tap **Advanced → Reboot to recovery** first, then sideload `MindTheGapps 17.0`.)*
5. Tap **Reboot system now**.

### C. First-Time Install from Zinwa Stock OS (Bootloader Already Unlocked)
1. Reboot to `fastboot` (`adb reboot bootloader`) and flash the signed boot/recovery/AVB images:
   ```bash
   fastboot flash vbmeta vbmeta.img
   fastboot flash vbmeta_system vbmeta_system.img
   fastboot flash vbmeta_vendor vbmeta_vendor.img
   fastboot flash dtbo dtbo.img
   fastboot flash boot boot.img
   fastboot flash vendor_boot vendor_boot.img
   fastboot reboot recovery
   ```
2. In Lineage Recovery: **Factory reset** → **Format data / factory reset** → **Format data**.
3. **Apply update** → **Apply from ADB**, then run:
   ```bash
   adb sideload lineage-24.0-20261229-UNOFFICIAL-P26.zip
   ```
   *(Optional GApps: **Advanced → Reboot to recovery**, then sideload `MindTheGapps 17.0`.)*
4. Tap **Reboot system now**.

---

## Reporting Issues / Collecting Logs

Connect your P26 with USB debugging enabled and run:

```bash
chmod +x tools/collect-p26-logs.sh
./tools/collect-p26-logs.sh
```

---

## Source Code & GPLv2 Compliance

All builds are compiled from the official LineageOS 24.0 open-source repositories with the complete patch stack in [`patches/`](patches/) (upstream submissions under [`topic:p26-fixes`](https://review.lineageos.org/q/topic:p26-fixes)):
- Kernel base: [`LineageOS/android_kernel_xelex_mt6789`](https://github.com/LineageOS/android_kernel_xelex_mt6789) (`lineage-24.0`, base commit `d2ef5045bfc199f1b2326b859b4386c243c5533c`) + `kernel-xelex-mt6789-0001..0006` in [`patches/`](patches/) (GPL-2.0)
- Device & framework trees: [`LineageOS/android_device_xelex_P26`](https://github.com/LineageOS/android_device_xelex_P26) (`44cd08238`), [`LineageOS/android_device_xelex_mt6789-common`](https://github.com/LineageOS/android_device_xelex_mt6789-common) (`77e348e`), and [`LineageOS/android_frameworks_av`](https://github.com/LineageOS/android_frameworks_av) (`a4cbc7e`) (Apache-2.0)
