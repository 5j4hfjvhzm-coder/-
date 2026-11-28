import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $store.settings.defaultWPM, in: 100...1000, step: 25) {
                        HStack {
                            Text("처음 속도")
                            Spacer()
                            Text("\(store.settings.defaultWPM) WPM").foregroundStyle(.secondary).monospacedDigit()
                        }
                    }
                    Picker("한 번에 보여줄 단어", selection: $store.settings.chunkSize) {
                        Text("1개").tag(1)
                        Text("2개").tag(2)
                        Text("3개").tag(3)
                    }
                    Toggle("문장 끝·쉼표에서 잠깐 쉬기", isOn: $store.settings.pauseOnPunctuation)
                    Toggle("초점 글자 빨간색 표시", isOn: $store.settings.highlightFocus)
                } header: {
                    Text("한 단어씩 · 가이드 읽기")
                } footer: {
                    Text("단어를 2~3개씩 묶어 보면 한 번에 보는 범위(시야)를 넓히는 연습이 돼요. 초점 글자 표시는 단어를 1개씩 볼 때만 나와요. 가이드 읽기는 최소 2단어씩 하이라이트해요.")
                }

                Section("글자 크기") {
                    VStack(alignment: .leading) {
                        Text("한 단어씩: \(Int(store.settings.fontSize))pt")
                        Slider(value: $store.settings.fontSize, in: 24...72, step: 2)
                        Text("example")
                            .font(.system(size: store.settings.fontSize, weight: .medium, design: .serif))
                            .frame(maxWidth: .infinity)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    }
                    VStack(alignment: .leading) {
                        Text("가이드·자유 읽기: \(Int(store.settings.textSize))pt")
                        Slider(value: $store.settings.textSize, in: 14...32, step: 1)
                        Text("The quick reader saw the whole line.")
                            .font(.system(size: store.settings.textSize, design: .serif))
                    }
                }

                Section {
                    LabeledContent("WPM", value: "1분 동안 읽은 단어 수")
                    LabeledContent("유효 속도", value: "WPM × 이해도")
                    Text("속도만 올리고 내용을 놓치면 의미가 없어요. 이해도 70% 이상을 유지하면서 25 WPM씩 천천히 올리는 걸 추천해요.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("도움말")
                }

                Section {
                    Button("모든 기록 지우기", role: .destructive) { confirmReset = true }
                        .disabled(store.sessions.isEmpty)
                }
            }
            .navigationTitle("설정")
            .confirmationDialog("모든 읽기 기록을 지울까요?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("지우기", role: .destructive) { store.sessions.removeAll() }
            } message: {
                Text("내 글은 지워지지 않아요.")
            }
        }
    }
}
