import SwiftUI

/// 읽기 한 번에 필요한 설정
struct ReadingConfig: Identifiable {
    let id = UUID()
    let passage: Passage
    let mode: ReadingMode
    let wpm: Int
    let settings: Settings
}

struct PassageDetailView: View {
    @EnvironmentObject private var store: Store
    let passage: Passage

    @State private var mode: ReadingMode = .rsvp
    @State private var wpm: Double = 250
    @State private var config: ReadingConfig?
    @State private var didSetup = false

    private var history: [Session] {
        store.sessions(for: passage.id).sorted { $0.date > $1.date }
    }

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(passage.title).font(.title2.bold())
                    HStack {
                        Text(passage.level.label)
                            .font(.caption.bold())
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Color.accentColor.opacity(0.15), in: Capsule())
                        if !passage.koTitle.isEmpty { Text(passage.koTitle) }
                        Text("· \(passage.wordCount)단어")
                        if !passage.questions.isEmpty { Text("· \(passage.questions.count)문제") }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("읽기 방법") {
                Picker("읽기 방법", selection: $mode) {
                    ForEach(ReadingMode.allCases) { m in
                        Label(m.label, systemImage: m.icon).tag(m)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
                Text(mode.detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if mode.usesTargetWPM {
                Section {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("속도")
                            Spacer()
                            Text("\(Int(wpm)) WPM").bold().monospacedDigit()
                        }
                        Slider(value: $wpm, in: 100...1000, step: 25)
                        HStack {
                            ForEach([150, 250, 350, 500], id: \.self) { v in
                                Button("\(v)") { wpm = Double(v) }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }
                } header: {
                    Text("목표 속도")
                } footer: {
                    Text("예상 시간 약 \((Double(passage.wordCount) / wpm * 60).durationText) · 원어민 평균은 보통 200~300 WPM 정도로 알려져 있어요.")
                }
            }

            Section {
                Button {
                    config = ReadingConfig(passage: passage, mode: mode, wpm: Int(wpm), settings: store.settings)
                } label: {
                    Label("읽기 시작", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            if !history.isEmpty {
                Section("이 글 기록") {
                    ForEach(history.prefix(10)) { s in
                        SessionRow(session: s, showTitle: false)
                    }
                }
            }
        }
        .navigationTitle(passage.koTitle.isEmpty ? passage.title : passage.koTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !didSetup else { return }
            didSetup = true
            // 이 글을 읽은 적이 있으면 지난 속도에서 조금 올려서 시작
            if let last = history.first, let target = last.targetWPM {
                let good = (last.comprehension ?? 1) >= 0.66
                wpm = Double(min(1000, target + (good ? 25 : 0)))
                mode = last.mode
            } else {
                wpm = Double(store.settings.defaultWPM)
            }
        }
        .fullScreenCover(item: $config) { c in
            ReadingFlowView(config: c) { next in
                config = nil
                if let next {
                    wpm = Double(next)
                    // 화면이 닫힌 뒤 다시 열어요
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        config = ReadingConfig(passage: passage, mode: mode, wpm: next, settings: store.settings)
                    }
                }
            }
        }
    }
}

struct SessionRow: View {
    let session: Session
    var showTitle = true

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                if showTitle {
                    Text(session.passageTitle).font(.subheadline.bold()).lineLimit(1)
                }
                Text("\(session.date.formatted(date: .abbreviated, time: .shortened)) · \(session.mode.label)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(session.wpm) WPM").font(.subheadline.bold()).monospacedDigit()
                if let c = session.comprehension {
                    Text("이해도 \(Int((c * 100).rounded()))%")
                        .font(.caption)
                        .foregroundStyle(c >= 0.66 ? .green : .orange)
                }
            }
        }
    }
}
