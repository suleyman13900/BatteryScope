import Foundation

struct BatteryHealth: Codable {
    var maximumCapacityPercent: Double?
    var condition: String
    var conditionIsEstimated: Bool
    var cycleCount: Int?
    var designCapacitymAh: Double?
    var currentMaxCapacitymAh: Double?
    var rawHealthFlag: String?
    var serialNumber: String?
    var firmwareVersion: String?
    var batteryType: String?
    var chemistry: String?
}

struct BatteryTelemetry: Codable {
    var chargePercent: Double?
    var iokitChargePercent: Double?
    var state: String
    var source: String

    var voltageMillivolts: Double?
    var currentMilliamps: Double?
    var powerMilliwatts: Double?

    var temperatureCelsius: Double?
    var temperatureFahrenheit: Double?

    var isCharging: Bool?
    var externalConnected: Bool?
    var usbConnected: Bool?
    var wirelessConnected: Bool?
    var magSafeConnected: Bool?
    var batteryInstalled: Bool?

    var timeRemainingRaw: String?
}

struct SystemSnapshot: Codable {
    var thermalState: String
    var lowPowerModeEnabled: Bool
    var uptimeSeconds: Double

    var deviceName: String
    var deviceModel: String
    var modelIdentifier: String
    var systemVersion: String
    var buildVersion: String

    var totalStorageBytes: Int64?
    var freeStorageBytes: Int64?
    var physicalMemoryBytes: UInt64
    var screenBrightness: Double
    var network: String
    var batteryMonitoringEnabled: Bool
}

struct BatterySnapshot: Codable {
    var capturedAt: Date
    var health: BatteryHealth
    var telemetry: BatteryTelemetry
    var system: SystemSnapshot
    var rawProperties: [String: String]
}
