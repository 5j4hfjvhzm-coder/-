import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: Store
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SummaryHeader()
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)

                ForEach([Level.easy, .medium, .hard]) { level in
                    Section(level.label) {
                        ForEach(store.passages(for: level)) { p in
                            NavigationLink(value: p) { PassageRow(passage: p) }
                        }
                    }
                }

                Section {
                    ForEach(store.customPassages) { p in
                        NavigationLink(value: p) { PassageRow(passage: p) }
                    }
                    .onDelete(perform: store.deleteCustom)
                    Button {
                        showingAdd = true
                    } label: {
                        Label("내 글 추가하기", systemImage: "plus.circle")
                    }
                } header: {
                    Text("내 글")
                } footer: {
                    Text("뉴스, 교과서, 원서 등 읽고 싶은 영어 글을 붙여 넣어 연습할 수 있어요. 내 글에는 문제가 없어서 속도만 재요.")
                }
            }
            .navigationTitle("영어 속독")
            .navigationDestination(for: Passage.self) { PassageDetailView(passage: $0) }
            .sheet(isPresented: $showingAdd) { AddPassageView() }
        }
    }
}

private struct SummaryHeader: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        HStack(spacing: 12) {
            StatTile(title: "최근 평균", value: store.recentAverageWPM.map { "\($0)" } ?? "–", unit: "WPM")
            StatTile(title: "최고 기록", value: store.bestWPM.map { "\($0)" } ?? "–", unit: "WPM")
            StatTile(title: "연속", value: "\(store.streak)", unit: "일 🔥")
        }
        .padding(.vertical, 8)
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let unit: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold()).monospacedDigit()
            Text(unit).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct PassageRow: View {
    @EnvironmentObject private var store: Store
    let passage: Passage

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(passage.title).font(.headline)
            HStack(spacing: 8) {
                if !passage.koTitle.isEmpty {
                    Text(passage.koTitle)
                }
                Text("\(passage.wordCount)단어")
                if let best = store.bestWPM(for: passage.id) {
                    Text("최고 \(best) WPM").foregroundStyle(Color.accentColor)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

struct AddPassageView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var text = ""

    private var wordCount: Int { Tokenizer.words(text).count }

    var body: some View {
        NavigationStack {
            Form {
                Section("제목") {
                    TextField("예: BBC 기사", text: $title)
                }
                Section {
                    TextEditor(text: $text)
                        .frame(minHeight: 240)
                        .font(.body)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    if UIPasteboard.general.hasStrings {
                        Button {
                            text = UIPasteboard.general.string ?? text
                        } label: {
                            Label("클립보드에서 붙여넣기", systemImage: "doc.on.clipboard")
                        }
                    }
                } header: {
                    Text("영어 본문")
                } footer: {
                    Text("\(wordCount)단어")
                }
            }
            .navigationTitle("내 글 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        store.addCustom(title: title, text: text)
                        dismiss()
                    }
                    .disabled(wordCount < 10)
                }
            }
        }
    }
}
