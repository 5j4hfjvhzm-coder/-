import SwiftUI

struct ResultLine: Identifiable {
    let label: String
    let value: String
    var id: String { label }
}

/// 게임이 끝나면 나오는 결과 카드
struct ResultCard: View {
    let game: Game
    let headline: String
    let lines: [ResultLine]
    let isRecord: Bool
    let best: Int?
    let onRetry: () -> Void
    let onExit: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(isRecord ? "🏆" : game.emoji)
                    .font(.system(size: 60))
                Text(headline)
                    .font(.title.bold())
                if isRecord {
                    Text("새 최고 기록!")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.orange, in: Capsule())
                }
                VStack(spacing: 8) {
                    ForEach(lines) { line in
                        HStack {
                            Text(line.label).foregroundStyle(.secondary)
                            Spacer()
                            Text(line.value).bold()
                        }
                    }
                    if let best {
                        Divider()
                        HStack {
                            Text("최고 기록").foregroundStyle(.secondary)
                            Spacer()
                            Text(game.format(best)).bold()
                        }
                    }
                }
                .font(.body)
                .padding()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))

                HStack(spacing: 12) {
                    Button(action: onExit) {
                        Text("나가기").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    Button(action: onRetry) {
                        Text("다시 하기").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(game.color)
                }
                .controlSize(.large)
            }
            .padding(24)
            .frame(maxWidth: 380)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 28))
            .shadow(radius: 20)
            .padding()
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }
}

/// 좌우로 흔들리는 효과 (틀렸을 때)
struct Shake: GeometryEffect {
    var travel: CGFloat = 8
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: travel * sin(animatableData * .pi * 4), y: 0))
    }
}
