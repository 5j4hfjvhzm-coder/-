import SwiftUI
import UIKit

/// 단어 하나
struct Word: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var w: String
    var m: String
    /// 예문 (없으면 빈 문자열)
    var e: String = ""

    /// 게임 화면에 맞게 줄인 뜻 (첫 번째 뜻만)
    var shortMeaning: String {
        let first = m.split(whereSeparator: { $0 == "\n" || $0 == ";" }).first.map(String.init) ?? m
        let t = first.trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? m : t
    }

    /// 예문에서 이 단어를 ____ 로 가린 문장. 예문에 단어가 없으면 nil
    var blankedExample: String? {
        guard !e.isEmpty, e.range(of: w, options: .caseInsensitive) != nil else { return nil }
        return e.replacingOccurrences(of: w, with: "____", options: .caseInsensitive)
    }
}

struct Deck: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var words: [Word]
    var builtIn = false

    /// 같은 단어나 같은 뜻이 겹치지 않게 골라요 (게임에서 정답이 두 개가 되지 않도록)
    func pick(_ n: Int, from source: [Word]? = nil) -> [Word] {
        var seenW = Set<String>()
        var seenM = Set<String>()
        var out: [Word] = []
        for word in (source ?? words).shuffled() {
            let kw = word.w.lowercased()
            let km = word.shortMeaning
            guard !kw.isEmpty, !km.isEmpty, !seenW.contains(kw), !seenM.contains(km) else { continue }
            seenW.insert(kw)
            seenM.insert(km)
            out.append(word)
            if out.count == n { break }
        }
        return out
    }

    /// 겹치지 않는 단어 수
    var playableCount: Int { pick(Int.max).count }
}

/// 게임 종류
enum Game: String, CaseIterable, Identifiable, Hashable {
    case match, rain, spell

    var id: String { rawValue }

    var title: String {
        switch self {
        case .match: return "짝 맞추기"
        case .rain: return "단어 비"
        case .spell: return "철자 퍼즐"
        }
    }

    var emoji: String {
        switch self {
        case .match: return "🃏"
        case .rain: return "🌧️"
        case .spell: return "🔤"
        }
    }

    var summary: String {
        switch self {
        case .match: return "단어와 뜻 카드를 짝지어 모두 없애요. 빠를수록 좋아요!"
        case .rain: return "떨어지는 뜻이 바닥에 닿기 전에 알맞은 단어를 눌러요."
        case .spell: return "뜻을 보고 흩어진 글자 조각으로 단어 철자를 완성해요."
        }
    }

    var color: Color {
        switch self {
        case .match: return Color(red: 0.98, green: 0.55, blue: 0.25)
        case .rain: return Color(red: 0.25, green: 0.55, blue: 0.95)
        case .spell: return Color(red: 0.30, green: 0.75, blue: 0.45)
        }
    }

    /// 게임에 필요한 최소 단어 수
    var minWords: Int {
        switch self {
        case .match: return 3
        case .rain: return 4
        case .spell: return 1
        }
    }

    /// 짝 맞추기는 기록(시간)이 짧을수록 좋아요
    var lowerIsBetter: Bool { self == .match }

    func format(_ score: Int) -> String {
        switch self {
        case .match: return String(format: "%.1f초", Double(score) / 10)
        case .rain, .spell: return "\(score)점"
        }
    }
}

@MainActor
enum Haptics {
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
}
