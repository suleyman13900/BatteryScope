import SwiftUI

struct ConditionPill: View {
    let text: String
    let estimated: Bool

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(text)
                .font(.subheadline.weight(.semibold))
            if estimated {
                Text("estimated")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(color.opacity(0.14), in: Capsule())
    }

    private var color: Color {
        let lower = text.lowercased()
        if lower.contains("service") { return .orange }
        if lower.contains("reduced") { return .yellow }
        if lower.contains("unknown") { return .gray }
        return .green
    }
}
