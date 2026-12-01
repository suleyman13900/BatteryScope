# BatteryScope

An iOS app that reads battery health and telemetry directly on the device. Built for sideloading with a normal Apple development certificate — no private entitlements, no jailbreak, no App Store.

## What it shows

**Battery Health**
- Maximum Capacity % (from `MaximumCapacityPercent`, or derived from `RawMaxCapacity / DesignCapacity`)
- Condition badge — `Normal`, `Reduced`, `Service Recommended`, with an **estimated** label unless a raw health flag is reported
- Cycle count
- Design capacity and current maximum capacity (mAh)
- Raw health flag, serial number, firmware version, battery type, chemistry

**Live Telemetry**
- Charge level (public `UIDevice`) and IOKit charge
- Charging state and detected source (USB / Wireless / MagSafe / Connected / Unplugged)
- Voltage, current, power, temperature (°C / °F)
- Battery installed, charging, external/USB/wireless/MagSafe connected
- Raw time-remaining value when present

**System Context**
- Thermal state, Low Power Mode, uptime
- Device name, model identifier, iOS version + build
- Storage free/total, RAM, brightness, network path

**Extras**
- Raw IOKit property dump
- JSON + CSV export via the system share sheet
- Auto-refresh every 2 seconds and pull-to-refresh

## How it works

The public frameworks provide charge level, charging state, thermal state, Low Power Mode and device info. The deeper health values come from the private IOKit `IOPMPowerSource` service. `IOKitBridge.m` resolves `IOServiceMatching`, `IOServiceGetMatchingService`, `IORegistryEntryCreateCFProperty` and `IOObjectRelease` at runtime with `dlopen`/`dlsym`, so the app does not link against a private framework or require special entitlements.

Apple does not expose its exact “Normal / Service Recommended” wording to third-party apps. BatteryScope displays the real on-device numbers and a clearly labelled estimate of the condition.

## iOS support

Deployment target is **iOS 16.0**. The code probes multiple key names per metric so it keeps working across iOS 16–27 as Apple renames or removes properties. Missing values degrade to an em dash instead of crashing.

## Build on macOS

You need Xcode 14+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
cd BatteryScope
xcodegen generate --spec project.yml
open BatteryScope.xcodeproj
```

In Xcode:

1. Select the **BatteryScope** target.
2. Under **Signing & Capabilities**, choose your own Team and bundle identifier if needed (`com.signhub.batteryscope` by default).
3. Pick your iPhone as the destination and press **Run**, or **Product → Archive** and distribute the `.ipa` through your normal sideload flow.

### Command-line archive

Edit `ExportOptions.plist` and replace `YOUR_TEAM_ID`, then:

```bash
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
```

Xcode places the built app under `build/`; package and sign it with your own workflow.

## Releases

**Download the prebuilt IPA:** [BatteryScope-1.0.0.ipa](https://github.com/suleyman13900/BatteryScope/releases/download/v1.0.0/BatteryScope-1.0.0.ipa)

You do not need Xcode or XcodeGen to use the release. The IPA is built by GitHub Actions and attached to the `v1.0.0` release. It is **unsigned**, so sign it with your own certificate (for example with SignHub) before installing it on an iPhone.

## Notes

- This is a diagnostic tool for your own devices. Battery health values may differ slightly from Settings because Apple may apply additional heuristics.
- Private IOKit keys can change between iOS versions. If a field shows `—`, check the **Raw IOKit properties** disclosure to see which keys are actually available on your device, and add a candidate name to `IOKitBridge.m` if needed.
- This app will not pass App Store review because it reads private IOKit data. That is intentional.
