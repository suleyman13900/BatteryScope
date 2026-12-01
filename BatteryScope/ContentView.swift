import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: ContentViewModel

    @State private var showingShare = false
    @State private var shareItems: [Any] = []

    private var snapshot: BatterySnapshot { viewModel.snapshot }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header

                    SectionCard(title: "Battery Health", systemImage: "heart.fill") {
                        InfoRow(label: "Maximum Capacity",
                                value: percent(snapshot.health.maximumCapacityPercent))
                        InfoRow(label: "Condition",
                                value: snapshot.health.condition)
                        InfoRow(label: "Cycle Count",
                                value: snapshot.health.cycleCount.map(String.init) ?? "—")
                        InfoRow(label: "Design Capacity",
                                value: mAh(snapshot.health.designCapacitymAh))
                        InfoRow(label: "Current Max Capacity",
                                value: mAh(snapshot.health.currentMaxCapacitymAh))
                        InfoRow(label: "Health Flag (raw)",
                                value: snapshot.health.rawHealthFlag ?? "—")
                        InfoRow(label: "Serial Number",
                                value: snapshot.health.serialNumber ?? "—")
                        InfoRow(label: "Firmware Version",
                                value: snapshot.health.firmwareVersion ?? "—")
                        InfoRow(label: "Battery Type",
                                value: snapshot.health.batteryType ?? "—")
                        InfoRow(label: "Chemistry",
                                value: snapshot.health.chemistry ?? "—")
                    }

                    SectionCard(title: "Live Telemetry", systemImage: "bolt.fill") {
                        InfoRow(label: "Charge Level",
                                value: percent(snapshot.telemetry.chargePercent))
                        InfoRow(label: "IOKit Charge",
                                value: percent(snapshot.telemetry.iokitChargePercent))
                        InfoRow(label: "State",
                                value: snapshot.telemetry.state)
                        InfoRow(label: "Power Source",
                                value: snapshot.telemetry.source)
                        InfoRow(label: "Voltage",
                                value: voltage(snapshot.telemetry.voltageMillivolts))
                        InfoRow(label: "Current",
                                value: current(snapshot.telemetry.currentMilliamps))
                        InfoRow(label: "Power",
                                value: power(snapshot.telemetry.powerMilliwatts))
                        InfoRow(label: "Temperature",
                                value: temperature(snapshot.telemetry.temperatureCelsius))
                        InfoRow(label: "Battery Installed",
                                value: yesNo(snapshot.telemetry.batteryInstalled))
                        InfoRow(label: "Is Charging",
                                value: yesNo(snapshot.telemetry.isCharging))
                        InfoRow(label: "External Connected",
                                value: yesNo(snapshot.telemetry.externalConnected))
                        InfoRow(label: "USB Charger",
                                value: yesNo(snapshot.telemetry.usbConnected))
                        InfoRow(label: "Wireless Charger",
                                value: yesNo(snapshot.telemetry.wirelessConnected))
                        InfoRow(label: "MagSafe Charger",
                                value: yesNo(snapshot.telemetry.magSafeConnected))
                        InfoRow(label: "Time Remaining (raw)",
                                value: snapshot.telemetry.timeRemainingRaw ?? "—")
                    }

                    SectionCard(title: "System Context", systemImage: "iphone") {
                        InfoRow(label: "Thermal State",
                                value: snapshot.system.thermalState)
                        InfoRow(label: "Low Power Mode",
                                value: snapshot.system.lowPowerModeEnabled ? "On" : "Off")
                        InfoRow(label: "Uptime",
                                value: uptime(snapshot.system.uptimeSeconds))
                        InfoRow(label: "Device Name",
                                value: snapshot.system.deviceName)
                        InfoRow(label: "Model",
                                value: snapshot.system.modelIdentifier)
                        InfoRow(label: "iOS",
                                value: "\(snapshot.system.systemVersion) (\(snapshot.system.buildVersion))")
                        InfoRow(label: "Storage Free",
                                value: storage(snapshot.system.freeStorageBytes,
                                               of: snapshot.system.totalStorageBytes))
                        InfoRow(label: "RAM",
                                value: bytes(snapshot.system.physicalMemoryBytes))
                        InfoRow(label: "Brightness",
                                value: percent(Double(snapshot.system.screenBrightness) * 100.0))
                        InfoRow(label: "Network",
                                value: snapshot.system.network)
                        InfoRow(label: "Battery Monitoring",
                                value: snapshot.system.batteryMonitoringEnabled ? "Enabled" : "Disabled")
                    }

                    RawDumpView(raw: snapshot.rawProperties)

                    Button {
                        exportReport()
                    } label: {
                        Label("Export JSON + CSV report", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Text("Battery health is read from on-device IOKit telemetry. Apple does not expose its official health wording to apps, so the condition badge is an estimate unless a raw health flag is reported.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding()
            }
            .navigationTitle("BatteryScope")
            .toolbar {
                Button {
                    viewModel.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .refreshable {
                viewModel.refresh()
            }
            .sheet(isPresented: $showingShare) {
                ShareSheet(items: shareItems)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 18) {
            CapacityRing(percent: snapshot.health.maximumCapacityPercent)

            VStack(alignment: .leading, spacing: 10) {
                Text("Battery Health")
                    .font(.title2.bold())
                ConditionPill(text: snapshot.health.condition,
                              estimated: snapshot.health.conditionIsEstimated)
                Text("Captured \(snapshot.capturedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Formatting

    private func percent(_ value: Double?) -> String {
        guard let value = value else { return "—" }
        return String(format: "%.1f%%", value)
    }

    private func mAh(_ value: Double?) -> String {
        guard let value = value else { return "—" }
        return String(format: "%.0f mAh", value)
    }

    private func voltage(_ value: Double?) -> String {
        guard let value = value else { return "—" }
        return String(format: "%.0f mV", value)
    }

    private func current(_ value: Double?) -> String {
        guard let value = value else { return "—" }
        return String(format: "%.0f mA", value)
    }

    private func power(_ value: Double?) -> String {
        guard let value = value else { return "—" }
        return String(format: "%.0f mW", value)
    }

    private func temperature(_ celsius: Double?) -> String {
        guard let celsius = celsius else { return "—" }
        let fahrenheit = celsius * 9.0 / 5.0 + 32.0
        return String(format: "%.1f °C / %.1f °F", celsius, fahrenheit)
    }

    private func yesNo(_ value: Bool?) -> String {
        guard let value = value else { return "—" }
        return value ? "Yes" : "No"
    }

    private func uptime(_ seconds: Double) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        return "\(hours)h \(minutes)m"
    }

    private func bytes(_ value: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(value), countStyle: .memory)
    }

    private func storage(_ free: Int64?, of total: Int64?) -> String {
        guard let free = free, let total = total, total > 0 else { return "—" }
        let freeText = ByteCountFormatter.string(fromByteCount: free, countStyle: .file)
        let totalText = ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
        return "\(freeText) of \(totalText)"
    }

    // MARK: - Export

    private func exportReport() {
        let fileManager = FileManager.default
        let directory = fileManager.temporaryDirectory
            .appendingPathComponent("BatteryScope-\(UUID().uuidString)", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        let jsonURL = directory.appendingPathComponent("battery-report.json")
        let csvURL = directory.appendingPathComponent("battery-raw.csv")

        try? BatteryExporter.json(snapshot).write(to: jsonURL)
        if let csvData = BatteryExporter.csv(snapshot).data(using: .utf8) {
            try? csvData.write(to: csvURL)
        }

        shareItems = [jsonURL, csvURL]
        showingShare = true
    }
}
