import Foundation

public final class Composer {
    public enum Key: Equatable {
        case character(Character)
        case space
        case backspace
        case enter
        case escape
        case next
        case previous
        case other
    }

    public struct Outcome: Equatable {

        public var handled: Bool

        public var commit: String?

        static let passThrough = Outcome(handled: false, commit: nil)
        static let consumed = Outcome(handled: true, commit: nil)
    }

    public struct Option: Equatable {

        public let text: String

        public let latin: String

        public let isPartial: Bool

        public var isGuess: Bool = false

        public var teaches: Bool = false

        public init(text: String, latin: String, isPartial: Bool,
                    isGuess: Bool = false, teaches: Bool = false) {
            self.text = text
            self.latin = latin
            self.isPartial = isPartial
            self.isGuess = isGuess
            self.teaches = teaches
        }
    }

    public struct Undoable: Equatable {
        public let latin: String
        public let text: String
    }

    public static let maxCandidates = 9
    private static let maxWhole = 6

    public static let maxGuesses = 5

    private var engine: Engine
    private let history: History

    public var onMiss: ((String) -> Void)?

    public var onTeach: ((String, String) -> Void)?

    public private(set) var buffer = ""

    public private(set) var candidates: [Option] = []
    public private(set) var selected = 0
    public private(set) var undoable: Undoable?

    private var lastEndedKhmer = false

    public init(engine: Engine, history: History = History()) {
        self.engine = engine
        self.history = history
    }

    public var isComposing: Bool { !buffer.isEmpty }

    public var markedText: String {
        guard let lastSpace = buffer.lastIndex(of: " ") else { return buffer }
        let tail = String(buffer[buffer.index(after: lastSpace)...])
        if tail.isEmpty { return implicitOption.text }
        return engine.convertSentenceText(String(buffer[..<lastSpace])) + tail
    }

    public func replaceEngine(_ new: Engine) {
        engine = new
        let current = buffer
        setBuffer(current)
    }

    public func handle(_ key: Key, precedingIsKhmer: Bool? = nil) -> Outcome {
        guard isComposing else { return handleIdle(key) }
        switch key {
        case .character(let ch) where Composer.isLetter(ch) || ch == "'":

            if buffer.hasSuffix(" ") && !engine.isMultiWordPrefix(buffer + String(ch)) {
                let option = implicitOption
                learn(option)
                let text = commitText(option.text, boundary: true, precedingIsKhmer)
                setBuffer(ch == "'" ? "" : String(ch))
                return Outcome(handled: ch != "'", commit: text)
            }
            setBuffer(buffer + String(ch))
            return .consumed

        case .character(let ch):
            if let digit = ch.wholeNumberValue, ch.isASCII, digit >= 1, digit <= candidates.count {
                return choose(digit - 1, precedingIsKhmer)
            }

            return finish(implicitOption, boundary: false, handled: false, precedingIsKhmer)

        case .space:
            if buffer.hasSuffix(" ") {

                let option = implicitOption
                learn(option)
                let text = commitText(option.text, boundary: false, precedingIsKhmer)
                setBuffer("")
                lastEndedKhmer = false
                return Outcome(handled: true, commit: text.hasSuffix(" ") ? text : text + " ")
            }
            if selected == 0 && engine.isMultiWordPrefix(buffer + " ") {
                setBuffer(buffer + " ")
                return .consumed
            }
            return choose(selected, precedingIsKhmer)

        case .backspace:
            setBuffer(String(buffer.dropLast()))
            return .consumed

        case .enter:
            let typed = Composer.trimmed(buffer)
            return finish(Option(text: typed, latin: typed, isPartial: false),
                          boundary: false, handled: true, precedingIsKhmer)

        case .escape:
            setBuffer("")
            return .consumed

        case .next:
            selected = (selected + 1) % candidates.count
            return .consumed

        case .previous:
            selected = (selected + candidates.count - 1) % candidates.count
            return .consumed

        case .other:
            return finish(implicitOption, boundary: false, handled: false, precedingIsKhmer)
        }
    }

    public func commitPending(precedingIsKhmer: Bool? = nil) -> String? {
        guard isComposing else { return nil }
        let commit = finish(implicitOption, boundary: false, handled: true, precedingIsKhmer).commit
        undoable = nil
        return commit
    }

    public func undoLastCommit() -> Bool {
        guard let last = undoable else { return false }
        undoable = nil
        lastEndedKhmer = false
        setBuffer(last.latin)
        return true
    }

    public func reset() {
        setBuffer("")
        lastEndedKhmer = false
        undoable = nil
    }

    private func handleIdle(_ key: Key) -> Outcome {
        undoable = nil
        if case .character(let ch) = key, Composer.isLetter(ch) {
            setBuffer(String(ch))
            return .consumed
        }

        lastEndedKhmer = false
        return .passThrough
    }

    private var implicitOption: Option {
        if !candidates[selected].isPartial { return candidates[selected] }
        return candidates.first { !$0.isPartial } ?? candidates[selected]
    }

    private func choose(_ index: Int, _ precedingIsKhmer: Bool?) -> Outcome {
        let option = candidates[index]
        guard option.isPartial else {
            return finish(option, boundary: true, handled: true, precedingIsKhmer)
        }
        learn(option)
        let text = commitText(option.text, boundary: true, precedingIsKhmer)
        setBuffer(String(buffer.dropFirst(option.latin.count)))
        return Outcome(handled: true, commit: text)
    }

    private func finish(_ option: Option, boundary: Bool, handled: Bool,
                        _ precedingIsKhmer: Bool?) -> Outcome {
        learn(option)
        let commit = commitText(option.text, boundary: boundary, precedingIsKhmer)
        setBuffer("")
        if handled {
            undoable = Undoable(latin: option.latin, text: commit)
        } else {
            lastEndedKhmer = false
        }
        return Outcome(handled: handled, commit: commit)
    }

    private func learn(_ option: Option) {
        history.record(spelling: option.latin, chosen: option.text)
        if option.teaches {
            onTeach?(option.latin.lowercased(), option.text)
            return
        }
        let isOnlyLatin = candidates.allSatisfy { $0.isGuess || $0.text == $0.latin }
            && option.text == option.latin
        if isOnlyLatin, option.latin.count >= 2, option.latin.allSatisfy(Composer.isLetter),
           !engine.isEnglishWord(option.latin) {
            onMiss?(option.latin.lowercased())
        }
    }

    private func commitText(_ text: String, boundary: Bool, _ precedingIsKhmer: Bool?) -> String {
        var out = text
        if let first = text.unicodeScalars.first, Composer.isLatinWordScalar(first),
           precedingIsKhmer ?? lastEndedKhmer {
            out = " " + out
        }
        if boundary, let last = text.unicodeScalars.last, Composer.isLatinWordScalar(last) {
            out += " "
        }
        lastEndedKhmer = out.unicodeScalars.last.map(Composer.isKhmer) ?? false
        return out
    }

    private func setBuffer(_ new: String) {
        buffer = new
        selected = 0
        candidates = buffer.isEmpty ? [] : makeCandidates(Composer.trimmed(buffer))
    }

    private func makeCandidates(_ text: String) -> [Option] {

        let segments = engine.decode(text, limit: Composer.maxCandidates).map { segment -> Segment in
            guard segment.candidates.count > 1, segment.display == nil else { return segment }
            var copy = segment
            copy.candidates = history.ranked(segment.candidates, spelling: segment.surface) { $0.khmer }
            return copy
        }

        let words = segments.filter { !$0.space }
        if words.count == 1, let only = words.first, !only.matched, only.lead.isEmpty,
           only.trail.isEmpty, only.surface == text {
            return guessOptions(text)
        }

        let guessed: Set<String> = words.count == 1 && !text.contains(" ")
            ? Set(words[0].candidates.filter { $0.source == "generated" }.map { $0.khmer }) : []

        var whole: [String] = []
        func add(_ s: String) {
            if !s.isEmpty && !whole.contains(s) { whole.append(s) }
        }
        add(Engine.joinSegments(segments))
        if words.count == 1, let only = words.first, only.matched {
            for c in only.candidates.dropFirst() {
                add(only.lead + c.khmer + only.trail)
            }
        }
        for reading in engine.readings(text, k: 4) {
            add(reading)
        }
        whole = Array(whole.filter { $0 != text }.prefix(Composer.maxWhole))

        let ranked = history.ranked(whole + [text], spelling: text) { $0 }
        let latinFirst = ranked.first == text && whole.count > 0
        whole = ranked.filter { $0 != text }

        var partial: [Option] = []
        if words.count > 1, !text.contains(" "), let first = words.first, first.matched,
           first.lead.isEmpty, first.trail.isEmpty, text.hasPrefix(first.surface) {
            for c in first.candidates where !whole.contains(c.khmer) {
                partial.append(Option(text: c.khmer, latin: first.surface, isPartial: true))
            }
        }

        var out: [Option] = []
        let latin = Option(text: text, latin: text, isPartial: false)
        if latinFirst { out.append(latin) }
        out += whole.map {
            Option(text: $0, latin: text, isPartial: false, teaches: guessed.contains($0))
        }
        out += partial.prefix(Composer.maxCandidates - 1 - out.count)
        if !latinFirst { out.append(latin) }
        return out
    }

    private func guessOptions(_ text: String) -> [Option] {
        let latin = Option(text: text, latin: text, isPartial: false)
        guard text.count >= 2, text.allSatisfy(Composer.isLetter),
              !engine.isEnglishWord(text) else { return [latin] }
        let guesses = engine.convert(text, limit: Composer.maxGuesses, fuzzy: true, strict: false)
            .filter { $0.source != "english" && $0.khmer != text }
            .map { Option(text: $0.khmer, latin: text, isPartial: false, isGuess: true, teaches: true) }
        return [latin] + guesses
    }

    private static func trimmed(_ s: String) -> String {
        s.hasSuffix(" ") ? String(s.dropLast()) : s
    }

    static func isLetter(_ ch: Character) -> Bool {
        ch.isASCII && ch.isLetter
    }

    public static func isKhmer(_ scalar: Unicode.Scalar) -> Bool {
        (0x1780...0x17FF).contains(scalar.value) || (0x19E0...0x19FF).contains(scalar.value)
    }

    static func isLatinWordScalar(_ scalar: Unicode.Scalar) -> Bool {
        Engine.isAlnum(scalar) && !isKhmer(scalar)
    }
}
