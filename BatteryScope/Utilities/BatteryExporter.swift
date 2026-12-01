import Foundation

enum BatteryExporter {
    static func json(_ snapshot: BatterySnapshot) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(snapshot)) ?? Data("{}".utf8)
    }

    static func csv(_ snapshot: BatterySnapshot) -> String {
        var lines: [String] = ["key,value"]

        lines.append("capturedAt,\(escape(snapshot.capturedAt.ISO8601Format()))")
        lines.append("maximumCapacityPercent,\(escape(number(snapshot.health.maximumCapacityPercent)))")
        lines.append("condition,\(escape(snapshot.health.condition))")
        lines.append("conditionIsEstimated,\(escape(snapshot.health.conditionIsEstimated ? "Yes" : "No"))")
        lines.append("cycleCount,\(escape(number(snapshot.health.cycleCount.map { Double($0) })))")
        lines.append("designCapacitymAh,\(escape(number(snapshot.health.designCapacitymAh)))")
        lines.append("currentMaxCapacitymAh,\(escape(number(snapshot.health.currentMaxCapacitymAh)))")
        lines.append("chargePercent,\(escape(number(snapshot.telemetry.chargePercent)))")
        lines.append("voltageMillivolts,\(escape(number(snapshot.telemetry.voltageMillivolts)))")
        lines.append("currentMilliamps,\(escape(number(snapshot.telemetry.currentMilliamps)))")
        lines.append("powerMilliwatts,\(escape(number(snapshot.telemetry.powerMilliwatts)))")
        lines.append("temperatureCelsius,\(escape(number(snapshot.telemetry.temperatureCelsius)))")

        for (key, value) in snapshot.rawProperties.sorted(by: { $0.key < $1.key }) {
            lines.append("\(escape(key)),\(escape(value))")
        }

        return lines.joined(separator: "\n")
    }

    private static func number(_ value: Double?) -> String {
        guard let value = value else { return "" }
        return String(format: "%.2f", value)
    }

    private static func escape(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
