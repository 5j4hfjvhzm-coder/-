import SwiftUI

/// 다 읽은 뒤 내용 이해 문제 (글은 다시 볼 수 없어요)
struct QuizView: View {
    let questions: [Question]
    let onDone: (Int) -> Void

    @State private var index = 0
    @State private var selected: Int?
    @State private var correct = 0

    private var question: Question { questions[index] }
    private var isLast: Bool { index == questions.count - 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("이해도 확인").font(.headline)
                Spacer()
                Text("\(index + 1) / \(questions.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(index + (selected == nil ? 0 : 1)), total: Double(questions.count))

            Text(question.prompt)
                .font(.title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)

            VStack(spacing: 12) {
                ForEach(question.choices.indices, id: \.self) { i in
                    choiceButton(i)
                }
            }

            Spacer()

            if selected != nil {
                Button {
                    next()
                } label: {
                    Text(isLast ? "결과 보기" : "다음 문제")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
    }

    private func choiceButton(_ i: Int) -> some View {
        let answered = selected != nil
        let isAnswer = i == question.answer
        let isPicked = i == selected
        let color: Color = !answered ? .secondary : (isAnswer ? .green : (isPicked ? .red : .secondary))

        return Button {
            guard selected == nil else { return }
            selected = i
            if isAnswer { correct += 1 }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Text(["A", "B", "C", "D", "E"][min(i, 4)])
                    .font(.headline)
                    .frame(width: 28, height: 28)
                    .background(color.opacity(answered && (isAnswer || isPicked) ? 0.25 : 0.12), in: Circle())
                Text(question.choices[i])
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if answered && isAnswer {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                } else if answered && isPicked {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(answered && (isAnswer || isPicked) ? color : Color.secondary.opacity(0.3), lineWidth: 1.5)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private func next() {
        if isLast {
            onDone(correct)
        } else {
            selected = nil
            index += 1
        }
    }
}
