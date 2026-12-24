import Carbon
import Foundation

var gesture = ShiftGesture()
precondition(!gesture.shift(key: 56, down: true, timestamp: 10_000_000))
precondition(!gesture.shift(key: 56, down: false, timestamp: 70_000_000))
precondition(!gesture.shift(key: 60, down: true, timestamp: 160_000_000))
precondition(gesture.shift(key: 60, down: false, timestamp: 220_000_000))

precondition(!gesture.shift(key: 56, down: true, timestamp: 410_000_000))
precondition(!gesture.shift(key: 56, down: false, timestamp: 480_000_000))
gesture.reset()
precondition(!gesture.shift(key: 56, down: true, timestamp: 520_000_000))
precondition(!gesture.shift(key: 56, down: false, timestamp: 550_000_000))
precondition(!gesture.shift(key: 56, down: true, timestamp: 570_000_000))
precondition(!gesture.shift(key: 56, down: false, timestamp: 850_000_000))
precondition(!gesture.shift(key: 56, down: true, timestamp: 900_000_000))
precondition(!gesture.shift(key: 56, down: false, timestamp: 930_000_000))
precondition(!gesture.shift(key: 56, down: true, timestamp: 1_350_000_000))
precondition(!gesture.shift(key: 56, down: false, timestamp: 1_390_000_000))

func installedLayout(_ id: String) -> KeyboardLayout {
    let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
    let sources = TISCreateInputSourceList(filter, true).takeRetainedValue() as NSArray
    guard let source = sources.firstObject, let layout = KeyboardLayout(source as! TISInputSource) else {
        fatalError("Missing system layout: \(id)")
    }
    return layout
}

let english = installedLayout("com.apple.keylayout.US").characters(for: UInt32(LMGetKbdType()))
let russian = installedLayout("com.apple.keylayout.Russian").characters(for: UInt32(LMGetKbdType()))
precondition(convert("Ghbdtn! 👋", from: english, to: russian) == "Привет! 👋")
precondition(convert("руддщ", from: russian, to: english) == "hello")
precondition(KoreanTwoSet.convertToLatinKeys("ㅗ디ㅣㅐ") == "hello")
precondition(KoreanTwoSet.convertToLatinKeys("한글 👋") == "gksrmf 👋")
precondition(KoreanTwoSet.convertToLatinKeys("괜찮") == "rhoscksg")
precondition(KoreanTwoSet.convertToLatinKeys("한") == "gks")
precondition(KoreanTwoSet.convertToLatinKeys("ㄲㅒㄳ É") == "ROrt É")

let first = KeyStroke(code: 1, shifted: false)
let second = KeyStroke(code: 2, shifted: false)
precondition(convert("x", from: [first: "x", second: "x"], to: [first: "a", second: "b"]) == "x")
print("Shift gesture and layout conversion checks passed.")
