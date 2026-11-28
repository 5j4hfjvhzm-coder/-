import SwiftUI

/// 읽기 → 문제 → 결과 순서로 진행하는 전체 화면
struct ReadingFlowView: View {
    @EnvironmentObject private var store: Store
    let config: ReadingConfig
    /// 닫을 때 호출. 다시 읽기를 고르면 새 속도를 넘겨줘요.
    let onClose: (Int?) -> Void

    private enum Phase {
        case reading
        case quiz(seconds: Double)
        case result(Session)
    }

    @State private var phase: Phase = .reading

    var body: some View {
        Group {
            switch phase {
            case .reading:
                reader
            case .quiz(let seconds):
                QuizView(questions: config.passage.questions) { correct in
                    finish(seconds: seconds, correct: correct)
                }
            case .result(let session):
                ResultView(session: session, passage: config.passage) { next in
                    onClose(next)
                }
            }
        }
    }

    @ViewBuilder
    private var reader: some View {
        switch config.mode {
        case .rsvp:
            RSVPReaderView(config: config, onFinish: readingDone, onCancel: { onClose(nil) })
        case .pacer:
            PacerReaderView(config: config, onFinish: readingDone, onCancel: { onClose(nil) })
        case .free:
            FreeReaderView(config: config, onFinish: readingDone, onCancel: { onClose(nil) })
        }
    }

    private func readingDone(seconds: Double) {
        if config.passage.questions.isEmpty {
            finish(seconds: seconds, correct: 0)
        } else {
            withAnimation { phase = .quiz(seconds: seconds) }
        }
    }

    private func finish(seconds: Double, correct: Int) {
        let s = Session(
            passageID: config.passage.id,
            passageTitle: config.passage.title,
            mode: config.mode,
            targetWPM: config.mode.usesTargetWPM ? config.wpm : nil,
            words: config.passage.wordCount,
            seconds: seconds,
            correct: correct,
            total: config.passage.questions.count
        )
        store.record(s)
        withAnimation { phase = .result(s) }
    }
}

// MARK: - 공통 위쪽 바

struct ReaderTopBar: View {
    let title: String
    let progress: Double
    let trailing: String
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.title3.weight(.semibold))
                        .padding(8)
                }
                .tint(Color.secondary)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                Text(trailing)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 56, alignment: .trailing)
            }
            ProgressView(value: progress)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

// MARK: - 속도 조절 + 재생 버튼

struct ReaderControls: View {
    @ObservedObject var engine: ReaderEngine
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Button { engine.wpm = max(100, engine.wpm - 25) } label: {
                    Image(systemName: "minus").frame(width: 30, height: 30)
                }
                .buttonStyle(.bordered)
                Slider(value: $engine.wpm, in: 100...1000, step: 25)
                Button { engine.wpm = min(1000, engine.wpm + 25) } label: {
                    Image(systemName: "plus").frame(width: 30, height: 30)
                }
                .buttonStyle(.bordered)
            }
            Text("\(Int(engine.wpm)) WPM")
                .font(.headline.monospacedDigit())

            HStack(spacing: 36) {
                Button { engine.back() } label: {
                    Image(systemName: "backward.end.fill").font(.title2)
                }
                Button { engine.toggle() } label: {
                    Image(systemName: engine.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 64))
                }
                Button { engine.forward() } label: {
                    Image(systemName: "forward.end.fill").font(.title2)
                }
            }

            if engine.isFinished {
                Button(action: onDone) {
                    Text("다 읽었어요").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Text("남은 시간 약 \(engine.remainingEstimate.durationText) · 화면을 탭해도 멈춰요")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}
