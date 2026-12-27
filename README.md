# LineageOS 24.0 (Android 17) — Zinwa P26 Community Build

Custom-built **LineageOS 24.0 (`lineage-24.0`)** ROM for the **Zinwa P26** (MediaTek Helio G99 `MT6789`, 12 GB RAM, 256 GB UFS, BlackBerry Passport Q30 housing), incorporating verified hardware fixes on top of the official LineageOS 24.0 trees and Zinwa's `20261212` stock firmware calibration.

---

## Key Fixes Included in `20261227` (`v24.0-20261227`)

### 1. Kernel / DTBO — Safe USB-C Rp, USB-PD 9V, and PE5 (`UPM6722`) PPS Fast-Charging Fixes *(New in `20261227`)*
- **Root causes identified in `android_kernel_xelex_mt6789`:**
  1. **USB-C 5V/3A Rp non-BC1.2 adapters (`2.5 W` → `15 W`):** `is_typec_adapter()` in `mtk_basic_charger.c` rejected `POWER_SUPPLY_TYPE_USB` even when `usb_type == POWER_SUPPLY_USB_TYPE_DCP` (`NONSTANDARD_CHARGER`), clamping standard USB-C 5V/3A chargers without D+/D- shorting to `500 mA` instead of using Type-C Rp (`1.5 A` / `3.0 A`).
  2. **Blocked PE5 → USB-PD 9V fallback & `1.5 A` inductor clamp (`13.5 W` → `18 W`):** `do_algorithm()` broke out on `ALG_NOT_READY` / `ALG_DONE` from `PE5` instead of falling through to `mtk_pd` on fixed-PDO 9V chargers. In addition, `mt6789.dts` set `enable-inductor-protect = <1>` (which `/delete-property/` inside a `/plugin/` DTBO overlay cannot erase), clamping 9V PD input current to `1.5 A`, while `upm6922_charger.c` lacked `.get_mivr` / `.get_mivr_state` callbacks and buck-efficiency compensation in `IBUS`.
  3. **Disabled `UPM6722` 2:1 PPS Direct Charge (`PE5`, up to `~23 W`) & Q25 OVP ceiling:** `q30_v1_factory.dts` missed `charger_configuration = <2>` (`DIVIDER_CHARGER`), kept Q25's `4,510 / 4,525 mV` `UPM6722` battery OVP thresholds (below P26's `4,530 mV` Li-HV CV target), and aborted `PE5` during screen-on charging due to `UPM6922`'s gauge-derived `IBUS` sign check.
  4. **C driver safety bugs in `upm6922_charger.c` & `upm6722.c`:** Reversed `<` / `>` comparison setting `960 mA` precharge instead of `180 mA` below `3.0 V`, wrong register variable in `get_chargevolt` / `set_boost_current`, an unbalanced double `mutex_unlock(&upm->adc_lock)`, and `power_supply` refcount leaks.
- **Fix ([`patches/kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch`](patches/kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch)):**
  - Resolves all six charger bottlenecks while **leaving every thermal protection (`thermal.conf` `[40, 42, 45, 56 °C]`, JEITA curves) and battery CV (`4.53 V`) 100% untouched**. Using `UPM6722`'s ~97%-efficient 2:1 switched-capacitor path on PPS chargers also reduces charging IC heat dissipation compared to 9V→4.5V buck conversion.

### 2. Audio & Dual Smart-PA — Complete Zinwa `20261212` Calibration *(New in `20261227`)*
- **Root cause:** Upstream P26 vendor blobs enabled `VIR_SCENE_CUSTOMIZATION_SUPPORT="yes"` in `AudioParamOptions_vext.xml` (causing MediaTek's AudioHAL to query `"Default,Music"` / `"Default,Ring"` scenes), **but left five P26 `20261212` audio files behind on Q25's older `mt6789-common` copies** (where AOSP's first-match-wins `PRODUCT_COPY_FILES` inheritance also shadowed device overrides):
  1. `vendor/firmware/ocs72xxx_cf.bin`: Updated dual `OCA72390` Smart-PA firmware (`CPOVP 0x06→0x08`, `GAIN 0x0a→0x0c`, `AGC3` headroom, plus 5-step battery-SOC brownout protection `0 / -2 / -3 / -5 / -6 dB`).
  2. `PlaybackACF_AudioParam.xml` & `PlaybackDRC_AudioParam.xml`: Restored `"Default,Music,Speaker"` 2nd-order 300 Hz HPF and `"Default,Music"` / `"Default,Ring"` 8-band DRC/limiter curves so AudioHAL no longer falls back to empty filter profiles.
  3. `SpeechVol_AudioParam.xml` & `RingbackVol_AudioParam.xml`: Restored Zinwa's `+4 dB` top earpiece (`RCV`) voice-call and ringback gain table across NB/WB/SWB.
- **Patches:** [`device-xelex-P26-0004-audio-20261212-calibration.patch`](patches/device-xelex-P26-0004-audio-20261212-calibration.patch), [`device-xelex-mt6789-common-0002-audio-move-device-specific.patch`](patches/device-xelex-mt6789-common-0002-audio-move-device-specific.patch), [`vendor-xelex-P26-0001-audio-20261212-calibration.patch`](patches/vendor-xelex-P26-0001-audio-20261212-calibration.patch), [`vendor-xelex-mt6789-common-0001-drop-p26-overridden-audio.patch`](patches/vendor-xelex-mt6789-common-0001-drop-p26-overridden-audio.patch).

### 3. Kernel / DTBO — Official Zinwa `20261212` Battery Gauge (`3,860 mAh`) & `4.53V` Li-HV Calibration
- Restores P26's `3,860 mAh` (`3,900 mAh` nominal) coulomb-counter tables (`g_Q_MAX`, `g_Q_MAX_H_CURRENT`), all six 100-point thermal OCV/resistance curves (`battery0_profile_t0..t5`), and `4.53 V` constant-voltage regulation (`&charger`, `&upm6922_chg`, `&pe5`) from Zinwa's `20261212` `dtbo.img`, replacing the old Q25 `2,951 mAh / 4.44 V` prototype table while preserving LineageOS's Synaptics `touch_display` and `touch_kbd` nodes.
- Patch: [`kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch`](patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch).

### 4. Android Power Profile — Real Helio G99 (`MT6789`) 6+2 CPU Topology & `3,900 mAh` Capacity
- Fixes malformed XML in `mt6789-common` and replaces the `1,000 mAh` placeholder with real `MT6789` OPPs (**`6× Cortex-A55` [`500–2000 MHz`] + `2× Cortex-A76` [`725–2200 MHz`]**) and `battery.capacity = 3900` on P26.
- Patches: [`device-xelex-mt6789-common-0001-power-profile-mt6789.patch`](patches/device-xelex-mt6789-common-0001-power-profile-mt6789.patch), [`device-xelex-P26-0002-overlay-power-profile-3900mAh.patch`](patches/device-xelex-P26-0002-overlay-power-profile-3900mAh.patch).

### 5. SELinux Wakeup & Dynamic Dual-Band Wi-Fi Selection
- **SELinux:** Labels `synaptics_dsx.0/wakeup` as `u:object_r:sysfs_wakeup:s0` (`0` `system_suspend` AVC denials) — [`device-xelex-P26-0001-sepolicy-synaptics-wakeup.patch`](patches/device-xelex-P26-0001-sepolicy-synaptics-wakeup.patch).
- **Wi-Fi:** Enables `config_wifiNetworkSelectionSetTargetBssid = true` in `WifiResDevice` with native `-77 / -80 dBm` 5 GHz thresholds so Android locks onto 5 GHz (`802.11ac` 80 MHz) when strong and falls back to 2.4 GHz when weak — [`device-xelex-P26-0003-P1-WifiResDevice-5GHz-selection.patch`](patches/device-xelex-P26-0003-P1-WifiResDevice-5GHz-selection.patch).

### 6. Local Persistent Diagnostic Ring Buffer (`logpersistd`)
- Local 32 MB circular `logpersistd` (`logcatd` + `ro.logd.kernel=true`, **100% offline — zero network telemetry**) for reliable bug triage across reboots via [`tools/collect-p26-logs.sh`](tools/collect-p26-logs.sh).

---

## Installation & Upgrade Instructions

> **Signing Keys (`/O=P26-Community/OU=LineageOS/CN=Zinwa-P26`):**
> - **Upgrading from an earlier `P26-Community` release (such as `v24.0-20261225`)?** **No data wipe is needed.** Simply dirty-flash via `adb sideload` (Section A below).
> - **Switching from Zinwa Stock OS or Official LineageOS for the first time?** A one-time **Clean Flash (`Format data` in Recovery)** is **mandatory** due to Android key signature verification (Section B or C below).

### A. Dirty-Flash Upgrade from `P26-Community` `v24.0-20261225` (Keeps All Data)
1. Verify checksums (`sha256sum -c SHA256SUMS.txt`).
2. Reboot into Lineage Recovery (`adb reboot recovery`).
3. Tap **Apply update** → **Apply from ADB**, then run:
   ```bash
   adb sideload lineage-24.0-20261227-UNOFFICIAL-P26.zip
   ```
4. After `Step 2/2` completes, tap **Reboot system now**.

### B. First-Time Install from Official LineageOS 24.0 (Clean Flash)
1. Back up your personal data and verify SHA-256 checksums (`sha256sum -c SHA256SUMS.txt`).
2. Reboot into Lineage Recovery (`adb reboot recovery`).
3. Tap **Factory reset** → **Format data / factory reset** → **Format data**.
4. Return to main menu: **Apply update** → **Apply from ADB**, then run:
   ```bash
   adb sideload lineage-24.0-20261227-UNOFFICIAL-P26.zip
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
   adb sideload lineage-24.0-20261227-UNOFFICIAL-P26.zip
   ```
4. Tap **Reboot system now**.

---

## Reporting Issues / Collecting Logs

Connect your P26 with USB debugging enabled and run:

```bash
chmod +x tools/collect-p26-logs.sh
./tools/collect-p26-logs.sh
```

Attach the resulting `.tar.gz` bundle to a GitHub Issue along with charger model / cable type (for charging feedback) or steps to reproduce.

---

## Source Code & GPLv2 Compliance

All builds are compiled from the official LineageOS 24.0 open-source repositories with the complete patch stack in [`patches/`](patches/) (initial hardware patches submitted upstream to Official LineageOS Gerrit under [`topic:p26-fixes`](https://review.lineageos.org/q/topic:p26-fixes)):
- Kernel base: [`LineageOS/android_kernel_xelex_mt6789`](https://github.com/LineageOS/android_kernel_xelex_mt6789) (`lineage-24.0`, base commit `d2ef5045bfc199f1b2326b859b4386c243c5533c`) + [`kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch`](patches/kernel-xelex-mt6789-0001-p26-battery-charger-20261212.patch) + [`kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch`](patches/kernel-xelex-mt6789-0002-power-supply-p26-usbc-pd-pps-charging-fixes.patch) (GPL-2.0)
- Device trees: [`LineageOS/android_device_xelex_P26`](https://github.com/LineageOS/android_device_xelex_P26) (`44cd08238`) & [`LineageOS/android_device_xelex_mt6789-common`](https://github.com/LineageOS/android_device_xelex_mt6789-common) (`5d12ee1d4`) (Apache-2.0)
