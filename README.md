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
xcodegen generate --spec project.yml --project BatteryScope.xcodeproj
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

The signed `.ipa` lands in `build/`.

## Automated release

Pushing a tag like `v1.0.0` triggers `.github/workflows/release.yml` on a macOS runner. It generates the Xcode project, imports your signing material, archives the app, exports `BatteryScope.ipa`, creates the GitHub Release for that tag and uploads the IPA.

Add these repository secrets first (Settings → Secrets and variables → Actions):

| Secret | Value |
| --- | --- |
| `P12_BASE64` | Base64 of your `.p12` certificate (`base64 < cert.p12`) |
| `P12_PASSWORD` | Certificate password |
| `PROFILE_BASE64` | Base64 of your `.mobileprovision` profile |
| `PROFILE_NAME` | The profile's **Name** field, not the filename |
| `TEAM_ID` | Your Apple Developer Team ID |
| `KEYCHAIN_PASSWORD` | Optional; any temporary password if omitted |

Optional repository variable: `BUNDLE_ID` (defaults to `com.signhub.batteryscope`).

Then:

```bash
git tag v1.0.0
git push origin v1.0.0
```

## Notes

- This is a diagnostic tool for your own devices. Battery health values may differ slightly from Settings because Apple may apply additional heuristics.
- Private IOKit keys can change between iOS versions. If a field shows `—`, check the **Raw IOKit properties** disclosure to see which keys are actually available on your device, and add a candidate name to `IOKitBridge.m` if needed.
- This app will not pass App Store review because it reads private IOKit data. That is intentional.
