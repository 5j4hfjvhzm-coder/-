import Foundation

/// 정한 속도(WPM)로 단어 묶음을 하나씩 넘겨주는 타이머.
/// "한 단어씩"과 "가이드 읽기" 모드가 함께 써요.
@MainActor
final class ReaderEngine: ObservableObject {
    let chunks: [[String]]
    /// 각 묶음의 첫 단어가 전체에서 몇 번째 단어인지
    let chunkStarts: [Int]
    let totalWords: Int
    let pauseOnPunctuation: Bool

    @Published private(set) var index = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var isFinished = false
    @Published var wpm: Double

    private var task: Task<Void, Never>?
    private var activeTime: TimeInterval = 0
    private var startedAt: Date?

    init(text: String, wpm: Int, chunkSize: Int, pauseOnPunctuation: Bool) {
        let words = Tokenizer.words(text)
        let chunks = Tokenizer.chunks(words, size: chunkSize)
        var starts: [Int] = []
        var n = 0
        for c in chunks {
            starts.append(n)
            n += c.count
        }
        self.chunks = chunks.isEmpty ? [[""]] : chunks
        self.chunkStarts = starts.isEmpty ? [0] : starts
        self.totalWords = words.count
        self.wpm = Double(wpm)
        self.pauseOnPunctuation = pauseOnPunctuation
    }

    var current: [String] { chunks[index] }

    var currentWordRange: Range<Int> {
        chunkStarts[index]..<(chunkStarts[index] + chunks[index].count)
    }

    var progress: Double {
        guard chunks.count > 1 else { return isFinished ? 1 : 0 }
        return isFinished ? 1 : Double(index) / Double(chunks.count)
    }

    /// 멈춘 시간을 뺀 실제 읽은 시간
    var elapsed: TimeInterval {
        activeTime + (startedAt.map { Date().timeIntervalSince($0) } ?? 0)
    }

    var remainingEstimate: TimeInterval {
        let wordsLeft = max(0, totalWords - chunkStarts[index])
        return Double(wordsLeft) / wpm * 60
    }

    func toggle() {
        isPlaying ? pause() : play()
    }

    func play() {
        guard !isPlaying else { return }
        if isFinished { restart() }
        isPlaying = true
        startedAt = Date()
        task = Task { [weak self] in await self?.run() }
    }

    func pause() {
        guard isPlaying else { return }
        task?.cancel()
        task = nil
        isPlaying = false
        if let s = startedAt { activeTime += Date().timeIntervalSince(s) }
        startedAt = nil
    }

    func restart() {
        pause()
        index = 0
        activeTime = 0
        isFinished = false
    }

    /// 이전 문장 처음으로
    func back() {
        let wasPlaying = isPlaying
        pause()
        var i = max(0, index - 1)
        while i > 0, !Tokenizer.endsSentence(chunks[i - 1].last ?? "") { i -= 1 }
        index = i
        isFinished = false
        if wasPlaying { play() }
    }

    /// 다음 문장 처음으로
    func forward() {
        let wasPlaying = isPlaying
        pause()
        var i = index
        while i < chunks.count - 1, !Tokenizer.endsSentence(chunks[i].last ?? "") { i += 1 }
        index = min(chunks.count - 1, i + 1)
        if wasPlaying { play() }
    }

    func jump(toWord word: Int) {
        let wasPlaying = isPlaying
        pause()
        index = chunkStarts.lastIndex(where: { $0 <= word }) ?? 0
        isFinished = false
        if wasPlaying { play() }
    }

    func stop() {
        pause()
    }

    private func run() async {
        while !Task.isCancelled {
            let chunk = chunks[index]
            let base = 60.0 / max(wpm, 30) * Double(chunk.count)
            let delay = base * Tokenizer.delayMultiplier(chunk, pauseOnPunctuation: pauseOnPunctuation)
            do {
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            } catch {
                return
            }
            if Task.isCancelled { return }
            if index + 1 < chunks.count {
                index += 1
            } else {
                pause()
                isFinished = true
                return
            }
        }
    }
}
