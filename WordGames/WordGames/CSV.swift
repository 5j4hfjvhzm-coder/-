import Foundation

enum CSV {
    /// 따옴표("...")와 셀 안 줄바꿈을 지원하는 CSV 파서
    static func parse(_ input: String) -> [[String]] {
        var text = input
        if text.hasPrefix("\u{FEFF}") { text.removeFirst() }
        var rows: [[String]] = []
        var row: [String] = []
        var cell = ""
        var quoted = false
        let chars = Array(text.unicodeScalars)
        var i = 0
        while i < chars.count {
            let h = chars[i]
            if quoted {
                if h == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        cell.unicodeScalars.append("\"")
                        i += 1
                    } else {
                        quoted = false
                    }
                } else {
                    cell.unicodeScalars.append(h)
                }
            } else if h == "\"" {
                quoted = true
            } else if h == "," {
                row.append(cell)
                cell = ""
            } else if h == "\n" || h == "\r" {
                if h == "\r" && i + 1 < chars.count && chars[i + 1] == "\n" { i += 1 }
                row.append(cell)
                rows.append(row)
                row = []
                cell = ""
            } else {
                cell.unicodeScalars.append(h)
            }
            i += 1
        }
        if !cell.isEmpty || !row.isEmpty {
            row.append(cell)
            rows.append(row)
        }
        return rows.filter { $0.contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty } }
    }

    /// 빈칸 단어장 CSV 형식을 읽어요. 첫 줄 열 이름으로 단어(W), 의미(M), 예문(E) 열을 찾아요.
    /// 열 이름이 없는 파일이면 첫 열을 단어, 둘째 열을 뜻, 셋째 열을 예문으로 읽어요.
    static func words(from rows: [[String]]) -> [Word] {
        guard let header = rows.first else { return [] }
        var names: [String] = []
        var codes: [String] = []
        for h in header {
            var s = h
            var code = ""
            if let r = s.range(of: #"\(.*\)"#, options: .regularExpression) {
                code = String(s[r]).trimmingCharacters(in: CharacterSet(charactersIn: "() ")).lowercased()
                s.removeSubrange(r)
            }
            names.append(s.trimmingCharacters(in: .whitespaces).lowercased())
            codes.append(code)
        }
        func col(_ ns: [String], code: String) -> Int? {
            if let i = names.firstIndex(where: { ns.contains($0) }) { return i }
            if let i = codes.firstIndex(of: code) { return i }
            return nil
        }
        let fw = col(["단어", "word"], code: "w")
        let fm = col(["의미", "뜻", "meaning"], code: "m")
        let fe = col(["예문", "example"], code: "e")
        let hasHeader = fw != nil || fm != nil
        let iw = fw ?? 0
        let im = fm ?? 1
        let ie = hasHeader ? fe : 2

        func get(_ r: [String], _ i: Int?) -> String {
            guard let i, i >= 0, i < r.count else { return "" }
            return r[i].trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let body = hasHeader ? Array(rows.dropFirst()) : rows
        return body.compactMap { r in
            let w = get(r, iw)
            let m = get(r, im)
            guard !w.isEmpty, !m.isEmpty else { return nil }
            return Word(w: w, m: m, e: get(r, ie))
        }
    }

    /// UTF-8 → UTF-16(BOM 있을 때) → EUC-KR(엑셀 한글 CSV) 순서로 읽어요.
    static func decode(_ data: Data) -> String? {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]),
           let s = String(data: data, encoding: .utf16) {
            return s
        }
        if let s = String(data: data, encoding: .utf8) { return s }
        let euckr = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.EUC_KR.rawValue))
        return String(data: data, encoding: String.Encoding(rawValue: euckr))
    }
}
