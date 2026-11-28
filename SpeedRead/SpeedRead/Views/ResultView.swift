import SwiftUI

struct ResultView: View {
    @EnvironmentObject private var store: Store
    let session: Session
    let passage: Passage
    /// 닫기(nil) 또는 다시 읽기(새 속도)
    let onClose: (Int?) -> Void

    private var good: Bool { (session.comprehension ?? 1) >= 0.66 }

    /// 다음에 도전할 속도
    private var nextWPM: Int {
        let base = session.targetWPM ?? Int((Double(session.wpm) / 25).rounded()) * 25
        return min(1000, max(100, base + (good ? 25 : -25)))
    }

    private var previousBest: Int? {
        store.sessions(for: passage.id)
            .filter { $0.id != session.id }
            .map(\.wpm)
            .max()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text(good ? "잘했어요! 🎉" : "조금 천천히 해 볼까요?")
                    .font(.title.bold())
                    .padding(.top, 32)

                VStack(spacing: 4) {
                    Text("\(session.wpm)")
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("WPM (분당 단어 수)")
                        .foregroundStyle(.secondary)
                    if let best = previousBest, session.wpm > best {
                        Label("이 글 최고 기록 경신! (이전 \(best))", systemImage: "trophy.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)
                            .padding(.top, 4)
                    }
                }

                HStack(spacing: 12) {
                    StatTile(title: "걸린 시간", value: session.seconds.durationText, unit: "\(session.words)단어")
                    if let c = session.comprehension {
                        StatTile(title: "이해도", value: "\(Int((c * 100).rounded()))%", unit: "\(session.correct)/\(session.total) 정답")
                        StatTile(title: "유효 속도", value: "\(session.effectiveWPM)", unit: "WPM × 이해도")
                    }
                }

                if let target = session.targetWPM, target != session.wpm {
                    Text("목표 \(target) WPM · 문장 끝과 쉼표에서 잠깐 쉬어서 실제 속도는 조금 느리게 나와요.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                Text(advice)
                    .font(.callout)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))

                VStack(spacing: 12) {
                    if session.mode.usesTargetWPM {
                        Button {
                            onClose(nextWPM)
                        } label: {
                            Label("\(nextWPM) WPM으로 다시 읽기", systemImage: good ? "hare.fill" : "tortoise.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    Button {
                        onClose(nil)
                    } label: {
                        Text("닫기").frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
    }

    private var advice: String {
        guard let c = session.comprehension else {
            return "내 글에는 문제가 없어서 속도만 기록했어요. 내용을 잘 이해했다면 다음엔 속도를 조금 올려 보세요."
        }
        if c >= 1 {
            return "모두 맞혔어요. 이해도를 유지하면서 25 WPM씩 올려 보세요. 한 번에 크게 올리는 것보다 조금씩 올리는 게 효과적이에요."
        } else if c >= 0.66 {
            return "대부분 이해했어요. 같은 수준의 글로 몇 번 더 연습한 뒤 속도를 올려 보세요."
        } else {
            return "속도에 비해 이해도가 낮아요. 속도를 조금 낮추고 문장의 핵심 단어(주어·동사)에 집중해 보세요."
        }
    }
}
