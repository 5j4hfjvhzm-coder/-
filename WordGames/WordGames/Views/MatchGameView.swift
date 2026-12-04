import SwiftUI

/// 🃏 짝 맞추기: 단어 카드와 뜻 카드를 짝지어 모두 없애요
struct MatchGameView: View {
    let deck: Deck
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss

    private struct Tile: Identifiable, Equatable {
        let id = UUID()
        let wordID: String
        let text: String
        let isWord: Bool
        var done = false
    }

    /// 틀리면 시간에 더해지는 벌점(초)
    private let penalty = 2

    @State private var tiles: [Tile] = []
    @State private var selected: UUID?
    @State private var wrong: Set<UUID> = []
    @State private var shakes = 0
    @State private var mistakes = 0
    @State private var start = Date()
    @State private var finishedAt: Date?
    @State private var isRecord = false
    @State private var showResult = false

    private var pairCount: Int { tiles.count / 2 }
    private var matched: Int { tiles.filter(\.done).count / 2 }

    var body: some View {
        ZStack {
            VStack(spacing: 14) {
                header
                GeometryReader { geo in
                    let columns = geo.size.width > 600 ? 4 : 3
                    let rows = Int((Double(tiles.count) / Double(columns)).rounded(.up))
                    let spacing: CGFloat = 10
                    let height = max(56, (geo.size.height - spacing * CGFloat(max(rows - 1, 0))) / CGFloat(max(rows, 1)))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: columns), spacing: spacing) {
                        ForEach(tiles) { tile in
                            tileView(tile)
                                .frame(height: min(height, 140))
                        }
                    }
                }
            }
            .padding()

            if showResult, let finishedAt {
                let total = score(at: finishedAt)
                ResultCard(
                    game: .match,
                    headline: "모두 맞혔어요!",
                    lines: [
                        ResultLine(label: "걸린 시간", value: String(format: "%.1f초", finishedAt.timeIntervalSince(start))),
                        ResultLine(label: "실수", value: "\(mistakes)번 (+\(mistakes * penalty)초)"),
                        ResultLine(label: "기록", value: Game.match.format(total)),
                    ],
                    isRecord: isRecord,
                    best: store.best[Game.match.rawValue],
                    onRetry: newGame,
                    onExit: { dismiss() }
                )
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("🃏 짝 맞추기")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if tiles.isEmpty { newGame() } }
    }

    private var header: some View {
        HStack {
            Label("\(matched) / \(pairCount)", systemImage: "square.grid.2x2.fill")
            Spacer()
            if mistakes > 0 {
                Label("\(mistakes)", systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red)
            }
            Spacer()
            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                let end = finishedAt ?? context.date
                Label(String(format: "%.1f초", end.timeIntervalSince(start)), systemImage: "timer")
                    .monospacedDigit()
            }
        }
        .font(.headline)
    }

    private func tileView(_ tile: Tile) -> some View {
        let isSelected = selected == tile.id
        let isWrong = wrong.contains(tile.id)
        let fill: Color = tile.done ? .green.opacity(0.25)
            : isWrong ? .red.opacity(0.8)
            : isSelected ? Game.match.color
            : Color(.secondarySystemGroupedBackground)
        return Button {
            tap(tile)
        } label: {
            Text(tile.text)
                .font(tile.isWord ? .title3.bold() : .body.weight(.medium))
                .fontDesign(tile.isWord ? Font.Design.rounded : Font.Design.default)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
                .lineLimit(3)
                .padding(8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(isSelected || isWrong ? .white : tile.isWord ? Color.primary : Color.secondary)
                .background(fill, in: RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(tile.isWord ? Game.match.color.opacity(0.6) : Color.gray.opacity(0.3), lineWidth: tile.done ? 0 : 2)
                )
                .overlay(alignment: .topTrailing) {
                    if tile.done {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .padding(6)
                    }
                }
                .scaleEffect(isSelected ? 1.05 : 1)
                .opacity(tile.done ? 0.5 : 1)
                .modifier(Shake(travel: isWrong ? 8 : 0, animatableData: CGFloat(shakes)))
        }
        .buttonStyle(.plain)
        .disabled(tile.done || finishedAt != nil)
        .animation(.spring(duration: 0.25), value: isSelected)
    }

    private func newGame() {
        let words = deck.pick(6)
        var list: [Tile] = []
        for w in words {
            list.append(Tile(wordID: w.id, text: w.w, isWord: true))
            list.append(Tile(wordID: w.id, text: w.shortMeaning, isWord: false))
        }
        withAnimation {
            tiles = list.shuffled()
            selected = nil
            wrong = []
            mistakes = 0
            finishedAt = nil
            isRecord = false
            showResult = false
        }
        start = Date()
    }

    private func score(at end: Date) -> Int {
        Int((end.timeIntervalSince(start) * 10).rounded()) + mistakes * penalty * 10
    }

    private func tap(_ tile: Tile) {
        guard finishedAt == nil, !tile.done, wrong.isEmpty else { return }
        Haptics.tap()
        if tile.isWord { Speech.shared.say(tile.text) }

        guard let s = selected, let a = tiles.firstIndex(where: { $0.id == s }),
              let b = tiles.firstIndex(where: { $0.id == tile.id }) else {
            selected = tile.id
            return
        }
        if a == b {
            selected = nil
            return
        }
        // 같은 종류(단어-단어, 뜻-뜻)를 누르면 선택만 바꿔요
        if tiles[a].isWord == tiles[b].isWord {
            selected = tile.id
            return
        }
        selected = nil
        if tiles[a].wordID == tiles[b].wordID {
            Haptics.success()
            withAnimation(.easeOut(duration: 0.3)) {
                tiles[a].done = true
                tiles[b].done = true
            }
            if tiles.allSatisfy(\.done) {
                let end = Date()
                finishedAt = end
                isRecord = store.record(.match, score: score(at: end))
                Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    withAnimation { showResult = true }
                }
            }
        } else {
            Haptics.error()
            mistakes += 1
            wrong = [tiles[a].id, tiles[b].id]
            withAnimation(.linear(duration: 0.4)) { shakes += 1 }
            Task {
                try? await Task.sleep(for: .milliseconds(600))
                wrong = []
            }
        }
    }
}
