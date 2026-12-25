#!/usr/bin/env bash
# Collect a complete offline diagnostic bundle from a Zinwa P26 running LineageOS 24.0 (userdebug)
set -euo pipefail

SERIAL="${1:-}"
ADB_ARGS=()
if [ -n "$SERIAL" ]; then
  ADB_ARGS=(-s "$SERIAL")
fi

TS="$(date -u '+%Y%m%d-%H%M%SZ')"
OUT_DIR="${PWD}/p26-diag-${TS}"
mkdir -p "$OUT_DIR"

echo "=== Collecting Zinwa P26 diagnostics into $OUT_DIR ==="
adb "${ADB_ARGS[@]}" wait-for-device

# Attempt adb root if "Rooted debugging" is enabled in Developer Options
adb "${ADB_ARGS[@]}" root >/dev/null 2>&1 || true
sleep 1

adb "${ADB_ARGS[@]}" shell getprop > "$OUT_DIR/getprop.txt"
adb "${ADB_ARGS[@]}" shell 'for ps in /sys/class/power_supply/*; do echo "=== $ps ==="; cat "$ps/uevent" 2>/dev/null || true; done' > "$OUT_DIR/power_supply_uevent.txt" || true
adb "${ADB_ARGS[@]}" shell "dmesg" > "$OUT_DIR/dmesg.txt" 2>/dev/null || true
adb "${ADB_ARGS[@]}" shell "ls -la /sys/fs/pstore && head -n 5000 /sys/fs/pstore/*" > "$OUT_DIR/pstore_ramoops.txt" 2>/dev/null || true
adb "${ADB_ARGS[@]}" shell "logcat -b all -d" > "$OUT_DIR/logcat_live_all.txt" || true
adb "${ADB_ARGS[@]}" shell "cmd wifi status ; dumpsys wifi" > "$OUT_DIR/wifi_dumpsys.txt" || true
adb "${ADB_ARGS[@]}" shell "dumpsys batterystats" > "$OUT_DIR/batterystats.txt" || true
adb "${ADB_ARGS[@]}" shell "dumpsys power" > "$OUT_DIR/power.txt" || true
adb "${ADB_ARGS[@]}" shell "cat /sys/kernel/debug/wakeup_sources 2>/dev/null" > "$OUT_DIR/wakeup_sources.txt" || true

# Pull the persistent circular logpersistd ring buffer (/data/misc/logd) that survives reboots
mkdir -p "$OUT_DIR/logpersist_ringbuffer"
adb "${ADB_ARGS[@]}" pull /data/misc/logd "$OUT_DIR/logpersist_ringbuffer/" >/dev/null 2>&1 || \
  echo "(Note: enable 'Rooted debugging' in Developer Options if you also want /data/misc/logd pulled)"

tar -czf "${OUT_DIR}.tar.gz" -C "$(dirname "$OUT_DIR")" "$(basename "$OUT_DIR")"
echo "=== Done: diagnostic archive saved to ${OUT_DIR}.tar.gz ==="
