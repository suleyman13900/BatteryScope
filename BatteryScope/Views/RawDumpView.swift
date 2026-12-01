import SwiftUI

struct RawDumpView: View {
    let raw: [String: String]

    var body: some View {
        DisclosureGroup("Raw IOKit properties (\(raw.count))") {
            ForEach(raw.keys.sorted(), id: \.self) { key in
                InfoRow(label: key, value: raw[key] ?? "—")
            }
        }
        .font(.subheadline)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
