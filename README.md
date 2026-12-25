# LineageOS 24.0 (Android 17) — Zinwa P26 Community Build

Custom-built **LineageOS 24.0 (`lineage-24.0`)** ROM for the **Zinwa P26** (MediaTek Helio G99 `MT6789`, 12 GB RAM, 256 GB UFS, BlackBerry Passport Q30 housing), incorporating verified hardware fixes on top of the official LineageOS 24.0 trees and Zinwa's `20261212` stock firmware calibration.

---

## Key Fixes Included in This Build

### 1. Kernel / DTBO — Official Zinwa `20261212` Battery Gauge & 4.53V Li-HV Charger Calibration
- **Root cause:** Upstream LineageOS updated P26 proprietary vendor blobs to Zinwa's `20261212` firmware (`e65c7954`), **but `arch/arm64/boot/dts/mediatek/q30_v1_factory.dts` in `android_kernel_xelex_mt6789` remained on the `20261015` prototype DTBO (`b07ef1d1`)**, which carried the **Q25 `2,951 mAh / 4.44 V`** battery profile instead of P26's **3,860 mAh (`3,900 mAh` nominal) `4.53 V` Li-HV** cell.
- Consequently, upstream builds did not merely misreport battery capacity—the `UPM6922` / `PE5` charger drivers physically stopped charging around `4.41–4.44 V`, leaving the upper ~90 mV Li-HV band unused.
- **Fix ([`patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch`](patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch)):**
  - `&mtk_gauge`: Restored P26's `3,860 mAh` coulomb-counter tables (`g_Q_MAX`, `g_Q_MAX_H_CURRENT`) and all six 100-point thermal OCV/resistance curves (`battery0_profile_t0..t5`, `4.51–4.52 V` OCV) extracted from Zinwa's official `20261212` `dtbo.img` (`SHA-256: cb553b4fd1d3b1f0acdb107f9213aa6aa38c706535014c0bff8992a516e2bbe8`).
  - `&charger`, `&upm6922_chg`, `&pe5`: Raised constant-voltage (CV) regulation from `4.44 V` (`4440 mV`) to **`4.53 V` (`4530 mV`)** and applied Zinwa's `20261212` PE5/PPS handoff and thermal thresholds (`swchg_off_vbat = 4350 mV`, `vbat_threshold = 4350 mV`, `force_ta_cv_vbat = 4530 mV`, updated `ita_level` & `tdvchg` thresholds), while preserving LineageOS's Synaptics `touch_display` and `touch_kbd` nodes.

### 2. Android Power Profile — Real Helio G99 (`MT6789`) 6+2 CPU Topology & `3,900 mAh` Capacity
- Fixed a malformed XML entry (`</item>. <item>`) in `mt6789-common` and replaced the generic MediaTek placeholder (`4+4` cores up to `3.0 GHz`, `1,000 mAh`) with the real `MT6789` topology (**`6× Cortex-A55` [24 OPPs, `500–2000 MHz`] + `2× Cortex-A76` [16 OPPs, `725–2200 MHz`]**).
- Set `battery.capacity = 3900` in P26's `FrameworksResDevice` overlay while keeping `2951` in `mt6789-common` so Q25 stays accurate.
- Patches: [`device-xelex-mt6789-common-0001-power-profile-mt6789.patch`](patches/device-xelex-mt6789-common-0001-power-profile-mt6789.patch), [`device-xelex-P26-0002-overlay-power-profile-3900mAh.patch`](patches/device-xelex-P26-0002-overlay-power-profile-3900mAh.patch).

### 3. SELinux — Display Touchscreen Wakeup Sysfs Label
- Labeled `/sys/devices/platform/soc/11e00000.i2c/i2c-0/0-0067/synaptics_dsx.0/wakeup` as `u:object_r:sysfs_wakeup:s0`, eliminating recurring `system_suspend` `avc: denied` log spam (`0` denials post-boot).
- Patch: [`device-xelex-P26-0001-sepolicy-synaptics-wakeup.patch`](patches/device-xelex-P26-0001-sepolicy-synaptics-wakeup.patch).

### 4. Wi-Fi — Dynamic Best-BSSID Selection on Dual-Band SSIDs
- Added `WifiResDevice` RRO overlay (`com.android.wifi.resources.overlay.p26`) setting `config_wifiNetworkSelectionSetTargetBssid = true` while keeping AOSP's native `-77 / -80 dBm` 5 GHz RSSI entry/exit thresholds intact.
- Ensures Android's `ThroughputScorer` passes the winning 5 GHz (`802.11ac` 80 MHz) BSSID to `wpa_supplicant` when 5 GHz signal is healthy, while automatically falling back to 2.4 GHz when signal is weak.
- Patch: [`device-xelex-P26-0003-P1-WifiResDevice-5GHz-selection.patch`](patches/device-xelex-P26-0003-P1-WifiResDevice-5GHz-selection.patch).

### 5. Local Persistent Diagnostic Ring Buffer (`logpersistd`)
- Enabled `ro.logd.kernel=true`, `ro.logd.size=4M`, and circular `logpersistd` (`logcatd`, capped at `32 × 1 MB` in `/data/misc/logd`, **100% local/offline — zero network telemetry**) to make testing and bug reporting reliable even across reboots.
- Testers can collect a full diagnostic archive via ADB using [`tools/collect-p26-logs.sh`](tools/collect-p26-logs.sh).

---

## Installation Instructions

> **Important (First-Time Switch):** This ROM is signed with dedicated community `release-keys` (`/O=P26-Community/OU=LineageOS/CN=Zinwa-P26`).
> - If you are coming from **Zinwa Stock OS** or **Official LineageOS**, a **Clean Flash (`Format data` in Recovery)** is **mandatory** on initial installation due to Android key signature verification.
> - **Future updates** published in this repository are signed with the same keyset and can be installed directly via `adb sideload` **without wiping data**.

### A. Coming from Existing LineageOS 24.0 on Zinwa P26
1. Back up your personal data and verify SHA-256 checksums (`sha256sum -c SHA256SUMS.txt`).
2. Reboot into Lineage Recovery:
   ```bash
   adb reboot recovery
   ```
3. On the phone screen: **Factory reset** → **Format data / factory reset** → **Format data**.
4. Return to the main Recovery menu: **Apply update** → **Apply from ADB**.
5. Sideload the ROM package from your computer:
   ```bash
   adb sideload lineage-24.0-*-UNOFFICIAL-P26.zip
   ```
   *(On the first switch from Official LineageOS Recovery, tap **`Yes`** when prompted `Signature verification failed — Install anyway?`. Once installed, the new recovery trusts `P26-Community` keys natively.)*
6. After `Step 2/2` completes, tap **Reboot system now**.

### B. Coming from Zinwa Stock OS (Bootloader Already Unlocked)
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
   adb sideload lineage-24.0-*-UNOFFICIAL-P26.zip
   ```
4. Tap **Reboot system now**.

---

## Reporting Issues / Collecting Logs

If you encounter any bug (charging behavior, standby drain, Wi-Fi roaming, sensors, etc.), connect your P26 with USB debugging enabled and run:

```bash
chmod +x tools/collect-p26-logs.sh
./tools/collect-p26-logs.sh
```

Attach the resulting `.tar.gz` bundle to a GitHub Issue along with steps to reproduce.

---

## Source Code & GPLv2 Compliance

All builds are compiled from the official LineageOS 24.0 open-source repositories with the exact patches provided in [`patches/`](patches/) (also submitted upstream to Official LineageOS Gerrit under [`topic:p26-fixes`](https://review.lineageos.org/q/topic:p26-fixes)):
- Kernel base: [`LineageOS/android_kernel_xelex_mt6789`](https://github.com/LineageOS/android_kernel_xelex_mt6789) (`lineage-24.0`, base commit `d2ef5045bfc199f1b2326b859b4386c243c5533c`) + [`patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch`](patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch) (GPL-2.0)
- Device trees: [`LineageOS/android_device_xelex_P26`](https://github.com/LineageOS/android_device_xelex_P26) (`44cd08238`) & [`LineageOS/android_device_xelex_mt6789-common`](https://github.com/LineageOS/android_device_xelex_mt6789-common) (`5d12ee1d4`) (Apache-2.0)
