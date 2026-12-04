import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @EnvironmentObject private var store: Store
    @State private var showDecks = false
    @AppStorage("speechOn") private var speechOn = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    deckCard
                    ForEach(Game.allCases) { game in
                        gameCard(game)
                    }
                }
                .padding()
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("단어 게임")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        speechOn.toggle()
                    } label: {
                        Image(systemName: speechOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    }
                    .accessibilityLabel(speechOn ? "발음 듣기 끄기" : "발음 듣기 켜기")
                }
            }
            .navigationDestination(for: Game.self) { game in
                switch game {
                case .match: MatchGameView(deck: store.selected)
                case .rain: RainGameView(deck: store.selected)
                case .spell: SpellGameView(deck: store.selected)
                }
            }
            .sheet(isPresented: $showDecks) {
                DecksView()
            }
        }
    }

    private var deckCard: some View {
        Button {
            showDecks = true
        } label: {
            HStack(spacing: 12) {
                Text("📚").font(.largeTitle)
                VStack(alignment: .leading, spacing: 2) {
                    Text("게임에 쓸 단어장")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(store.selected.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("단어 \(store.selected.words.count)개")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("바꾸기")
                    .font(.subheadline.bold())
                Image(systemName: "chevron.right")
                    .font(.caption)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private func gameCard(_ game: Game) -> some View {
        let enough = store.selected.playableCount >= game.minWords
        return NavigationLink(value: game) {
            HStack(spacing: 16) {
                Text(game.emoji)
                    .font(.system(size: 44))
                    .frame(width: 72, height: 72)
                    .background(.white.opacity(0.25), in: RoundedRectangle(cornerRadius: 18))
                VStack(alignment: .leading, spacing: 6) {
                    Text(game.title)
                        .font(.title2.bold())
                    Text(enough ? game.summary : "단어가 \(game.minWords)개 이상 있어야 해요")
                        .font(.subheadline)
                        .multilineTextAlignment(.leading)
                        .opacity(0.9)
                    if let b = store.best[game.rawValue] {
                        Text("🏆 최고 기록 \(game.format(b))")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.white.opacity(0.25), in: Capsule())
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.title3)
            }
            .foregroundStyle(.white)
            .padding()
            .background(game.color.gradient, in: RoundedRectangle(cornerRadius: 22))
            .opacity(enough ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .disabled(!enough)
    }
}

/// 단어장 고르기 / 가져오기 / 지우기
struct DecksView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var importing = false
    @State private var errorText: String?
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.decks) { deck in
                        Button {
                            store.selectedID = deck.id
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(deck.name).foregroundStyle(.primary)
                                    Text("단어 \(deck.words.count)개")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if deck.id == store.selectedID {
                                    Image(systemName: "checkmark").foregroundStyle(.tint)
                                }
                            }
                        }
                        .deleteDisabled(deck.builtIn)
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { store.decks[$0] }.filter { !$0.builtIn }.map(\.id)
                        for id in ids { store.delete(id) }
                    }
                } header: {
                    Text("단어장")
                } footer: {
                    Text("가져온 단어장은 왼쪽으로 밀어서 지울 수 있어요.")
                }

                Section {
                    Button {
                        importing = true
                    } label: {
                        Label("CSV 파일 가져오기", systemImage: "square.and.arrow.down")
                    }
                } footer: {
                    Text("빈칸 단어장·가리기 단어장과 같은 CSV 형식이에요. 첫 줄 열 이름에서 단어(W), 의미(M), 예문(E) 열을 읽어요. 열 이름이 없으면 첫 열=단어, 둘째 열=뜻, 셋째 열=예문이에요. (UTF-8 / EUC-KR)")
                }

                Section {
                    Button("최고 기록 지우기", role: .destructive) {
                        confirmReset = true
                    }
                }
            }
            .navigationTitle("단어장")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.commaSeparatedText, .plainText, .text], allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls):
                    var errors: [String] = []
                    for url in urls {
                        do {
                            try store.importFile(url)
                        } catch {
                            errors.append("\(url.lastPathComponent): \(error.localizedDescription)")
                        }
                    }
                    errorText = errors.isEmpty ? nil : errors.joined(separator: "\n")
                case .failure(let error):
                    errorText = error.localizedDescription
                }
            }
            .alert("가져오지 못했어요", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
                Button("확인", role: .cancel) {}
            } message: {
                Text(errorText ?? "")
            }
            .confirmationDialog("모든 게임의 최고 기록을 지울까요?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("지우기", role: .destructive) { store.resetBest() }
            }
        }
    }
}
