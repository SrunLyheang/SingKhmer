import Cocoa
import InputMethodKit
import SingKhmerCore

@objc(SingKhmerInputController)
final class SingKhmerInputController: IMKInputController {
    private let composer: Composer? = {
        guard let engine = Shared.store.engine else { return nil }
        let composer = Composer(engine: engine, history: Shared.store.history)
        composer.onMiss = { Shared.store.recordMiss($0) }
        composer.onTeach = { latin, khmer in
            _ = try? Shared.store.addWords([UserWord(latin: latin, khmer: khmer)])
        }
        return composer
    }()

    private var engineGeneration = Shared.store.generation

    private var hasMarkedText = false

    private static let noRange = NSRange(location: NSNotFound, length: NSNotFound)

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let composer = composer,
              let event = event, event.type == .keyDown,
              let client = sender as? IMKTextInput else { return false }

        if let own = Bundle.main.bundleIdentifier, client.bundleIdentifier() == own { return false }
        let key = Self.key(for: event)

        if !composer.isComposing {
            pickUpNewWords(composer)
            if key == .backspace, undoLastConversion(composer, client) { return true }
        }

        let preceding = composer.isComposing ? precedingIsKhmer(client) : nil
        let outcome = composer.handle(key, precedingIsKhmer: preceding)

        if let text = outcome.commit {
            client.insertText(text, replacementRange: Self.noRange)
            hasMarkedText = false
        }
        refresh(composer, client)
        return outcome.handled
    }

    private func pickUpNewWords(_ composer: Composer) {
        Shared.store.reloadWordsIfChanged()
        if engineGeneration != Shared.store.generation, let engine = Shared.store.engine {
            composer.replaceEngine(engine)
            engineGeneration = Shared.store.generation
        }
    }

    private func undoLastConversion(_ composer: Composer, _ client: IMKTextInput) -> Bool {
        guard let last = composer.undoable else { return false }
        let length = (last.text as NSString).length
        let selection = client.selectedRange()
        guard selection.location != NSNotFound, selection.length == 0,
              selection.location >= length, selection.location < Int.max / 2 else { return false }
        let range = NSRange(location: selection.location - length, length: length)
        guard let before = client.attributedSubstring(from: range), before.string == last.text,
              composer.undoLastCommit() else { return false }

        setMarkedText(composer.markedText, client, replacing: range)
        showCandidates(composer, client)
        return true
    }

    private func refresh(_ composer: Composer, _ client: IMKTextInput) {
        guard composer.isComposing else {
            if hasMarkedText {
                client.setMarkedText("", selectionRange: NSRange(location: 0, length: 0),
                                     replacementRange: Self.noRange)
                hasMarkedText = false
            }
            Shared.panel.hide()
            return
        }
        setMarkedText(composer.markedText, client, replacing: Self.noRange)
        showCandidates(composer, client)
    }

    private func setMarkedText(_ marked: String, _ client: IMKTextInput, replacing range: NSRange) {
        let attributes: [NSAttributedString.Key: Any] = [
            .underlineStyle: NSUnderlineStyle.single.rawValue,
        ]
        client.setMarkedText(NSAttributedString(string: marked, attributes: attributes),
                             selectionRange: NSRange(location: (marked as NSString).length, length: 0),
                             replacementRange: range)
        hasMarkedText = true
    }

    private func showCandidates(_ composer: Composer, _ client: IMKTextInput) {
        var rect = NSRect.zero
        _ = client.attributes(forCharacterIndex: 0, lineHeightRectangle: &rect)

        let labels = composer.candidates.map { $0.isGuess ? $0.text + "?" : $0.text }
        Shared.panel.show(labels, selected: composer.selected, near: rect)
    }

    private static func key(for event: NSEvent) -> Composer.Key {
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if modifiers.contains(.command) || modifiers.contains(.control) { return .other }

        switch event.keyCode {
        case 36, 76: return .enter
        case 49: return .space
        case 51: return .backspace
        case 53: return .escape
        case 48: return modifiers.contains(.shift) ? .previous : .next
        case 124, 125: return .next
        case 123, 126: return .previous
        default: break
        }

        guard let characters = event.characters, characters.count == 1,
              let character = characters.first,
              let scalar = character.unicodeScalars.first else { return .other }

        if scalar.value < 0x20 || scalar.value == 0x7F || (0xF700...0xF8FF).contains(scalar.value) {
            return .other
        }
        return .character(character)
    }

    private func precedingIsKhmer(_ client: IMKTextInput) -> Bool? {
        let marked = client.markedRange()
        let location = marked.location != NSNotFound ? marked.location : client.selectedRange().location
        guard location != NSNotFound, location > 0, location < Int.max / 2,
              let before = client.attributedSubstring(from: NSRange(location: location - 1, length: 1)),
              let scalar = before.string.unicodeScalars.last else { return nil }
        return Composer.isKhmer(scalar)
    }

    override func commitComposition(_ sender: Any!) {
        guard let composer = composer else { return }
        if let text = composer.commitPending() {
            var target: IMKTextInput? = sender as? IMKTextInput
            if target == nil { target = self.client() }
            target?.insertText(text, replacementRange: Self.noRange)
        }
        composer.reset()
        hasMarkedText = false
        Shared.panel.hide()
    }

    override func deactivateServer(_ sender: Any!) {
        commitComposition(sender)
        super.deactivateServer(sender)
    }

    override func menu() -> NSMenu! {
        let menu = NSMenu(title: "Sing Khmer")
        let items: [(String, Selector)] = [
            ("Add Word…", #selector(addWord(_:))),
            ("Edit My Words…", #selector(editMyWords(_:))),
            ("Show Missed Words", #selector(showMissedWords(_:))),
            ("Open Sing Khmer Folder", #selector(openFolder(_:))),
        ]
        for (title, action) in items {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }
        return menu
    }

    @objc private func addWord(_ sender: Any?) {
        commitComposition(client())
        AddWordWindow.shared.show()
    }

    @objc private func editMyWords(_ sender: Any?) {
        NSWorkspace.shared.open(Shared.store.wordsURL)
    }

    @objc private func showMissedWords(_ sender: Any?) {
        let url = Shared.store.missesURL
        if !FileManager.default.fileExists(atPath: url.path) {
            try? MissLog().formatted().write(to: url, atomically: true, encoding: .utf8)
        }
        NSWorkspace.shared.open(url)
    }

    @objc private func openFolder(_ sender: Any?) {
        NSWorkspace.shared.open(Shared.store.directory)
    }
}
