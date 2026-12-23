#!/bin/bash
# Take the App Store screenshots on an iPhone simulator (Tests/Screenshots): the date in Control Center,
# on the Home Screen, and the app itself.
# Arguments: which iPhone, as a regular expression on the simulator's name ("Pro Max$" for the large display,
# "Pro$" for the medium display, the one App Store Connect requires), and the language (ja or en).
# Output: build/screenshots/*.png (named after the attachments, e.g. 01-control-center.png)
set -euo pipefail

DEVICE_PATTERN="${1:?Pass a pattern for the simulator name, such as "Pro Max$"}"
LANGUAGE="${2:?Pass ja or en}"
case "$LANGUAGE" in
  ja) LOCALE=ja_JP ;;
  en) LOCALE=en_US ;;
  *) echo "::error::Unknown language: $LANGUAGE"; exit 1 ;;
esac

# The newest iOS runtime on which an iPhone matching the pattern exists or can be created. General runtimes
# (such as "...iOS-27-2") come first; a device-specific one (such as "...iOS-27-2-iPhone19-4") is used only when
# no general runtime supports the device (as for iPhone Duo)
runtimes=$(xcrun simctl list runtimes available -j)
devices=$(xcrun simctl list devices available -j)
candidates=$(echo "$runtimes" | jq -r '[.runtimes[] | select(.platform == "iOS")]
  | sort_by([(.identifier | test("iOS-[0-9]+-[0-9]+$") | not), (.version | split(".") | map(-tonumber))]) | .[].identifier')
UDID=""
for runtime in $candidates; do
  UDID=$(echo "$devices" | jq -r --arg rt "$runtime" --arg p "$DEVICE_PATTERN" '.devices[$rt] // [] | map(select(.name | test("^iPhone.* " + $p))) | last | .udid // empty')
  if [ -n "$UDID" ]; then echo "Runtime: $runtime (existing simulator)"; break; fi
  devicetype=$(echo "$runtimes" | jq -r --arg rt "$runtime" --arg p "$DEVICE_PATTERN" '.runtimes[] | select(.identifier == $rt) | .supportedDeviceTypes
    | map(select(.name | test("^iPhone.* " + $p))) | last | .identifier // empty')
  if [ -n "$devicetype" ]; then
    echo "Runtime: $runtime, creating a simulator: $devicetype"
    UDID=$(xcrun simctl create "Screenshots" "$devicetype" "$runtime")
    break
  fi
done
[ -n "$UDID" ] || {
  echo "::error::No iPhone matching \"$DEVICE_PATTERN\" on any runtime"
  echo "$runtimes" | jq -r '.runtimes[] | select(.platform == "iOS") | .identifier + ": " + ([.supportedDeviceTypes[].name] | join(", "))'
  exit 1
}
xcrun simctl list devices | grep "$UDID"

destination=(-project Datepeek.xcodeproj -scheme Screenshots -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath build/DerivedData)
mkdir -p build
xcodebuild build-for-testing "${destination[@]}" -resultBundlePath build/screenshots-build.xcresult 2>&1 \
  | grep -E "error:|BUILD (SUCCEEDED|FAILED)" || true
[ -d build/DerivedData/Build/Products/Debug-iphonesimulator ] || { echo "::error::build-for-testing failed"; exit 1; }

xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
# Control Center and the Home Screen follow the simulator's own language, which takes a restart
xcrun simctl spawn "$UDID" defaults write -g AppleLanguages -array "$LANGUAGE"
xcrun simctl spawn "$UDID" defaults write -g AppleLocale -string "$LOCALE"
xcrun simctl shutdown "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b >/dev/null
# A clean status bar (Apple's usual 9:41, full battery and signal)
xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --operatorName '' --batteryState discharging --batteryLevel 100

# The simulator sometimes fails to launch the app ("did not return a process handle"); run the test again once then
xcodebuild test-without-building "${destination[@]}" -retry-tests-on-failure -test-iterations 2 \
  -resultBundlePath build/screenshots.xcresult 2>&1 \
  | grep -E "Test (Case|Suite)|error|XCTAssert" || true

rm -rf build/attachments build/screenshots
mkdir -p build/screenshots
xcrun xcresulttool export attachments --path build/screenshots.xcresult --output-path build/attachments
# Rename the exported files after the attachment names
jq -r '.[].attachments[] | [.exportedFileName, .suggestedHumanReadableName] | @tsv' build/attachments/manifest.json \
  | while IFS=$'\t' read -r file name; do
      # Only what this test named (such as "01-control-center"), not Xcode's own attachments
      base="${name%%_*}"
      base="${base%.*}"
      if [[ "$base" =~ ^[0-9][0-9]-[a-z-]+$ ]]; then cp "build/attachments/$file" "build/screenshots/$base.${file##*.}"; fi
    done
ls -l build/screenshots
# A failed test does not stop the script above, so that its pictures are exported too
for name in 01-control-center 02-home-screen 03-app; do
  [ -f "build/screenshots/$name.png" ] || { echo "::error::$name.png was not taken"; missing=1; }
done
[ -z "${missing:-}" ]
