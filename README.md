<div align="center">
  <img src="BatteryScope/Resources/Assets.xcassets/AppIcon.appiconset/Icon.png" width="128" alt="BatteryScope app icon" />
  <h1>BatteryScope</h1>
  <p><strong>Battery health, live telemetry, and system diagnostics for iPhone.</strong></p>
  <p>
    <img alt="iOS 16+" src="https://img.shields.io/badge/iOS-16.0%2B-000000?logo=apple&logoColor=white" />
    <img alt="Swift 5" src="https://img.shields.io/badge/Swift-5.0-F05138?logo=swift&logoColor=white" />
    <img alt="Release" src="https://img.shields.io/github/v/release/suleyman13900/BatteryScope?display_name=tag&sort=semver" />
    <img alt="Build" src="https://img.shields.io/github/actions/workflow/status/suleyman13900/BatteryScope/build-release.yml?branch=main&label=build" />
    <img alt="Downloads" src="https://img.shields.io/github/downloads/suleyman13900/BatteryScope/total?color=blue" />
  </p>
  <p>
    <a href="https://github.com/suleyman13900/BatteryScope/releases/download/v1.0.0/BatteryScope-1.0.0.ipa"><strong>Download the prebuilt IPA</strong></a>
    &nbsp;·&nbsp;
    <a href="https://github.com/suleyman13900/BatteryScope/releases/tag/v1.0.0">Release notes</a>
    &nbsp;·&nbsp;
    <a href="https://github.com/suleyman13900/BatteryScope/issues">Report an issue</a>
  </p>
</div>

> [!IMPORTANT]
> The release IPA is **unsigned**. Sign it with your own Apple development certificate before installing it on an iPhone. No jailbreak, private entitlement, or App Store account is required.

## Contents

- [Overview](#overview)
- [At a glance](#at-a-glance)
- [Download](#download)
- [What it shows](#what-it-shows)
- [Compatibility](#compatibility)
- [How it works](#how-it-works)
- [Privacy](#privacy)
- [Install from the release](#install-from-the-release)
- [Build from source](#build-from-source)
- [Release pipeline](#release-pipeline)
- [Project structure](#project-structure)
- [Troubleshooting](#troubleshooting)
- [FAQ](#faq)
- [Contributing](#contributing)
- [Disclaimer](#disclaimer)

## Overview

BatteryScope is a SwiftUI diagnostic app that reads the battery values Apple exposes to apps, plus deeper telemetry from the private IOKit `IOPMPowerSource` service. It is built for sideloading, not for the App Store.

The app is designed to stay useful across iOS versions: private keys are probed at runtime, unsupported fields fall back to an em dash, and the raw IOKit dump is always available for inspection.

## At a glance

| | |
|---|---|
| **Platform** | iPhone, arm64 |
| **Minimum iOS** | 16.0 |
| **Designed for** | iOS 16 through iOS 27 |
| **Built with** | SwiftUI, IOKit runtime bridge |
| **Distribution** | Unsigned IPA for sideloading |
| **Jailbreak required** | No |
| **Private entitlements** | None |
| **Data leaves device** | No |
| **App Store** | Not intended |

## Download

### [⬇ BatteryScope-1.0.0.ipa](https://github.com/suleyman13900/BatteryScope/releases/download/v1.0.0/BatteryScope-1.0.0.ipa)

The IPA is built by GitHub Actions and attached to the [`v1.0.0` release](https://github.com/suleyman13900/BatteryScope/releases/tag/v1.0.0). You do not need Xcode or XcodeGen to download it.

| Release detail | Value |
|---|---|
| File | `BatteryScope-1.0.0.ipa` |
| Size | 138,608 bytes |
| SHA-256 | `A0C59CF808EF82C597D21D16C11270A766F1287DE4D8E3FD51BF709C0FDD7D65` |
| Architecture | arm64 |
| Minimum iOS | 16.0 |
| Bundle ID | `com.signhub.batteryscope` |
| Signing | Unsigned |
| Entitlements | None |

> [!NOTE]
> Downloading and building are handled for you. **Signing is still required** before iOS will install the IPA.

## What it shows

| Section | Details |
|---|---|
| **Battery health** | Maximum Capacity %, estimated condition, cycle count, design capacity, current max capacity, raw health flag, serial number, firmware version, battery type, chemistry |
| **Live telemetry** | Public charge level, IOKit charge, charging state, power source, voltage, current, power, temperature in °C/°F, battery installed, external/USB/wireless/MagSafe status, raw time remaining |
| **System context** | Thermal state, Low Power Mode, uptime, device name, model identifier, iOS version and build, storage, RAM, brightness, network path |
| **Raw data** | Full IOKit property dump with searchable key/value rows |
| **Export** | JSON and CSV reports through the system share sheet |
| **Live updates** | Auto-refresh every 2 seconds plus pull-to-refresh |

### Battery health

- Reads `MaximumCapacityPercent` when available.
- Falls back to `RawMaxCapacity / DesignCapacity` when the direct percentage is unavailable.
- Shows `Normal`, `Reduced`, or `Service Recommended`, marked **estimated** unless a raw health flag is reported.
- Includes cycle count, design capacity, current maximum capacity, and raw battery identity fields.

### Live telemetry

- Shows both the public `UIDevice` charge level and the IOKit charge value.
- Detects charging state and source: USB, Wireless, MagSafe, Connected, or Unplugged.
- Displays voltage, current, calculated power, and temperature.
- Includes raw time-remaining data when the device reports it.

### System context

- Thermal state, Low Power Mode, and uptime.
- Device name, model identifier, iOS version, and build number.
- Free/total storage, physical memory, screen brightness, and network path.
- Battery monitoring status.

## Compatibility

| Requirement | Support |
|---|---|
| iOS | 16.0 through 27.x |
| Devices | iPhone only |
| Architecture | arm64 |
| Build toolchain | Xcode 15+ recommended; release built with Xcode 16.4 |
| Project generation | XcodeGen 2.44.1 |
| Signing | Any normal Apple development certificate |
| Sideloading | Standard IPA signing/sideloading workflow |

Private IOKit keys can change between iOS releases. BatteryScope probes multiple candidate names for each metric and degrades to an em dash instead of crashing when a key is missing.

## How it works

```mermaid
flowchart LR
    UI[SwiftUI dashboard] --> VM[ContentViewModel]
    VM --> Reader[BatteryReader]
    Reader --> Public[UIDevice / ProcessInfo / NWPathMonitor]
    Reader --> Bridge[IOKitBridge.m]
    Bridge --> IOKit[IOPMPowerSource]
    Reader --> Export[JSON + CSV export]
    IOKit --> Raw[Raw property dump]
    Raw --> UI
```

BatteryScope uses two data layers:

| Layer | Purpose |
|---|---|
| **Public Apple APIs** | Charge level, charging state, thermal state, Low Power Mode, device information, storage, memory, brightness, and network path |
| **Private IOKit bridge** | Battery health, cycle count, capacity values, voltage, current, temperature, charger details, and raw battery properties |

`IOKitBridge.m` resolves `IOServiceMatching`, `IOServiceGetMatchingService`, `IORegistryEntryCreateCFProperty`, and `IOObjectRelease` at runtime with `dlopen`/`dlsym`. The app does not link directly against a private framework and does not request private entitlements.

Apple does not expose its exact “Normal / Service Recommended” wording to third-party apps. BatteryScope shows the real on-device numbers and clearly labels the estimated condition.

## Privacy

- **No analytics.**
- **No tracking.**
- **No account required.**
- **No app network requests.**
- Battery data is read locally and stays on the device.
- Reports are written to a temporary folder and shared only when you tap the export button.

`NWPathMonitor` is used only to display the current network path in the System section. It does not send data anywhere.

## Install from the release

1. Download [`BatteryScope-1.0.0.ipa`](https://github.com/suleyman13900/BatteryScope/releases/download/v1.0.0/BatteryScope-1.0.0.ipa).
2. Sign the IPA with your own Apple development certificate using your normal sideloading tool (for example SignHub).
3. Install the signed IPA on your iPhone.
4. If iOS asks, trust the developer certificate in **Settings → General → VPN & Device Management**.
5. Open BatteryScope.

> [!WARNING]
> An unsigned IPA will not install directly. It must be signed first.

## Build from source

### Prerequisites

- macOS with Xcode 15 or newer
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.44.1 or newer
- An Apple development team for device builds

### Generate and open the project

```bash
brew install xcodegen
git clone https://github.com/suleyman13900/BatteryScope.git
cd BatteryScope
xcodegen generate --spec project.yml
open BatteryScope.xcodeproj
```

In Xcode:

1. Select the **BatteryScope** target.
2. Open **Signing & Capabilities**.
3. Choose your Team.
4. Change the bundle identifier if needed (`com.signhub.batteryscope` is the default).
5. Select your iPhone and press **Run**.

### Command-line archive

Edit `ExportOptions.plist` and replace `YOUR_TEAM_ID`, then run:

```bash
./build.sh
```

The script creates an archive and exports the IPA under `build/`.

Or run the steps manually:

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

## Release pipeline

The release is produced by [`.github/workflows/build-release.yml`](.github/workflows/build-release.yml):

- Runs on a GitHub-hosted macOS Intel runner.
- Installs XcodeGen 2.44.1.
- Generates `BatteryScope.xcodeproj` from `project.yml`.
- Builds with code signing disabled.
- Packages `Payload/BatteryScope.app` into `BatteryScope-<version>.ipa`.
- Uploads the IPA to the matching GitHub release.

The workflow is intentionally **unsigned** and contains no signing secrets. Sign the downloaded IPA with your own certificate before installing it.

Manual run:

```bash
gh workflow run build-release.yml \
  -f tag=v1.0.0 \
  -f runner=macos-26-intel
```

## Project structure

```text
.
├── BatteryScope/
│   ├── BatteryScopeApp.swift
│   ├── ContentView.swift
│   ├── ContentViewModel.swift
│   ├── BatteryScope-Bridging-Header.h
│   ├── Models/
│   │   ├── BatteryReader.swift
│   │   ├── BatterySnapshot.swift
│   │   ├── IOKitBridge.h
│   │   └── IOKitBridge.m
│   ├── Utilities/
│   │   ├── BatteryExporter.swift
│   │   └── NetworkMonitor.swift
│   ├── Views/
│   │   ├── CapacityRing.swift
│   │   ├── ConditionPill.swift
│   │   ├── InfoRow.swift
│   │   ├── RawDumpView.swift
│   │   ├── SectionCard.swift
│   │   └── ShareSheet.swift
│   └── Resources/
│       ├── Assets.xcassets
│       ├── BatteryScope.entitlements
│       └── Info.plist
├── .github/workflows/build-release.yml
├── project.yml
├── generate.sh
├── build.sh
├── ExportOptions.plist
└── README.md
```

## Troubleshooting

| Problem | Fix |
|---|---|
| `xcodegen: command not found` | Run `brew install xcodegen`. |
| Xcode signing error | Set your Team in **Signing & Capabilities** and use a unique bundle identifier if needed. |
| IPA will not install | Sign the IPA first; unsigned IPA files are not installable. |
| A battery field shows `—` | The current iOS/device does not expose that key. Check **Raw IOKit properties** to inspect available keys. |
| Health condition differs from Settings | Apple does not publish its exact condition wording to apps; BatteryScope labels its condition as estimated. |
| Build queue is slow | macOS GitHub-hosted runners can be busy. The workflow supports `macos-26-intel` and `macos-15-intel`. |

## FAQ

**Does BatteryScope require a jailbreak?**  
No. It uses public iOS APIs plus runtime-resolved IOKit symbols.

**Does it need private entitlements?**  
No. The app requests no special entitlements.

**Why is the IPA unsigned?**  
Signing requires your Apple certificate and provisioning profile. The repository intentionally ships an unsigned build so users can sign it with their own credentials.

**Will it work on iOS 27?**  
The app targets iOS 16 and probes multiple private key names for newer releases. If Apple removes a key, that field falls back to `—` instead of crashing.

**Does it upload my battery data?**  
No. Everything is read and exported locally.

**Can it be published on the App Store?**  
No. It reads private IOKit data, which is not permitted by App Store review.

## Contributing

Issues and pull requests are welcome. When reporting a problem, include:

- iPhone model
- iOS version and build number
- The affected field or screen
- The relevant keys from the **Raw IOKit properties** section

Please do not commit signing certificates, provisioning profiles, or other credentials.

## Disclaimer

BatteryScope is an independent diagnostic tool and is not affiliated with Apple. Private IOKit behavior is undocumented and may change without notice. Use the app at your own risk, and do not rely on it for safety-critical decisions.

## Acknowledgements

- [XcodeGen](https://github.com/yonaskolb/XcodeGen) for project generation
- Apple’s public UIKit, SwiftUI, Foundation, Network, and IOKit interfaces
- Everyone testing BatteryScope across different iPhone models and iOS releases
