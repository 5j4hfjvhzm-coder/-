import SwiftUI

/// 🔤 철자 퍼즐: 뜻을 보고 흩어진 글자 조각을 순서대로 눌러 단어를 완성해요
struct SpellGameView: View {
    let deck: Deck
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss

    private struct Tile: Identifiable {
        let id: Int
        let ch: Character
    }

    private enum Status { case playing, correct, wrong, revealed }

    private let maxLives = 3
    private let questionCount = 10

    @State private var queue: [Word] = []
    @State private var index = 0
    @State private var target: [Character] = []
    @State private var tiles: [Tile] = []
    /// 글자 칸마다 들어간 조각 id
    @State private var slots: [Int?] = []
    /// 힌트로 채워져서 못 빼는 칸
    @State private var locked: Set<Int> = []
    @State private var hintCount = 0
    @State private var status: Status = .playing
    @State private var shakes = 0
    @State private var lives = 3
    @State private var score = 0
    @State private var correctCount = 0
    @State private var finished = false
    @State private var isRecord = false

    private var word: Word? { index < queue.count ? queue[index] : nil }
    private var letterPositions: [Int] { target.indices.filter { target[$0].isLetter } }
    private var usedTiles: Set<Int> { Set(slots.compactMap { $0 }) }

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    if let word {
                        questionCard(word)
                        slotRow
                            .modifier(Shake(travel: 10, animatableData: CGFloat(shakes)))
                        tileGrid
                        controls
                    }
                }
                .padding()
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }

            if finished {
                ResultCard(
                    game: .spell,
                    headline: lives > 0 ? "다 풀었어요!" : "게임 끝!",
                    lines: [
                        ResultLine(label: "점수", value: "\(score)점"),
                        ResultLine(label: "맞힌 단어", value: "\(correctCount) / \(queue.count)"),
                        ResultLine(label: "남은 하트", value: lives > 0 ? String(repeating: "❤️", count: lives) : "없음"),
                    ],
                    isRecord: isRecord,
                    best: store.best[Game.spell.rawValue],
                    onRetry: newGame,
                    onExit: { dismiss() }
                )
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("🔤 철자 퍼즐")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if queue.isEmpty { newGame() } }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 2) {
                ForEach(0..<maxLives, id: \.self) { i in
                    Image(systemName: i < lives ? "heart.fill" : "heart")
                        .foregroundStyle(.red)
                }
            }
            Spacer()
            Text("\(min(index + 1, queue.count)) / \(queue.count)")
            Spacer()
            Text("\(score)점")
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .font(.headline)
    }

    private func questionCard(_ word: Word) -> some View {
        VStack(spacing: 10) {
            Text(word.shortMeaning)
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
            if let ex = word.blankedExample {
                Text(ex)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button {
                Speech.shared.say(word.w)
            } label: {
                Label("발음 듣기", systemImage: "speaker.wave.2.fill")
                    .font(.subheadline.bold())
            }
            .buttonStyle(.bordered)
            .tint(Game.spell.color)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private var slotRow: some View {
        GeometryReader { geo in
            let n = CGFloat(max(target.count, 1))
            let spacing: CGFloat = 5
            let size = min(48, (geo.size.width - spacing * (n - 1)) / n)
            HStack(spacing: spacing) {
                ForEach(target.indices, id: \.self) { pos in
                    slotView(pos, size: size)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 58)
    }

    @ViewBuilder
    private func slotView(_ pos: Int, size: CGFloat) -> some View {
        let ch = target[pos]
        if !ch.isLetter {
            Text(ch == " " ? "" : String(ch))
                .font(.system(size: size * 0.6, weight: .bold, design: .rounded))
                .frame(width: size * 0.6, height: size)
        } else {
            let tileID = slots.indices.contains(pos) ? slots[pos] : nil
            let shown: String = {
                guard let tileID, let t = tiles.first(where: { $0.id == tileID }) else { return "" }
                return status == .correct || status == .revealed ? String(ch) : String(t.ch)
            }()
            let border: Color = status == .correct ? .green
                : status == .wrong ? .red
                : status == .revealed ? .orange
                : locked.contains(pos) ? Game.spell.color
                : tileID == nil ? Color.gray.opacity(0.4) : Game.spell.color
            Button {
                tapSlot(pos)
            } label: {
                Text(shown)
                    .font(.system(size: size * 0.55, weight: .bold, design: .rounded))
                    .foregroundStyle(locked.contains(pos) ? Game.spell.color : Color.primary)
                    .frame(width: size, height: size * 1.15)
                    .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(border, lineWidth: 2.5))
            }
            .buttonStyle(.plain)
        }
    }

    private var tileGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 50, maximum: 64), spacing: 8)], spacing: 8) {
            ForEach(tiles) { tile in
                let used = usedTiles.contains(tile.id)
                Button {
                    tapTile(tile)
                } label: {
                    Text(String(tile.ch))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 54)
                        .background(Game.spell.color.gradient, in: RoundedRectangle(cornerRadius: 12))
                        .shadow(color: .black.opacity(used ? 0 : 0.15), radius: 2, y: 2)
                        .opacity(used ? 0.15 : 1)
                }
                .buttonStyle(.plain)
                .disabled(used || status != .playing)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Button {
                hint()
            } label: {
                Label("힌트", systemImage: "lightbulb.fill")
                    .frame(maxWidth: .infinity)
            }
            .disabled(status != .playing || hintCount >= letterPositions.count - 1)
            Button {
                clearSlots()
            } label: {
                Label("지우기", systemImage: "delete.left.fill")
                    .frame(maxWidth: .infinity)
            }
            .disabled(status != .playing)
            Button {
                giveUp()
            } label: {
                Label("정답 보기", systemImage: "eye.fill")
                    .frame(maxWidth: .infinity)
            }
            .disabled(status != .playing)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .font(.subheadline.bold())
        .labelStyle(.titleAndIcon)
    }

    // MARK: - 게임 진행

    private func newGame() {
        let eligible = deck.words.filter { w in
            let letters = w.w.filter(\.isLetter).count
            return (2...16).contains(letters) && w.w.allSatisfy { $0.isLetter || " -'.".contains($0) }
        }
        queue = deck.pick(questionCount, from: eligible)
        index = 0
        lives = maxLives
        score = 0
        correctCount = 0
        isRecord = false
        withAnimation { finished = false }
        if let first = queue.first {
            setUp(first)
        } else {
            finish()
        }
    }

    private static func lower(_ c: Character) -> Character {
        String(c).lowercased().first ?? c
    }

    private func setUp(_ word: Word) {
        target = Array(word.w)
        let letters = target.filter(\.isLetter).map(Self.lower)
        var order = Array(letters.indices)
        // 원래 순서 그대로 나오지 않게 몇 번 다시 섞어요
        for _ in 0..<10 {
            order.shuffle()
            if order.map({ letters[$0] }) != letters { break }
        }
        tiles = order.map { Tile(id: $0, ch: letters[$0]) }
        slots = Array(repeating: nil, count: target.count)
        locked = []
        hintCount = 0
        status = .playing
    }

    private func tapTile(_ tile: Tile) {
        guard status == .playing, !usedTiles.contains(tile.id),
              let pos = letterPositions.first(where: { slots[$0] == nil }) else { return }
        Haptics.tap()
        slots[pos] = tile.id
        if letterPositions.allSatisfy({ slots[$0] != nil }) { check() }
    }

    private func tapSlot(_ pos: Int) {
        guard status == .playing, !locked.contains(pos), slots.indices.contains(pos), slots[pos] != nil else { return }
        Haptics.tap()
        slots[pos] = nil
    }

    private func clearSlots() {
        for pos in slots.indices where !locked.contains(pos) { slots[pos] = nil }
    }

    private func check() {
        guard let word else { return }
        let built = letterPositions.map { pos -> Character in
            guard let id = slots[pos], let t = tiles.first(where: { $0.id == id }) else { return " " }
            return t.ch
        }
        let answer = letterPositions.map { Self.lower(target[$0]) }
        if built == answer {
            Haptics.success()
            Speech.shared.say(word.w)
            status = .correct
            correctCount += 1
            // 힌트를 쓰면 점수가 줄어요
            let gained = max(10 - hintCount * 3, 3)
            withAnimation { score += gained }
            Task {
                try? await Task.sleep(for: .milliseconds(1000))
                advance()
            }
        } else {
            Haptics.error()
            status = .wrong
            lives -= 1
            withAnimation(.linear(duration: 0.4)) { shakes += 1 }
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                if lives <= 0 {
                    reveal()
                    try? await Task.sleep(for: .milliseconds(1800))
                    finish()
                } else {
                    clearSlots()
                    status = .playing
                }
            }
        }
    }

    /// 앞에서부터 n글자를 정답으로 채워요
    private func fillCorrect(_ n: Int) {
        var free = tiles
        var newSlots: [Int?] = Array(repeating: nil, count: target.count)
        for pos in letterPositions.prefix(n) {
            let ch = Self.lower(target[pos])
            if let k = free.firstIndex(where: { $0.ch == ch }) {
                newSlots[pos] = free[k].id
                free.remove(at: k)
            }
        }
        slots = newSlots
        locked = Set(letterPositions.prefix(n))
    }

    private func hint() {
        guard status == .playing, hintCount < letterPositions.count - 1 else { return }
        hintCount += 1
        withAnimation { fillCorrect(hintCount) }
    }

    private func reveal() {
        guard let word else { return }
        withAnimation { fillCorrect(letterPositions.count) }
        status = .revealed
        Speech.shared.say(word.w)
    }

    private func giveUp() {
        guard status == .playing else { return }
        Haptics.error()
        lives -= 1
        reveal()
        Task {
            try? await Task.sleep(for: .milliseconds(1800))
            if lives <= 0 { finish() } else { advance() }
        }
    }

    private func advance() {
        guard !finished else { return }
        if index + 1 < queue.count {
            index += 1
            setUp(queue[index])
        } else {
            finish()
        }
    }

    private func finish() {
        guard !finished else { return }
        isRecord = store.record(.spell, score: score)
        withAnimation { finished = true }
    }
}
