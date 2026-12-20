import SwiftUI

struct KobunHistoryItem: Codable, Identifiable {
    let id: UUID
    let ancient: String
    let modern: String
    let usedAt: Date
    let count: Int

    init(id: UUID = UUID(), ancient: String, modern: String, usedAt: Date = .now, count: Int = 1) {
        self.id = id
        self.ancient = ancient
        self.modern = modern
        self.usedAt = usedAt
        self.count = count
    }

    private enum CodingKeys: String, CodingKey { case id, ancient, modern, usedAt, count }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        ancient = try container.decode(String.self, forKey: .ancient)
        modern = try container.decode(String.self, forKey: .modern)
        usedAt = try container.decode(Date.self, forKey: .usedAt)
        count = try container.decodeIfPresent(Int.self, forKey: .count) ?? 1
    }
}

private enum HistoryRange: String, CaseIterable, Identifiable {
    case all = "これまで"
    case week = "1週間"
    var id: String { rawValue }
}

struct HistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedRange: HistoryRange = .all
    @State private var items: [KobunHistoryItem] = []

    private let appGroupID = "group.app.Bando.saki.Kobun"
    private let historyKey = "kobunHistory"

    private var groupedItems: [KobunHistoryItem] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .distantPast
        let visible = selectedRange == .week ? items.filter { $0.usedAt >= cutoff } : items
        var grouped: [String: KobunHistoryItem] = [:]
        for item in visible {
            let key = "\(item.ancient)\u{0000}\(item.modern)"
            if let current = grouped[key] {
                grouped[key] = KobunHistoryItem(
                    id: current.id,
                    ancient: current.ancient,
                    modern: current.modern,
                    usedAt: max(current.usedAt, item.usedAt),
                    count: current.count + item.count
                )
            } else {
                grouped[key] = item
            }
        }
        return grouped.values.sorted { $0.usedAt > $1.usedAt }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("期間", selection: $selectedRange) {
                    ForEach(HistoryRange.allCases) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)

                if groupedItems.isEmpty {
                    ContentUnavailableView(
                        "履歴はまだありません",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("キーボードで古文を現代語に変換すると、ここに表示されます。")
                    )
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(groupedItems) { item in
                                HistoryCard(item: item)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(KobunPalette.cream.ignoresSafeArea())
            .navigationTitle("古文の履歴")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
            .onAppear { loadHistory() }
        }
    }

    private func loadHistory() {
        guard let data = UserDefaults(suiteName: appGroupID)?.data(forKey: historyKey),
              let decoded = try? JSONDecoder().decode([KobunHistoryItem].self, from: data) else {
            items = []
            return
        }
        items = decoded
    }
}

private struct HistoryCard: View {
    let item: KobunHistoryItem

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Label("ことばの履歴", systemImage: "book.closed")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(KobunPalette.wine)
                Spacer()
                if item.count > 1 {
                    Text("\(item.count)回")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(KobunPalette.wine)
                }
            }
            .padding(.bottom, 14)

            TabView {
                historyPage(title: "古文", text: item.ancient, icon: "book.closed")
                historyPage(title: "現代語訳", text: item.modern, icon: "sparkles")
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(height: 92)

            HStack {
                Image(systemName: "arrow.left.and.right")
                Text("左右にスライドして切り替え")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
        }
        .padding(14)
        .background(.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 24))
        .shadow(color: KobunPalette.navy.opacity(0.08), radius: 10, y: 5)
    }

    private func historyPage(title: String, text: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(KobunPalette.navy)
            Text(text)
                .font(.system(size: 26, design: .serif))
                .foregroundStyle(KobunPalette.ink)
                .lineSpacing(8)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
        }
        .padding(.horizontal, 4)
        .padding(.top, 8)
    }
}
