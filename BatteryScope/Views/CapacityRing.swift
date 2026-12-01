import SwiftUI

struct CapacityRing: View {
    let percent: Double?

    var body: some View {
        let progress = max(0, min(1, (percent ?? 0) / 100.0))

        ZStack {
            Circle()
                .stroke(Color.secondary.opacity(0.16), lineWidth: 14)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(gradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.5), value: progress)

            VStack(spacing: 2) {
                Text(percent.map { String(format: "%.0f%%", $0) } ?? "—")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Text("Max Capacity")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 150, height: 150)
    }

    private var gradient: LinearGradient {
        let value = percent ?? 0
        let start: Color
        let end: Color
        if value >= 80 {
            start = .green
            end = .mint
        } else if value >= 60 {
            start = .orange
            end = .yellow
        } else {
            start = .red
            end = .orange
        }
        return LinearGradient(colors: [start, end], startPoint: .leading, endPoint: .trailing)
    }
}
