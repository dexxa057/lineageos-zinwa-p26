# LineageOS 24.0 (Android 17) — Zinwa P26 Community Build

Custom-built **LineageOS 24.0 (`lineage-24.0`)** ROM for the **Zinwa P26** (MediaTek Helio G99 `MT6789`, 12 GB RAM, 256 GB UFS, BlackBerry Passport Q30 housing), incorporating verified hardware fixes on top of the official LineageOS 24.0 trees and Zinwa's `20261212` stock firmware calibration.

> **TouchSuite Compatibility Note:** Input device names and kernel modules (`touch_kbd`, `P26-keyboard` / `aw95016`, `synaptics_dsx_keyboard`) are **100% preserved** in `v24.0-20261228` so existing **TouchSuite** installations continue working out of the box without regression.

---

## Key Fixes Included in `20261228` (`v24.0-20261228`)

### 1. Wi-Fi Deep-Sleep Standby & Official `mmd` LZ4 ZRAM / HAL Sync *(New in `20261228`)*
- **Kernel — Wi-Fi IPv6 MLD Suspend Wakelock Fix ([`patches/kernel-xelex-mt6789-0003-gen4m-skip-rx-wakelock-mld-suspend.patch`](patches/kernel-xelex-mt6789-0003-gen4m-skip-rx-wakelock-mld-suspend.patch), Gerrit [`#524004`](https://review.lineageos.org/c/LineageOS/android_kernel_xelex_mt6789/+/524004)):**
  - While suspended on Wi-Fi, firmware passes all-nodes IPv6 multicast packets so Router Advertisements arrive; home routers that send periodic IPv6 MLD queries every few seconds previously held a `300 ms` `gen4m` RX wakelock on every query. `rx_thread()` now delivers MLD queries to the network stack without extending the RX wakelock during suspend.
- **Official `mt6789-common` (`77e348e`) & `hardware/mediatek` (`657bceb`) Sync:**
  - **ZRAM (`mmd`, `25%` of RAM ≈ `3 GB` in `LZ4`):** Enables Android 17 native `mmd` ZRAM management (`mmd.zram.enabled=true`, `mmd.zram.comp_algorithm=lz4`, `mmd.zram.size=25%`) and removes the legacy dead `fstab.enableswap` call from `init.mt6789.rc`.
  - **USB Audio HAL (`audio.usb.default`):** Restores USB-C DAC / wired digital headphone audio routing.
  - **DRM, KeyMint & Front Camera Permissions:** Builds `android.hardware.drm-service.clearkey` (AIDL ClearKey DRM), installs `android.hardware.hardware_keystore_V1.xml` + `android.hardware.keystore.app_attest_key.xml`, and declares `android.hardware.camera.front.xml` so apps checking front-camera feature flags detect it properly.
  - **Bluetooth Class-of-Device & BLE Fix:** Sets standard smartphone CoD (`90,2,12`) and drops spurious `LE_SET_ADVERTISING_ENABLE` command-complete events in `android.hardware.bluetooth-service.mediatek`.
  - **Upstream SELinux Touchscreen Wakeup (`e0ccf6e`):** `synaptics_dsx.0/wakeup` is now labeled directly in `mt6789-common`, retiring our earlier device-specific sepolicy patch.

### 2. Kernel / DTBO — Safe USB-C Rp, USB-PD 9V, and PE5 (`UPM6722`) PPS Fast-Charging Fixes
- **Fixes 6 charger bottlenecks in `android_kernel_xelex_mt6789` ([`patches/kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch`](patches/kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch)):**
  1. **USB-C 5V/3A Rp non-BC1.2 adapters (`2.5 W → 15 W`):** Fixes `is_typec_adapter()` clamping standard USB-C 5V/3A chargers without D+/D- shorting to `500 mA`.
  2. **PE5 → USB-PD 9V fallback & `1.5 A` inductor clamp (`13.5 W → 18 W`):** Allows `do_algorithm()` to fall through from `PE5` to `mtk_pd` on fixed 9V PD chargers, overrides `mt6789.dts`'s `enable-inductor-protect = <1>` (`1.5 A` clamp at 9V), enables `9.0 V` PD up to `90%` SOC (`4,380 mV`), and implements missing `.get_mivr` / `.get_mivr_state` VINDPM callbacks + 88% buck-efficiency `IBUS` estimation in `upm6922_charger.c`.
  3. **PE5 (`UPM6722` 2:1 PPS Direct Charge, up to `~23 W`) & `4.53 V` OVP alignment:** Enables `charger_configuration = <2>` (`DIVIDER_CHARGER`), updates `UPM6722` boot-time `bat-ovp-alm` / `bat-ovp` thresholds (`4,600 / 4,660 mV`) above P26's `4,530 mV` Li-HV CV target, and syncs `MEASURE_R` to `UPM6722`'s 16-bit hardware ADC.
  4. **Driver safety bugfixes (`upm6922_charger.c`, `upm6722.c`):** Fixes reversed `<` / `>` precharge clamp (`180 mA` below `3.0 V` instead of `960 mA`), register mask/read bugs in `get_chargevolt` / `set_boost_current`, a double `mutex_unlock(&upm->adc_lock)`, and `power_supply` refcount leaks. **All stock thermal cutoffs (`thermal.conf` `[40, 42, 45, 56 °C]`, JEITA) and `4.53 V` CV remain strictly untouched.**

### 3. Audio & Dual Smart-PA — Complete Zinwa `20261212` Calibration
- Imports the 5 P26-specific `20261212` audio files missed upstream and drops their overriding Q25 `PRODUCT_COPY_FILES` duplicates from `mt6789-common`:
  - `vendor/firmware/ocs72xxx_cf.bin`: Updated dual `OCA72390` Smart-PA firmware + 5-step battery-SOC brownout protection (`0 / -2 / -3 / -5 / -6 dB`).
  - `PlaybackACF_AudioParam.xml` & `PlaybackDRC_AudioParam.xml`: Restores `"Default,Music"` / `"Default,Ring"` 300 Hz 2nd-order HPF and 8-band DRC/limiter curves matching P26's `VIR_SCENE_CUSTOMIZATION_SUPPORT="yes"` AudioHAL configuration.
  - `SpeechVol_AudioParam.xml` & `RingbackVol_AudioParam.xml`: Restores `+4 dB` top earpiece (`RCV`) voice-call and ringback volume calibration across NB/WB/SWB.
- Patches: [`device-xelex-P26-0004-audio-20261212-calibration.patch`](patches/device-xelex-P26-0004-audio-20261212-calibration.patch), [`device-xelex-mt6789-common-0002-audio-move-device-specific.patch`](patches/device-xelex-mt6789-common-0002-audio-move-device-specific.patch), [`vendor-xelex-P26-0001-audio-20261212-calibration.patch`](patches/vendor-xelex-P26-0001-audio-20261212-calibration.patch), [`vendor-xelex-mt6789-common-0001-drop-p26-overridden-audio.patch`](patches/vendor-xelex-mt6789-common-0001-drop-p26-overridden-audio.patch).

### 4. Battery Gauge (`3,860 mAh` / `4.53V`), Helio G99 Power Profile (`3,900 mAh`), Dual-Band Wi-Fi & Local Diagnostics
- **Battery & Li-HV DTBO:** Real `3,860 mAh` coulomb-counter tables (`g_Q_MAX`, `t0..t5`) + `4.53 V` CV regulation from Zinwa's `20261212` DTBO — [`kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch`](patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch).
- **Android Power Profile (Approved `Code-Review +2` upstream on Gerrit [`#524075`](https://review.lineageos.org/c/LineageOS/android_device_xelex_mt6789-common/+/524075)):** Real `MT6789` `6× Cortex-A55 + 2× Cortex-A76` OPPs + `battery.capacity = 3900` — [`device-xelex-mt6789-common-0001-power-profile-mt6789.patch`](patches/device-xelex-mt6789-common-0001-power-profile-mt6789.patch), [`device-xelex-P26-0002-overlay-power-profile-3900mAh.patch`](patches/device-xelex-P26-0002-overlay-power-profile-3900mAh.patch).
- **Dynamic Dual-Band Wi-Fi:** Target-BSSID selection enabled in `WifiResDevice` (`-77 / -80 dBm` 5 GHz thresholds) — [`device-xelex-P26-0003-P1-WifiResDevice-5GHz-selection.patch`](patches/device-xelex-P26-0003-P1-WifiResDevice-5GHz-selection.patch).
- **Offline Diagnostic Buffer:** Local 32 MB circular `logpersistd` (`zero network telemetry`) + [`tools/collect-p26-logs.sh`](tools/collect-p26-logs.sh).

---

## Installation & Upgrade Instructions

> **Signing Keys (`/O=P26-Community/OU=LineageOS/CN=Zinwa-P26`):**
> - **Upgrading from an earlier `P26-Community` release (`v24.0-20261225` or `v24.0-20261227`)?** **No data wipe is needed.** Dirty-flash directly via `adb sideload` (Section A below).
> - **Switching from Zinwa Stock OS or Official LineageOS for the first time?** A one-time **Clean Flash (`Format data` in Recovery)** is **mandatory** due to Android key signature verification (Section B or C below).

### A. Dirty-Flash Upgrade from `P26-Community` `v24.0-20261225` / `v24.0-20261227` (Keeps All Data)
1. Verify checksums (`sha256sum -c SHA256SUMS.txt`).
2. Reboot into Lineage Recovery (`adb reboot recovery`).
3. Tap **Apply update** → **Apply from ADB**, then run:
   ```bash
   adb sideload lineage-24.0-20261228-UNOFFICIAL-P26.zip
   ```
4. After `Step 2/2` completes, tap **Reboot system now**.

### B. First-Time Install from Official LineageOS 24.0 (Clean Flash)
1. Back up your personal data and verify SHA-256 checksums (`sha256sum -c SHA256SUMS.txt`).
2. Reboot into Lineage Recovery (`adb reboot recovery`).
3. Tap **Factory reset** → **Format data / factory reset** → **Format data**.
4. Return to main menu: **Apply update** → **Apply from ADB**, then run:
   ```bash
   adb sideload lineage-24.0-20261228-UNOFFICIAL-P26.zip
   ```
   *(On the first switch from Official LineageOS Recovery, tap **`Yes`** when prompted `Signature verification failed — Install anyway?`. Subsequent updates verify automatically with `P26-Community` recovery.)*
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
   adb sideload lineage-24.0-20261228-UNOFFICIAL-P26.zip
   ```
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
- Kernel base: [`LineageOS/android_kernel_xelex_mt6789`](https://github.com/LineageOS/android_kernel_xelex_mt6789) (`lineage-24.0`, base commit `d2ef5045bfc199f1b2326b859b4386c243c5533c`) + [`kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch`](patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch) + [`kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch`](patches/kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch) + [`kernel-xelex-mt6789-0003-gen4m-skip-rx-wakelock-mld-suspend.patch`](patches/kernel-xelex-mt6789-0003-gen4m-skip-rx-wakelock-mld-suspend.patch) (GPL-2.0)
- Device trees: [`LineageOS/android_device_xelex_P26`](https://github.com/LineageOS/android_device_xelex_P26) (`44cd08238`) & [`LineageOS/android_device_xelex_mt6789-common`](https://github.com/LineageOS/android_device_xelex_mt6789-common) (`77e348e`) (Apache-2.0)
