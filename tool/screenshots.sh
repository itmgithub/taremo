#!/usr/bin/env bash
# Makes the store screenshots in English with made-up example data
# (tool/screenshots/screenshot_app.dart), without alpha channel. Output:
# docs/screenshots/apple/en/ and docs/screenshots/google/en/.
#
#   tool/screenshots.sh                 # iPhone 6.9" and 6.3", iPad 13", Android
#                                       # phone and tablet
#   tool/screenshots.sh iphone63 ipad   # only these
#
# Needs the simulators/emulator named below (change them if yours differ).
set -euo pipefail
cd "$(dirname "$0")/.."

IPHONE="iPhone 18 Pro Max"          # 6.9", 1320 × 2868
IPHONE_63="iPhone 17"               # 6.3", 1206 × 2622 (App Store Connect)
IPAD="iPad Pro 13-inch (M5)"        # 13"  (App Store: required)
ANDROID_AVD="Pixel_10"
# The tablet: the same emulator with another screen, 9:16 as Play asks.
TABLET_SIZE="1440x2560"
TABLET_DENSITY=280

# adb and the emulator from the Android SDK, also when they are not on PATH.
ANDROID_SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export PATH="$PATH:$ANDROID_SDK/platform-tools:$ANDROID_SDK/emulator"

targets=("$@")
[ ${#targets[@]} -eq 0 ] && targets=(iphone iphone63 ipad android tablet)

# UDID of the first available simulator called $1.
simulator_udid() {
  xcrun simctl list devices available |
    grep -F "    $1 (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/'
}

run_driver() { # platform device name store
  SCREENSHOT_PLATFORM="$1" SCREENSHOT_DEVICE="$2" SCREENSHOT_NAME="$3" \
    SCREENSHOT_DIR="docs/screenshots/$4" \
    flutter drive \
    --target=tool/screenshots/screenshot_app.dart \
    --driver=tool/screenshots/screenshots_driver.dart \
    -d "$2"
}

shoot_ios() { # simulator-name file-prefix
  local udid
  udid=$(simulator_udid "$1")
  [ -n "$udid" ] || { echo "Simulator not found: $1" >&2; exit 1; }
  echo "== $1 ($udid)"
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl bootstatus "$udid" -b >/dev/null
  xcrun simctl ui "$udid" appearance light
  xcrun simctl status_bar "$udid" clear
  xcrun simctl status_bar "$udid" override --time "9:41" \
    --dataNetwork wifi --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 \
    --batteryState discharging --batteryLevel 100
  run_driver ios "$udid" "$2" apple
  xcrun simctl status_bar "$udid" clear
}

# Sets $serial to the running emulator; starts one if needed.
serial=""
start_emulator() {
  serial=$(adb devices | awk '/^emulator-[0-9]+\tdevice$/ {print $1; exit}')
  if [ -z "$serial" ]; then
    echo "== starting emulator $ANDROID_AVD"
    emulator \
      -avd "$ANDROID_AVD" -no-snapshot-save -no-boot-anim >/dev/null 2>&1 &
    adb wait-for-device
    until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do
      sleep 2
    done
    serial=$(adb devices | awk '/^emulator-[0-9]+\tdevice$/ {print $1; exit}')
  fi
}

shoot_android() { # file-prefix
  start_emulator
  echo "== $1 ($serial)"
  local demo=(adb -s "$serial" shell am broadcast -a com.android.systemui.demo)
  adb -s "$serial" shell cmd uimode night no >/dev/null
  adb -s "$serial" shell settings put global sysui_demo_allowed 1
  "${demo[@]}" -e command enter >/dev/null
  "${demo[@]}" -e command clock -e hhmm 0941 >/dev/null
  "${demo[@]}" -e command battery -e level 100 -e plugged false >/dev/null
  "${demo[@]}" -e command network -e wifi show -e level 4 -e fully true >/dev/null
  "${demo[@]}" -e command network -e mobile hide >/dev/null
  "${demo[@]}" -e command notifications -e visible false >/dev/null
  run_driver android "$serial" "$1" google
  "${demo[@]}" -e command exit >/dev/null
}

# Runs the Android screenshots on a tablet-sized screen, and always puts the
# emulator's own screen size back.
shoot_tablet() {
  start_emulator
  trap 'adb -s "$serial" shell wm size reset; adb -s "$serial" shell wm density reset' EXIT
  adb -s "$serial" shell wm size "$TABLET_SIZE"
  adb -s "$serial" shell wm density "$TABLET_DENSITY"
  sleep 3
  shoot_android android-tablet
  adb -s "$serial" shell wm size reset
  adb -s "$serial" shell wm density reset
  trap - EXIT
}

for target in "${targets[@]}"; do
  case "$target" in
    iphone) shoot_ios "$IPHONE" "iphone-6.9" ;;
    iphone63) shoot_ios "$IPHONE_63" "iphone-6.3" ;;
    ipad) shoot_ios "$IPAD" "ipad-13" ;;
    android) shoot_android android-phone ;;
    tablet) shoot_tablet ;;
    *) echo "Unknown target: $target (iphone, iphone63, ipad, android, tablet)" >&2; exit 1 ;;
  esac
done
dart run tool/store_assets/check.dart
echo "Screenshots in docs/screenshots/"
