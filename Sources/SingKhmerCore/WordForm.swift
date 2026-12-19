import Foundation

public enum WordForm {

    public static func spellings(_ text: String) -> [String] {
        var out: [String] = []
        for part in text.split(whereSeparator: { $0 == "," || $0 == "\n" || $0 == ";" }) {
            let spelling = part.replacingOccurrences(of: "+", with: " ")
                .lowercased()
                .split(separator: " ")
                .joined(separator: " ")
            if isValidSpelling(spelling) && !out.contains(spelling) { out.append(spelling) }
        }
        return out
    }

    public static func isValidSpelling(_ spelling: String) -> Bool {
        !spelling.isEmpty && spelling.contains(where: { $0.isLetter })
            && spelling.allSatisfy { ($0.isASCII && $0.isLetter) || $0 == " " || $0 == "'" }
    }

    public static func khmer(from text: String, engine: Engine?) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        let scalars = trimmed.unicodeScalars
        if scalars.contains(where: Composer.isKhmer) {

            let latin = scalars.contains { $0.isASCII && CharacterSet.letters.contains($0) }
            return latin ? nil : trimmed
        }
        guard let engine = engine else { return nil }
        let segments = engine.decode(trimmed)
        let words = segments.filter { !$0.space && !$0.surface.trimmingCharacters(in: .whitespaces).isEmpty }
        if words.isEmpty || words.contains(where: { !$0.matched }) { return nil }
        return words.map { $0.best }.joined()
    }

    public static func notes(spellings: [String], khmer: String, engine: Engine?) -> [String] {
        guard let engine = engine else { return [] }
        var notes: [String] = []
        for spelling in spellings {
            let key = spelling.replacingOccurrences(of: " ", with: "")
            let exact = engine.index[spelling] ?? engine.index[key] ?? []
            if exact.first?.khmer == khmer {
                notes.append("\(spelling) already gives \(khmer).")
            } else if !exact.isEmpty {
                let others = exact.prefix(3).map { $0.khmer }.joined(separator: ", ")
                notes.append("\(spelling) already gives \(others) — yours will come first.")
            }
        }
        return notes
    }

    public static func appending(_ words: [UserWord], to existing: String) -> String? {
        let have = UserWord.parse(existing)
        var lines: [String] = []
        for word in words where !have.contains(word) {
            let line = "\(word.latin) \(word.khmer)"
            if !lines.contains(line) { lines.append(line) }
        }
        if lines.isEmpty { return nil }
        var text = existing
        if !text.isEmpty && !text.hasSuffix("\n") { text += "\n" }
        return text + lines.joined(separator: "\n") + "\n"
    }
}

extension MissLog {

    public var mostMissed: [String] {
        counts.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map { $0.key }
    }
}
