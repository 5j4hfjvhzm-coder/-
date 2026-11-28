import Foundation

enum Level: String, Codable, CaseIterable, Identifiable {
    case easy, medium, hard, custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .easy: return "초급"
        case .medium: return "중급"
        case .hard: return "고급"
        case .custom: return "내 글"
        }
    }

    /// 처음 시작할 때 권장하는 속도
    var suggestedWPM: Int {
        switch self {
        case .easy: return 200
        case .medium: return 250
        case .hard: return 300
        case .custom: return 250
        }
    }
}

struct Question: Codable, Hashable {
    let prompt: String
    let choices: [String]
    let answer: Int
}

struct Passage: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var koTitle: String
    var level: Level
    var text: String
    var questions: [Question]

    var isCustom: Bool { level == .custom }
    var wordCount: Int { Tokenizer.words(text).count }
}

enum ReadingMode: String, Codable, CaseIterable, Identifiable {
    case rsvp, pacer, free

    var id: String { rawValue }

    var label: String {
        switch self {
        case .rsvp: return "한 단어씩"
        case .pacer: return "가이드 읽기"
        case .free: return "자유 읽기"
        }
    }

    var icon: String {
        switch self {
        case .rsvp: return "bolt.horizontal.fill"
        case .pacer: return "text.line.first.and.arrowtriangle.forward"
        case .free: return "stopwatch"
        }
    }

    var detail: String {
        switch self {
        case .rsvp: return "화면 가운데에 단어가 정한 속도로 한 개씩 나타나요. 눈을 움직이지 않아서 속도를 올리기 좋아요."
        case .pacer: return "전체 글에서 읽을 부분이 정한 속도로 하이라이트돼요. 실제 글 읽기에 가까운 연습이에요."
        case .free: return "내 속도대로 읽고 다 읽으면 버튼을 눌러요. 지금 읽기 속도(WPM)를 재요."
        }
    }

    /// 속도(WPM)를 미리 정하는 모드인지
    var usesTargetWPM: Bool { self != .free }
}

struct Session: Identifiable, Codable, Hashable {
    var id = UUID()
    var date = Date()
    var passageID: String
    var passageTitle: String
    var mode: ReadingMode
    var targetWPM: Int?
    var words: Int
    var seconds: Double
    var correct: Int
    var total: Int

    /// 실제로 읽은 속도
    var wpm: Int {
        guard seconds > 0 else { return 0 }
        return Int((Double(words) / (seconds / 60)).rounded())
    }

    /// 이해도 0...1 (문제가 없으면 nil)
    var comprehension: Double? {
        total > 0 ? Double(correct) / Double(total) : nil
    }

    /// 유효 속도 = 속도 × 이해도
    var effectiveWPM: Int {
        guard let c = comprehension else { return wpm }
        return Int((Double(wpm) * c).rounded())
    }
}

struct Settings: Codable, Equatable {
    var defaultWPM: Int = 250
    var chunkSize: Int = 1
    var fontSize: Double = 40
    var pauseOnPunctuation = true
    var highlightFocus = true
    var textSize: Double = 20
}

extension Double {
    /// 1분 12초 / 45초 형식
    var durationText: String {
        let s = Int(self.rounded())
        if s < 60 { return "\(s)초" }
        let m = s / 60, r = s % 60
        return r == 0 ? "\(m)분" : "\(m)분 \(r)초"
    }
}
