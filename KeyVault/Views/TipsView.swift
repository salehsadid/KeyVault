import SwiftUI

// Password security tips loaded from tips.json (JSON parsing)
struct TipsView: View {
    @State private var tips: [Tip] = []

    var body: some View {
        List(tips) { tip in
            VStack(alignment: .leading, spacing: 4) {
                Text(tip.title)
                    .font(.headline)
                Text(tip.detail)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
        .navigationTitle("Security Tips")
        .onAppear {
            tips = loadTips()
        }
    }

    // Find tips.json in the app bundle -> read Data -> decode into [Tip]
    private func loadTips() -> [Tip] {
        guard let url = Bundle.main.url(forResource: "tips", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Tip].self, from: data)
        else { return [] }
        return decoded
    }
}
