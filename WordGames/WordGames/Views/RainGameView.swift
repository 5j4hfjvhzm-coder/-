import SwiftUI

/// 🌧️ 단어 비: 위에서 떨어지는 뜻을 보고, 바닥에 닿기 전에 알맞은 영어 단어를 골라요
struct RainGameView: View {
    let deck: Deck

    private struct Feedback {
        let picked: String?
        let correct: Bool
    }

    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    private let maxLives = 3
    private let startDuration = 8.0
    private let minDuration = 2.8
    private let ticker = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()

    @State private var pool: [Word] = []
    @State private var queue: [Word] = []
    @State private var current: Word?
    @State private var choices: [Word] = []
    @State private var xFraction: CGFloat = 0.5
    @State private var elapsed: Double = 0
    @State private var duration: Double = 8
    @State private var lastTick: Date?
    /// 고른 단어 id (nil이면 바닥에 닿음)와 정답 여부
    @State private var feedback: Feedback?
    @State private var lives = 3
    @State private var score = 0
    @State private var combo = 0
    @State private var correctCount = 0
    @State private var paused = false
    @State private var finished = false
    @State private var isRecord = false
    @State private var popText: String?

    private var running: Bool { current != nil && feedback == nil && !paused && !finished }
    private var progress: Double { min(elapsed / duration, 1) }
    private var level: Int { correctCount / 5 + 1 }

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                header
                sky
                choiceGrid
            }
            .padding()

            if paused && !finished {
                pauseOverlay
            }
            if finished {
                ResultCard(
                    game: .rain,
                    headline: "게임 끝!",
                    lines: [
                        ResultLine(label: "점수", value: "\(score)점"),
                        ResultLine(label: "맞힌 단어", value: "\(correctCount)개"),
                        ResultLine(label: "도달한 레벨", value: "Lv.\(level)"),
                    ],
                    isRecord: isRecord,
                    best: store.best[Game.rain.rawValue],
                    onRetry: newGame,
                    onExit: { dismiss() }
                )
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("🌧️ 단어 비")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !finished {
                    Button {
                        paused.toggle()
                    } label: {
                        Image(systemName: paused ? "play.fill" : "pause.fill")
                    }
                    .accessibilityLabel(paused ? "계속하기" : "일시정지")
                }
            }
        }
        .onAppear { if current == nil && !finished { newGame() } }
        .onReceive(ticker) { date in
            defer { lastTick = date }
            guard let last = lastTick, running else { return }
            // 앱이 잠깐 멈췄다 돌아와도 한꺼번에 떨어지지 않게 한 번에 0.1초까지만 진행해요
            elapsed += min(date.timeIntervalSince(last), 0.1)
            if elapsed >= duration { answer(nil) }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active && !finished { paused = true }
        }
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
            Text("Lv.\(level)")
                .font(.subheadline.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Game.rain.color.opacity(0.15), in: Capsule())
            Spacer()
            Text("\(score)점")
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .font(.headline)
    }

    /// 뜻 카드가 떨어지는 하늘
    private var sky: some View {
        GeometryReader { geo in
            let cardWidth = min(geo.size.width * 0.6, 260)
            let cardHeight: CGFloat = 76
            let travel = max(geo.size.height - cardHeight, 0)
            let x = cardWidth / 2 + (geo.size.width - cardWidth) * xFraction
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [Color(red: 0.55, green: 0.75, blue: 1.0), Color(red: 0.85, green: 0.93, blue: 1.0)],
                               startPoint: .top, endPoint: .bottom)
                // 바닥 (닿으면 놓쳐요)
                VStack {
                    Spacer()
                    Rectangle()
                        .fill(Color.blue.opacity(0.35))
                        .frame(height: 6)
                }

                if let current {
                    let color: Color = feedback == nil ? .white : feedback!.correct ? .green : .red
                    VStack(spacing: 4) {
                        Text(current.shortMeaning)
                            .font(.title3.bold())
                            .lineLimit(2)
                            .minimumScaleFactor(0.6)
                        if let fb = feedback, !fb.correct {
                            Text(current.w)
                                .font(.headline)
                                .fontDesign(.rounded)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .foregroundStyle(feedback == nil ? Color.primary : Color.white)
                    .padding(.horizontal, 12)
                    .frame(width: cardWidth, height: cardHeight)
                    .background(color, in: RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                    .position(x: x, y: cardHeight / 2 + travel * progress)
                    .id(current.id)
                }

                if let popText {
                    Text(popText)
                        .font(.title.bold())
                        .foregroundStyle(.orange)
                        .shadow(color: .white, radius: 2)
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.3)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
    }

    private var choiceGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(choices) { word in
                let isAnswer = word.id == current?.id
                let isPicked = feedback.map { $0.picked == word.id } ?? false
                let fill: Color = feedback == nil ? Game.rain.color
                    : isAnswer ? .green
                    : isPicked ? .red
                    : Color.gray.opacity(0.4)
                Button {
                    answer(word)
                } label: {
                    Text(word.w)
                        .font(.title3.bold())
                        .fontDesign(.rounded)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(fill, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .disabled(!running)
            }
        }
    }

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("⏸️ 잠깐 쉬는 중").font(.title2.bold())
                Button("계속하기") { paused = false }
                    .buttonStyle(.borderedProminent)
                    .tint(Game.rain.color)
                    .controlSize(.large)
                Button("그만하기") { finish() }
            }
            .padding(28)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 24))
        }
    }

    private func newGame() {
        pool = deck.pick(Int.max)
        queue = []
        lives = maxLives
        score = 0
        combo = 0
        correctCount = 0
        duration = startDuration
        paused = false
        isRecord = false
        feedback = nil
        withAnimation { finished = false }
        next()
    }

    private func next() {
        if queue.isEmpty {
            queue = pool.shuffled()
            // 방금 나온 단어가 바로 다시 나오지 않게
            if queue.count > 1, queue.last?.id == current?.id { queue.swapAt(queue.count - 1, 0) }
        }
        guard let word = queue.popLast() else { return }
        let others = pool.filter { $0.id != word.id }.shuffled().prefix(3)
        choices = (Array(others) + [word]).shuffled()
        xFraction = CGFloat.random(in: 0...1)
        elapsed = 0
        feedback = nil
        current = word
    }

    /// nil이면 바닥에 닿은 거예요
    private func answer(_ picked: Word?) {
        guard let current, running else { return }
        let correct = picked?.id == current.id
        feedback = Feedback(picked: picked?.id, correct: correct)
        if correct {
            Haptics.success()
            Speech.shared.say(current.w)
            combo += 1
            correctCount += 1
            // 빨리 맞힐수록, 연속으로 맞힐수록 점수가 커요
            let gained = 10 + Int((1 - progress) * 10) + min(combo - 1, 10) * 2
            withAnimation { score += gained }
            showPop(combo >= 3 ? "\(combo) 콤보! +\(gained)" : "+\(gained)")
            Task {
                try? await Task.sleep(for: .milliseconds(450))
                duration = max(minDuration, duration * 0.95)
                if !finished { next() }
            }
        } else {
            Haptics.error()
            Speech.shared.say(current.w)
            combo = 0
            lives -= 1
            Task {
                try? await Task.sleep(for: .milliseconds(1400))
                if lives <= 0 { finish() } else if !finished { next() }
            }
        }
    }

    private func showPop(_ text: String) {
        withAnimation(.spring(duration: 0.3)) { popText = text }
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            withAnimation { if popText == text { popText = nil } }
        }
    }

    private func finish() {
        guard !finished else { return }
        isRecord = store.record(.rain, score: score)
        paused = false
        withAnimation { finished = true }
    }
}
