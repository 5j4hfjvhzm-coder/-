import Foundation

enum Tokenizer {
    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    /// 단어를 size개씩 묶어요. 문장이 끝나면(. ! ?) 묶음도 거기서 끊어요.
    static func chunks(_ words: [String], size: Int) -> [[String]] {
        let size = max(1, size)
        var result: [[String]] = []
        var current: [String] = []
        for w in words {
            current.append(w)
            if current.count >= size || endsSentence(w) {
                result.append(current)
                current = []
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    static func endsSentence(_ word: String) -> Bool {
        let trimmed = word.trimmingCharacters(in: CharacterSet(charactersIn: "\"'”’)]"))
        guard let last = trimmed.last else { return false }
        return ".!?".contains(last)
    }

    static func endsClause(_ word: String) -> Bool {
        guard let last = word.last else { return false }
        return ",;:—–".contains(last)
    }

    /// 묶음 하나를 보여줄 시간의 배율. 문장 끝·쉼표·긴 단어에서 조금 더 머물러요.
    static func delayMultiplier(_ chunk: [String], pauseOnPunctuation: Bool) -> Double {
        guard let last = chunk.last else { return 1 }
        var m = 1.0
        if pauseOnPunctuation {
            if endsSentence(last) { m += 0.8 }
            else if endsClause(last) { m += 0.4 }
        }
        let longWords = chunk.filter { letterCount($0) > 8 }.count
        m += 0.2 * Double(longWords) / Double(chunk.count)
        return m
    }

    static func letterCount(_ word: String) -> Int {
        word.filter { $0.isLetter || $0.isNumber }.count
    }

    /// 눈이 머무는 글자(ORP) 위치. 단어 앞 따옴표 등은 건너뛰어요.
    static func focusIndex(_ word: String) -> Int {
        let chars = Array(word)
        guard !chars.isEmpty else { return 0 }
        let start = chars.firstIndex(where: { $0.isLetter || $0.isNumber }) ?? 0
        let n = letterCount(word)
        let offset: Int
        switch n {
        case 0...1: offset = 0
        case 2...5: offset = 1
        case 6...9: offset = 2
        case 10...13: offset = 3
        default: offset = 4
        }
        return min(chars.count - 1, start + offset)
    }

    /// (앞부분, 초점 글자, 뒷부분)
    static func splitFocus(_ word: String) -> (String, String, String) {
        let chars = Array(word)
        guard !chars.isEmpty else { return ("", "", "") }
        let i = focusIndex(word)
        return (String(chars[..<i]), String(chars[i]), String(chars[(i + 1)...]))
    }
}
