import SwiftUI

/// 한 단어씩 (RSVP: 화면 가운데에 단어를 빠르게 하나씩 보여주기)
struct RSVPReaderView: View {
    let config: ReadingConfig
    let onFinish: (Double) -> Void
    let onCancel: () -> Void

    @StateObject private var engine: ReaderEngine

    init(config: ReadingConfig, onFinish: @escaping (Double) -> Void, onCancel: @escaping () -> Void) {
        self.config = config
        self.onFinish = onFinish
        self.onCancel = onCancel
        _engine = StateObject(wrappedValue: ReaderEngine(
            text: config.passage.text,
            wpm: config.wpm,
            chunkSize: config.settings.chunkSize,
            pauseOnPunctuation: config.settings.pauseOnPunctuation
        ))
    }

    var body: some View {
        VStack(spacing: 0) {
            ReaderTopBar(
                title: config.passage.title,
                progress: engine.progress,
                trailing: "\(engine.chunkStarts[engine.index])/\(engine.totalWords)",
                onClose: { engine.stop(); onCancel() }
            )

            Spacer()

            FocusWordView(
                chunk: engine.current,
                fontSize: config.settings.fontSize,
                highlight: config.settings.highlightFocus
            )
            .frame(height: config.settings.fontSize * 3.2)
            .contentShape(Rectangle())
            .onTapGesture { engine.toggle() }

            Group {
                if engine.isFinished {
                    Text("끝! 걸린 시간 \(engine.elapsed.durationText)")
                } else if !engine.isPlaying && engine.index == 0 {
                    Text("▶︎ 를 누르면 시작해요")
                } else if !engine.isPlaying {
                    Text("일시정지")
                } else {
                    Text(" ")
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            .padding(.top, 12)

            Spacer()

            ReaderControls(engine: engine) {
                onFinish(engine.elapsed)
            }
        }
        .onDisappear { engine.stop() }
    }
}

/// 단어 하나를 보여줄 때는 초점 글자를 빨갛게 표시하고 늘 같은 자리에 오게 해요.
struct FocusWordView: View {
    let chunk: [String]
    let fontSize: Double
    let highlight: Bool

    private var font: Font { .system(size: fontSize, weight: .medium, design: .serif) }

    var body: some View {
        GeometryReader { geo in
            let pivotX = geo.size.width * 0.4
            ZStack {
                // 위아래 눈금: 초점 글자가 올 자리
                if highlight && chunk.count == 1 {
                    Path { p in
                        let h = geo.size.height
                        let tick = fontSize * 0.4
                        p.move(to: CGPoint(x: pivotX, y: 0))
                        p.addLine(to: CGPoint(x: pivotX, y: tick))
                        p.move(to: CGPoint(x: pivotX, y: h - tick))
                        p.addLine(to: CGPoint(x: pivotX, y: h))
                    }
                    .stroke(Color.secondary.opacity(0.5), lineWidth: 2)
                }

                if chunk.count == 1 && highlight {
                    let parts = Tokenizer.splitFocus(chunk[0])
                    HStack(spacing: 0) {
                        Text(parts.0)
                            .frame(width: pivotX, alignment: .trailing)
                        Text(parts.1)
                            .foregroundStyle(.red)
                            .fixedSize()
                        Text(parts.2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    // 초점 글자의 가운데가 눈금에 오도록 반 글자만큼 왼쪽으로
                    .offset(x: -fontSize * 0.28)
                    .font(font)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxHeight: .infinity)
                } else {
                    Text(chunk.joined(separator: " "))
                        .font(font)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.4)
                        .padding(.horizontal)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }
}
