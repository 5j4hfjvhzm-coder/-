import Foundation

enum ImportError: LocalizedError {
    case encoding, empty

    var errorDescription: String? {
        switch self {
        case .encoding: return "글자 인코딩을 읽을 수 없어요."
        case .empty: return "단어가 없어요. 첫 줄 열 이름(단어, 의미 …)을 확인해 주세요."
        }
    }
}

/// 단어장과 최고 기록을 기기에 저장해요
@MainActor
final class Store: ObservableObject {
    /// 가져온 단어장 (기본 단어장은 저장하지 않아요)
    @Published private(set) var userDecks: [Deck] = []
    @Published var selectedID: String {
        didSet { UserDefaults.standard.set(selectedID, forKey: "selectedDeck") }
    }
    /// 게임별 최고 기록 (Game.rawValue → 점수)
    @Published private(set) var best: [String: Int] = [:]

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("wordgames.json")
        selectedID = UserDefaults.standard.string(forKey: "selectedDeck") ?? Deck.builtIns[0].id
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([Deck].self, from: data) {
            userDecks = saved
        }
        if let saved = UserDefaults.standard.dictionary(forKey: "bestScores") as? [String: Int] {
            best = saved
        }
    }

    var decks: [Deck] { Deck.builtIns + userDecks }

    var selected: Deck { decks.first { $0.id == selectedID } ?? Deck.builtIns[0] }

    private func save() {
        do {
            let data = try JSONEncoder().encode(userDecks)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("저장 실패: \(error)")
        }
    }

    /// 기록을 남기고, 최고 기록이면 true
    @discardableResult
    func record(_ game: Game, score: Int) -> Bool {
        guard score > 0 else { return false }
        let old = best[game.rawValue]
        let better: Bool
        if let old {
            better = game.lowerIsBetter ? score < old : score > old
        } else {
            better = true
        }
        if better {
            best[game.rawValue] = score
            UserDefaults.standard.set(best, forKey: "bestScores")
        }
        return better
    }

    func resetBest() {
        best = [:]
        UserDefaults.standard.removeObject(forKey: "bestScores")
    }

    /// CSV 파일을 새 단어장으로 가져와서 선택해요.
    func importFile(_ url: URL) throws {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        guard let text = CSV.decode(data) else { throw ImportError.encoding }
        let words = CSV.words(from: CSV.parse(text))
        guard !words.isEmpty else { throw ImportError.empty }
        let deck = Deck(name: url.deletingPathExtension().lastPathComponent, words: words)
        userDecks.append(deck)
        save()
        selectedID = deck.id
    }

    func delete(_ id: String) {
        userDecks.removeAll { $0.id == id }
        save()
        if selectedID == id { selectedID = Deck.builtIns[0].id }
    }
}
