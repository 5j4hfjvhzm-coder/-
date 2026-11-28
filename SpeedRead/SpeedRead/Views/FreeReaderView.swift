import SwiftUI

/// 자유 읽기: 내 속도대로 읽고 걸린 시간으로 WPM을 재요.
struct FreeReaderView: View {
    let config: ReadingConfig
    let onFinish: (Double) -> Void
    let onCancel: () -> Void

    @State private var startDate: Date?

    private var textSize: Double { config.settings.textSize }

    var body: some View {
        VStack(spacing: 0) {
            ReaderTopBar(
                title: config.passage.title,
                progress: 0,
                trailing: "\(config.passage.wordCount)단어",
                onClose: onCancel
            )

            ZStack {
                ScrollView {
                    Text(config.passage.text)
                        .font(.system(size: textSize, design: .serif))
                        .lineSpacing(textSize * 0.45)
                        .frame(maxWidth: 720, alignment: .leading)
                        .padding()
                        .frame(maxWidth: .infinity)
                }
                .blur(radius: startDate == nil ? 10 : 0)
                .allowsHitTesting(startDate != nil)

                if startDate == nil {
                    VStack(spacing: 16) {
                        Image(systemName: "stopwatch").font(.system(size: 48))
                        Text("시작을 누르면 글이 보이고 시간이 재져요.\n평소처럼 뜻을 이해하며 읽어 보세요.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                        Button {
                            withAnimation { startDate = Date() }
                        } label: {
                            Text("시작").font(.headline).frame(width: 160).padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(24)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .padding()
                }
            }

            if let start = startDate {
                Divider()
                HStack {
                    TimelineView(.periodic(from: start, by: 1)) { ctx in
                        Label(ctx.date.timeIntervalSince(start).durationText, systemImage: "timer")
                            .font(.headline.monospacedDigit())
                    }
                    Spacer()
                    Button {
                        onFinish(Date().timeIntervalSince(start))
                    } label: {
                        Text("다 읽었어요").font(.headline).padding(.horizontal, 8).padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
        }
    }
}
