import Foundation
import Network
import Combine

/// Lightweight, always-on network path summary used in the System section.
final class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()

    @Published private(set) var summary = "Unknown"

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.signhub.BatteryScope.network")

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let interface: String
            if path.usesInterfaceType(.wifi) {
                interface = "Wi-Fi"
            } else if path.usesInterfaceType(.cellular) {
                interface = "Cellular"
            } else if path.usesInterfaceType(.wiredEthernet) {
                interface = "Ethernet"
            } else if path.usesInterfaceType(.loopback) {
                interface = "Loopback"
            } else if path.usesInterfaceType(.other) {
                interface = "Other"
            } else {
                interface = "None"
            }

            let status: String
            switch path.status {
            case .satisfied: status = "Connected"
            case .requiresConnection: status = "Requires connection"
            default: status = "Not connected"
            }

            var extras: [String] = []
            if path.isExpensive { extras.append("Expensive") }
            if path.supportsIPv4 { extras.append("IPv4") }
            if path.supportsIPv6 { extras.append("IPv6") }

            let text = extras.isEmpty
                ? "\(status) · \(interface)"
                : "\(status) · \(interface) · \(extras.joined(separator: ", "))"

            DispatchQueue.main.async { self?.summary = text }
        }

        monitor.start(queue: queue)
    }
}
