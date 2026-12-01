import Foundation
import UIKit
import Darwin
import CoreFoundation

/// Collects public UIDevice/ProcessInfo data plus private IOKit battery telemetry.
/// Everything degrades gracefully: if a private key is unavailable on a given
/// iOS version, that field simply shows an em dash.
final class BatteryReader {
    static let shared = BatteryReader()

    private init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        // Start the network observer once so System info is always available.
        _ = NetworkMonitor.shared
    }

    func snapshot() -> BatterySnapshot {
        let rawAny = IOKitBridge.powerSourceProperties()
        let rawDisplay = rawAny.mapValues { IOKitBridge.describe($0) }

        return BatterySnapshot(
            capturedAt: Date(),
            health: Self.health(from: rawAny),
            telemetry: Self.telemetry(from: rawAny),
            system: Self.system(),
            rawProperties: rawDisplay
        )
    }

    // MARK: - Battery Health

    private static func health(from raw: [String: Any]) -> BatteryHealth {
        let reportedMax = firstDouble(raw, [
            "MaximumCapacityPercent",
            "MaxCapacityPercent",
            "BatteryMaximumCapacityPercent",
            "BatteryHealthPercent"
        ])
        let maxPercent = reportedMax ?? derivedCapacityPercent(from: raw)

        let design = firstDouble(raw, ["DesignCapacity"])
        let current = firstDouble(raw, [
            "RawMaxCapacity",
            "AppleRawMaxCapacity",
            "NominalChargeCapacity"
        ])
        let cycles = firstInt(raw, ["CycleCount", "BatteryCycleCount"])

        let reportedFlag = firstString(raw, [
            "BatteryHealth",
            "BatteryHealthStatus",
            "BatteryCondition"
        ])

        let conditionResult = condition(maxCapacity: maxPercent,
                                        reportedFlag: reportedFlag,
                                        cycleCount: cycles)

        return BatteryHealth(
            maximumCapacityPercent: maxPercent,
            condition: conditionResult.text,
            conditionIsEstimated: conditionResult.estimated,
            cycleCount: cycles,
            designCapacitymAh: design,
            currentMaxCapacitymAh: current,
            rawHealthFlag: reportedFlag,
            serialNumber: firstString(raw, ["BatterySerialNumber"]),
            firmwareVersion: firstString(raw, ["BatteryFirmwareVersion"]),
            batteryType: firstString(raw, ["BatteryType"]),
            chemistry: firstString(raw, ["BatteryChemistry"])
        )
    }

    private static func derivedCapacityPercent(from raw: [String: Any]) -> Double? {
        guard
            let design = firstDouble(raw, ["DesignCapacity"]),
            design > 0,
            let current = firstDouble(raw, [
                "RawMaxCapacity",
                "AppleRawMaxCapacity",
                "NominalChargeCapacity"
            ]),
            current > 0
        else { return nil }

        return min(100, max(0, current / design * 100.0))
    }

    private static func condition(maxCapacity: Double?,
                                  reportedFlag: String?,
                                  cycleCount: Int?) -> (text: String, estimated: Bool) {
        if let flag = reportedFlag?.lowercased() {
            if flag.contains("service") || flag.contains("replace") ||
               flag == "0" || flag == "no" || flag == "false" {
                return ("Service Recommended (reported)", false)
            }
            if flag.contains("normal") || flag.contains("good") ||
               flag == "1" || flag == "yes" || flag == "true" {
                return ("Normal (reported)", false)
            }
        }

        guard let percent = maxCapacity else {
            return ("Unknown", true)
        }

        if percent >= 80 {
            return ("Normal", true)
        }
        if percent >= 60 {
            if let cycles = cycleCount, cycles > 800 {
                return ("Reduced · High cycles", true)
            }
            return ("Reduced", true)
        }
        return ("Service Recommended", true)
    }

    // MARK: - Live Telemetry

    private static func telemetry(from raw: [String: Any]) -> BatteryTelemetry {
        let device = UIDevice.current
        let publicLevel = device.batteryLevel
        let publicPercent = publicLevel >= 0 ? Double(publicLevel * 100.0) : nil

        let charging = firstBool(raw, ["IsCharging", "BatteryIsCharging"])
        let external = firstBool(raw, ["ExternalConnected"])
        let usb = firstBool(raw, ["USBChargerConnected"])
        let wireless = firstBool(raw, ["WirelessChargerConnected"])
        let magSafe = firstBool(raw, ["MagSafeChargerConnected"])
        let installed = firstBool(raw, ["BatteryInstalled"])

        let voltage = firstDouble(raw, ["Voltage"])
        let current = firstDouble(raw, ["Current"])
        let power: Double? = {
            guard let v = voltage, let i = current else { return nil }
            // mV * mA / 1000 = mW (signed to show charging vs discharging).
            return v * i / 1000.0
        }()

        let tempC = temperatureCelsius(firstDouble(raw, ["Temperature", "BatteryTemperature"]))

        return BatteryTelemetry(
            chargePercent: publicPercent,
            iokitChargePercent: firstDouble(raw, ["CurrentCapacity", "MaxCapacity"]),
            state: batteryState(device.batteryState),
            source: chargingSource(
                charging: charging ?? external,
                external: external,
                usb: usb,
                wireless: wireless,
                magSafe: magSafe,
                state: batteryState(device.batteryState)
            ),
            voltageMillivolts: voltage,
            currentMilliamps: current,
            powerMilliwatts: power,
            temperatureCelsius: tempC,
            temperatureFahrenheit: tempC.map { $0 * 9.0 / 5.0 + 32.0 },
            isCharging: charging,
            externalConnected: external,
            usbConnected: usb,
            wirelessConnected: wireless,
            magSafeConnected: magSafe,
            batteryInstalled: installed,
            timeRemainingRaw: firstString(raw, ["TimeRemaining", "RemainingTime"])
        )
    }

    private static func batteryState(_ state: UIDevice.BatteryState) -> String {
        switch state {
        case .unknown: return "Unknown"
        case .unplugged: return "Unplugged"
        case .charging: return "Charging"
        case .full: return "Full"
        @unknown default: return "New state"
        }
    }

    private static func chargingSource(charging: Bool?,
                                       external: Bool?,
                                       usb: Bool?,
                                       wireless: Bool?,
                                       magSafe: Bool?,
                                       state: String) -> String {
        var parts: [String] = []
        if magSafe == true { parts.append("MagSafe") }
        if wireless == true { parts.append("Wireless") }
        if usb == true { parts.append("USB") }
        if parts.isEmpty && (charging == true || external == true) {
            parts.append(state == "Full" ? "Connected · Full" : "Connected")
        }
        if parts.isEmpty {
            parts.append("Unplugged")
        }
        return parts.joined(separator: " + ")
    }

    private static func temperatureCelsius(_ raw: Double?) -> Double? {
        guard let value = raw else { return nil }
        if value > 150 { return value - 273.15 }   // Kelvin
        if value > 60 { return value / 10.0 }      // tenths of a degree
        return value                               // already Celsius
    }

    // MARK: - System

    private static func system() -> SystemSnapshot {
        let info = ProcessInfo.processInfo
        let device = UIDevice.current
        let attributes = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())

        let thermal: String
        switch info.thermalState {
        case .nominal: thermal = "Nominal"
        case .fair: thermal = "Fair"
        case .serious: thermal = "Serious"
        case .critical: thermal = "Critical"
        @unknown default: thermal = "Unknown"
        }

        return SystemSnapshot(
            thermalState: thermal,
            lowPowerModeEnabled: info.isLowPowerModeEnabled,
            uptimeSeconds: info.systemUptime,
            deviceName: device.name,
            deviceModel: device.model,
            modelIdentifier: sysctlString("hw.model") ?? device.model,
            systemVersion: device.systemVersion,
            buildVersion: sysctlString("kern.osversion") ?? "Unknown",
            totalStorageBytes: (attributes?[.systemSize] as? NSNumber)?.int64Value,
            freeStorageBytes: (attributes?[.systemFreeSize] as? NSNumber)?.int64Value,
            physicalMemoryBytes: info.physicalMemory,
            screenBrightness: Double(UIScreen.main.brightness),
            network: NetworkMonitor.shared.summary,
            batteryMonitoringEnabled: device.isBatteryMonitoringEnabled
        )
    }

    private static func sysctlString(_ name: String) -> String? {
        var size: size_t = 0
        let first = name.withCString { cName in
            sysctlbyname(cName, nil, &size, nil, 0)
        }
        guard first == 0 else { return nil }

        var buffer = [CChar](repeating: 0, count: size + 1)
        let second = name.withCString { cName in
            sysctlbyname(cName, &buffer, &size, nil, 0)
        }
        guard second == 0 else { return nil }
        return String(cString: buffer)
    }

    // MARK: - Value probing

    private static func value(_ raw: [String: Any], _ keys: [String]) -> Any? {
        IOKitBridge.firstValue(forKeys: keys, in: raw)
    }

    private static func firstDouble(_ raw: [String: Any], _ keys: [String]) -> Double? {
        guard let any = value(raw, keys) else { return nil }
        if let number = any as? NSNumber { return number.doubleValue }
        if let text = any as? String { return Double(text) }
        return nil
    }

    private static func firstInt(_ raw: [String: Any], _ keys: [String]) -> Int? {
        guard let any = value(raw, keys) else { return nil }
        if let number = any as? NSNumber { return number.intValue }
        if let text = any as? String { return Int(text) }
        return nil
    }

    private static func firstBool(_ raw: [String: Any], _ keys: [String]) -> Bool? {
        guard let any = value(raw, keys) else { return nil }
        if let flag = any as? Bool { return flag }
        if let number = any as? NSNumber { return number.boolValue }
        if let text = any as? String {
            switch text.lowercased() {
            case "yes", "true", "1": return true
            case "no", "false", "0": return false
            default: return nil
            }
        }
        return nil
    }

    private static func firstString(_ raw: [String: Any], _ keys: [String]) -> String? {
        guard let any = value(raw, keys) else { return nil }
        if let text = any as? String { return text }
        if let number = any as? NSNumber {
            let cf = number as CFTypeRef
            if CFGetTypeID(cf) == CFBooleanGetTypeID() {
                let boolean = unsafeBitCast(cf, to: CFBoolean.self)
                return CFBooleanGetValue(boolean) ? "Yes" : "No"
            }
            return number.stringValue
        }
        return IOKitBridge.describe(any)
    }
}
