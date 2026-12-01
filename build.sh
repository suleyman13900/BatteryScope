#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

if [ ! -d BatteryScope.xcodeproj ]; then
  ./generate.sh
fi

rm -rf build

xcodebuild -project BatteryScope.xcodeproj \
  -scheme BatteryScope \
  -configuration Release \
  -destination generic/platform=iOS \
  -archivePath build/BatteryScope.xcarchive \
  archive

xcodebuild -exportArchive \
  -archivePath build/BatteryScope.xcarchive \
  -exportPath build \
  -exportOptionsPlist ExportOptions.plist

echo "IPA written to build/BatteryScope.ipa"
