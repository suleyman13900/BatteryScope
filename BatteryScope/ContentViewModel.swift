import Foundation
import Combine

final class ContentViewModel: ObservableObject {
    @Published var snapshot: BatterySnapshot = BatteryReader.shared.snapshot()

    private let timer = Timer.publish(every: 2.0, on: .main, in: .common).autoconnect()
    private var cancellable: AnyCancellable?

    init() {
        cancellable = timer.sink { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        snapshot = BatteryReader.shared.snapshot()
    }
}
