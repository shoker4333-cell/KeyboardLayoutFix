import Carbon
import Foundation

struct KeyboardLayout {
    static let koreanTwoSetID = "com.apple.inputmethod.Korean.2SetKorean"
    let id: String
    let name: String
    let source: TISInputSource

    init?(_ source: TISInputSource) {
        guard let id = Self.string(source, kTISPropertyInputSourceID),
              let name = Self.string(source, kTISPropertyLocalizedName),
              Self.string(source, kTISPropertyInputSourceType) == (kTISTypeKeyboardLayout as String),
              TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) != nil else { return nil }
        self.id = id
        self.name = name
        self.source = source
    }

    private static func string(_ source: TISInputSource, _ key: CFString) -> String? {
        guard let pointer = TISGetInputSourceProperty(source, key) else { return nil }
        return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String
    }

    static var current: KeyboardLayout? {
        KeyboardLayout(TISCopyCurrentKeyboardInputSource().takeRetainedValue())
    }

    static var currentSourceID: String? {
        let source = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        return string(source, kTISPropertyInputModeID) ?? string(source, kTISPropertyInputSourceID)
    }

    static var enabled: [KeyboardLayout] {
        let sources = TISCreateInputSourceList(nil, false).takeRetainedValue() as NSArray
        return sources.compactMap { KeyboardLayout($0 as! TISInputSource) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func characters(for keyboardType: UInt32) -> [KeyStroke: Character] {
        guard let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData),
              let bytes = CFDataGetBytePtr(Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue())
        else { return [:] }

        let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
        var characters: [KeyStroke: Character] = [:]
        // Printable ANSI positions, ISO section key and JIS-specific punctuation.
        let keys: [UInt16] = Array(0...50).filter { ![10, 36, 48].contains($0) } + [10, 93, 94]
        for key in keys {
            for shifted in [false, true] {
                var deadKeyState: UInt32 = 0
                var output = [UniChar](repeating: 0, count: 8)
                var length = 0
                let status = UCKeyTranslate(layout, key, UInt16(kUCKeyActionDown),
                                            shifted ? UInt32(shiftKey >> 8) : 0,
                                            keyboardType, 0, &deadKeyState,
                                            output.count, &length, &output)
                guard status == noErr, deadKeyState == 0, length > 0 else { continue }
                let translated = String(decoding: output.prefix(length), as: UTF16.self)
                guard translated.count == 1, let character = translated.first,
                      !character.isWhitespace, !character.unicodeScalars.contains(where: {
                          CharacterSet.controlCharacters.contains($0)
                      }) else { continue }
                characters[KeyStroke(code: key, shifted: shifted)] = character
            }
        }
        return characters
    }
}

struct KeyStroke: Hashable {
    let code: UInt16
    let shifted: Bool
}

func convert(_ text: String, from source: [KeyStroke: Character],
             to target: [KeyStroke: Character]) -> String {
    let candidates = Dictionary(grouping: source.keys, by: { source[$0]! })
    var mapping: [Character: Character] = [:]
    for (character, strokes) in candidates {
        let outputs = Set(strokes.compactMap { target[$0] })
        if outputs.count == 1, strokes.allSatisfy({ target[$0] != nil }) {
            mapping[character] = outputs.first
        }
    }
    return String(text.map { mapping[$0] ?? $0 })
}
