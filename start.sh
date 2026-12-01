#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/.env" ]; then
    set -a
    # shellcheck disable=SC1091
    source "$SCRIPT_DIR/.env"
    set +a
fi

# Detect the active USB tethering interface and IP (ignores lo, tailscale0, docker, virbr, br-)
read -r USB_IFACE USB_IP < <(ip -4 -br addr | awk '$1 !~ /^(lo|tailscale0|docker|virbr|br-)/ && $3 != "" {split($3, a, "/"); print $1, a[1]; exit}')

if [ -z "${USB_IP:-}" ]; then
    echo "Error: No USB tethering IP found. Turn on USB Tethering on your phone first."
    exit 1
fi

echo "========================================"
echo "  Interface:      $USB_IFACE"
echo "  Audio Share IP: $USB_IP"
echo "  Port:           65530"
echo "========================================"

PKG="io.github.mkckr0.audio_share_app"
ACTIVITY="$PKG/.ui.MainActivity"
ADB_SERIAL="${ADB_SERIAL:-}"

# Verified UI coordinates (1080x2400) from uiautomator dump:
#   Host EditText: bounds [44,753][723,941]  -> center (383, 847)
#   Play Button:   bounds [430,985][650,1205] -> center (540, 1095)
HOST_X=383
HOST_Y=847
PLAY_X=540
PLAY_Y=1095

ADB_CMD=()
if command -v adb >/dev/null 2>&1; then
    if [ -n "$ADB_SERIAL" ] && [ "$(adb -s "$ADB_SERIAL" get-state 2>/dev/null)" = "device" ]; then
        ADB_CMD=(adb -s "$ADB_SERIAL")
    elif [ "$(adb get-state 2>/dev/null)" = "device" ]; then
        ADB_CMD=(adb)
    fi
fi

if [ "${#ADB_CMD[@]}" -gt 0 ]; then
    # Wake screen and unlock if locked
    "${ADB_CMD[@]}" shell input keyevent KEYCODE_WAKEUP
    sleep 0.4
    IS_LOCKED=$("${ADB_CMD[@]}" shell "dumpsys window | grep -m1 'isKeyguardShowing=' | grep -oE 'true|false'" 2>/dev/null || true)
    if [ "$IS_LOCKED" = "true" ]; then
        "${ADB_CMD[@]}" shell wm dismiss-keyguard 2>/dev/null || true
        sleep 0.5
        if [ -n "${PIN:-}" ]; then
            "${ADB_CMD[@]}" shell input text "$PIN"
            sleep 0.2
            "${ADB_CMD[@]}" shell input keyevent KEYCODE_ENTER
            sleep 0.6
            echo "  [ADB] Unlocked phone"
        else
            echo "  [ADB] Warning: Phone is locked and PIN is not set in .env" >&2
        fi
    fi

    # Stop any stale session and open Audio Share on the Home tab
    "${ADB_CMD[@]}" shell am force-stop "$PKG"
    "${ADB_CMD[@]}" shell am start -n "$ACTIVITY" >/dev/null
    sleep 1.0

    # Tap Host field, clear existing IP, and enter the detected USB IP
    "${ADB_CMD[@]}" shell input tap "$HOST_X" "$HOST_Y"
    sleep 0.3
    "${ADB_CMD[@]}" shell input keyevent KEYCODE_MOVE_END $(printf 'KEYCODE_DEL %.0s' {1..30})
    "${ADB_CMD[@]}" shell input text "$USB_IP"
    echo "  [ADB] Set Host IP to $USB_IP in Audio Share"

    # Wait until as-cmd is listening on port 65530, then tap Play
    (
        for _ in $(seq 1 30); do
            if ss -lntu 2>/dev/null | grep -q ":65530"; then
                break
            fi
            sleep 0.2
        done
        sleep 0.2
        "${ADB_CMD[@]}" shell input tap "$PLAY_X" "$PLAY_Y"
        echo "  [ADB] Tapped Play on phone"
        sleep 0.5
        "${ADB_CMD[@]}" shell input keyevent KEYCODE_APP_SWITCH
        sleep 0.6
        "${ADB_CMD[@]}" shell input swipe 540 1400 540 300 200
        sleep 0.5
        "${ADB_CMD[@]}" shell input keyevent KEYCODE_POWER
        echo "  [ADB] Swiped app away from Recents and turned screen off"
    ) &
else
    echo "  [ADB] Warning: Authorized device not found; skipping phone automation." >&2
fi

# Run natively on the USB interface for zero-delay audio
exec ~/Applications/audio-share/as-cmd -b "$USB_IP"
