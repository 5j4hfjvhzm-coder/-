import Foundation
import SwiftUI

final class Store: ObservableObject {
    @Published var sessions: [Session] = [] { didSet { save(sessions, key: Keys.sessions) } }
    @Published var customPassages: [Passage] = [] { didSet { save(customPassages, key: Keys.custom) } }
    @Published var settings = Settings() { didSet { save(settings, key: Keys.settings) } }

    private enum Keys {
        static let sessions = "sessions.v1"
        static let custom = "customPassages.v1"
        static let settings = "settings.v1"
    }

    init() {
        sessions = load(Keys.sessions) ?? []
        customPassages = load(Keys.custom) ?? []
        settings = load(Keys.settings) ?? Settings()
    }

    // MARK: - Passages

    func passages(for level: Level) -> [Passage] {
        level == .custom ? customPassages : Library.passages.filter { $0.level == level }
    }

    func addCustom(title: String, text: String) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let p = Passage(
            id: "custom-" + UUID().uuidString,
            title: t.isEmpty ? "내 글 \(customPassages.count + 1)" : t,
            koTitle: "",
            level: .custom,
            text: text.trimmingCharacters(in: .whitespacesAndNewlines),
            questions: []
        )
        customPassages.insert(p, at: 0)
    }

    func deleteCustom(at offsets: IndexSet) {
        customPassages.remove(atOffsets: offsets)
    }

    // MARK: - Sessions

    func record(_ s: Session) {
        sessions.append(s)
    }

    func deleteSessions(ids: Set<UUID>) {
        sessions.removeAll { ids.contains($0.id) }
    }

    func sessions(for passageID: String) -> [Session] {
        sessions.filter { $0.passageID == passageID }
    }

    func bestWPM(for passageID: String) -> Int? {
        sessions(for: passageID).map(\.wpm).max()
    }

    var bestWPM: Int? { sessions.map(\.wpm).max() }

    /// 최근 10번 평균
    var recentAverageWPM: Int? {
        let recent = sessions.suffix(10)
        guard !recent.isEmpty else { return nil }
        return recent.map(\.wpm).reduce(0, +) / recent.count
    }

    var averageComprehension: Double? {
        let c = sessions.suffix(10).compactMap(\.comprehension)
        guard !c.isEmpty else { return nil }
        return c.reduce(0, +) / Double(c.count)
    }

    /// 오늘(또는 어제)까지 연속으로 연습한 날 수
    var streak: Int {
        let cal = Calendar.current
        let days = Set(sessions.map { cal.startOfDay(for: $0.date) })
        var day = cal.startOfDay(for: Date())
        if !days.contains(day) {
            day = cal.date(byAdding: .day, value: -1, to: day)!
        }
        var count = 0
        while days.contains(day) {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    var todayCount: Int {
        sessions.filter { Calendar.current.isDateInToday($0.date) }.count
    }

    // MARK: - Persistence

    private func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load<T: Decodable>(_ key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
