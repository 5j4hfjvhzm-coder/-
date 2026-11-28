import SwiftUI

/// 가이드 읽기: 전체 글을 보여주고 읽을 부분을 정한 속도로 하이라이트해요.
struct PacerReaderView: View {
    let config: ReadingConfig
    let onFinish: (Double) -> Void
    let onCancel: () -> Void

    @StateObject private var engine: ReaderEngine
    @State private var lastScrolledWord = 0

    private struct Token: Identifiable {
        let id: Int
        let text: String
    }

    /// 문단별 단어 (id = 전체에서 몇 번째 단어인지, 엔진과 같은 순서)
    private let paragraphs: [[Token]]

    init(config: ReadingConfig, onFinish: @escaping (Double) -> Void, onCancel: @escaping () -> Void) {
        self.config = config
        self.onFinish = onFinish
        self.onCancel = onCancel
        _engine = StateObject(wrappedValue: ReaderEngine(
            text: config.passage.text,
            wpm: config.wpm,
            chunkSize: max(2, config.settings.chunkSize),
            pauseOnPunctuation: config.settings.pauseOnPunctuation
        ))
        var n = 0
        var result: [[Token]] = []
        for line in config.passage.text.components(separatedBy: .newlines) {
            let words = Tokenizer.words(line)
            guard !words.isEmpty else { continue }
            result.append(words.map { w in
                defer { n += 1 }
                return Token(id: n, text: w)
            })
        }
        paragraphs = result
    }

    private var textSize: Double { config.settings.textSize }

    var body: some View {
        VStack(spacing: 0) {
            ReaderTopBar(
                title: config.passage.title,
                progress: engine.progress,
                trailing: engine.isFinished ? engine.elapsed.durationText : engine.remainingEstimate.durationText,
                onClose: { engine.stop(); onCancel() }
            )

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: textSize * 0.9) {
                        ForEach(paragraphs.indices, id: \.self) { p in
                            FlowLayout(spacing: textSize * 0.28, lineSpacing: textSize * 0.5) {
                                ForEach(paragraphs[p]) { token in
                                    word(token)
                                }
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                }
                .onChange(of: engine.index) { _, _ in
                    let w = engine.currentWordRange.lowerBound
                    // 너무 자주 스크롤하면 어지러워서 몇 줄마다 한 번씩
                    if w < lastScrolledWord || w - lastScrolledWord >= 12 {
                        lastScrolledWord = w
                        withAnimation(.easeInOut(duration: 0.4)) {
                            proxy.scrollTo(w, anchor: UnitPoint(x: 0.5, y: 0.3))
                        }
                    }
                }
            }

            Divider()
            ReaderControls(engine: engine) {
                onFinish(engine.elapsed)
            }
        }
        .onDisappear { engine.stop() }
    }

    private func word(_ token: Token) -> some View {
        let range = engine.currentWordRange
        let isCurrent = range.contains(token.id)
        let isRead = token.id < range.lowerBound
        return Text(token.text)
            .font(.system(size: textSize, design: .serif))
            .foregroundStyle(isRead ? Color.secondary : Color.primary)
            .padding(.horizontal, 2)
            .background(
                isCurrent ? Color.yellow.opacity(0.5) : Color.clear,
                in: RoundedRectangle(cornerRadius: 4)
            )
            .id(token.id)
            .onTapGesture { engine.jump(toWord: token.id) }
    }
}

/// 단어를 왼쪽부터 채우고 줄이 넘치면 다음 줄로 넘기는 레이아웃
struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += lineHeight + lineSpacing
                x = 0
                lineHeight = 0
            }
            x += size.width
            widest = max(widest, x)
            x += spacing
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: proposal.width ?? widest, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > bounds.width {
                y += lineHeight + lineSpacing
                x = 0
                lineHeight = 0
            }
            view.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
