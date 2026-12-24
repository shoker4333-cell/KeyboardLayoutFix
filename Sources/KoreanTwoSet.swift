import Foundation

enum KoreanTwoSet {
    private static let leading = [
        "r", "R", "s", "e", "E", "f", "a", "q", "Q", "t",
        "T", "d", "w", "W", "c", "z", "x", "v", "g"
    ]
    private static let vowels = [
        "k", "o", "i", "O", "j", "p", "u", "P", "h", "hk", "ho",
        "hl", "y", "n", "nj", "np", "nl", "b", "m", "ml", "l"
    ]
    private static let trailing = [
        "r", "R", "rt", "s", "sw", "sg", "e", "f", "fr", "fa", "fq",
        "ft", "fx", "fv", "fg", "a", "q", "qt", "t", "T", "d", "w",
        "c", "z", "x", "v", "g"
    ]
    private static let compatibilityConsonants = [
        "r", "R", "rt", "s", "sw", "sg", "e", "E", "f", "fr",
        "fa", "fq", "ft", "fx", "fv", "fg", "a", "q", "Q", "qt",
        "t", "T", "d", "w", "W", "c", "z", "x", "v", "g"
    ]

    static func convertToLatinKeys(_ text: String) -> String {
        text.map { character in
            let decomposed = String(character).decomposedStringWithCanonicalMapping
            let keys = decomposed.unicodeScalars.compactMap(keyboardKeys(for:))
            return keys.count == decomposed.unicodeScalars.count ? keys.joined() : String(character)
        }.joined()
    }

    private static func keyboardKeys(for scalar: Unicode.Scalar) -> String? {
        switch scalar.value {
        case 0x1100...0x1112: return leading[Int(scalar.value - 0x1100)]
        case 0x1161...0x1175: return vowels[Int(scalar.value - 0x1161)]
        case 0x11A8...0x11C2: return trailing[Int(scalar.value - 0x11A8)]
        case 0x3131...0x314E: return compatibilityConsonants[Int(scalar.value - 0x3131)]
        case 0x314F...0x3163: return vowels[Int(scalar.value - 0x314F)]
        default: return nil
        }
    }
}
