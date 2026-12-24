import ApplicationServices
import AppKit
import Carbon
import Foundation

struct FocusedText {
    static let maximumLength = 2_048
    private static let rangeAttribute = kAXSelectedTextRangeAttribute as CFString
    private static let textAttribute = kAXSelectedTextAttribute as CFString

    let element: AXUIElement
    let application: AXUIElement
    let processIdentifier: pid_t
    let originalSelection: CFRange
    let range: CFRange
    let text: String

    static func diagnostic(processIdentifier: pid_t) -> String {
        let application = AXUIElementCreateApplication(processIdentifier)
        AXUIElementSetMessagingTimeout(application, 0.25)
        var result: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(application, kAXFocusedUIElementAttribute as CFString, &result)
        guard status == .success, let result, CFGetTypeID(result) == AXUIElementGetTypeID()
        else { return "textEdit.focus.status=\(status.rawValue)" }
        let element = result as! AXUIElement
        let role = attribute(element, kAXRoleAttribute as CFString) as? String ?? "unknown"
        return "textEdit.focus.role=\(role) selection=\(selectedRange(element) != nil) "
            + "rangeWritable=\(settable(element, rangeAttribute)) textWritable=\(settable(element, textAttribute))"
    }

    static func read(processIdentifier: pid_t) -> FocusedText? {
        guard !IsSecureEventInputEnabled() else { return nil }
        let application = AXUIElementCreateApplication(processIdentifier)
        AXUIElementSetMessagingTimeout(application, 0.25)
        guard let element = focusedElement(in: application),
              let role = attribute(element, kAXRoleAttribute as CFString) as? String,
              [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(role),
              attribute(element, kAXSubroleAttribute as CFString) as? String != kAXSecureTextFieldSubrole,
              settable(element, textAttribute),
              let selection = selectedRange(element),
              selection.location >= 0, selection.length >= 0, selection.length <= maximumLength,
              selection.location <= Int.max - selection.length else { return nil }

        if selection.length > 0 {
            guard let text = string(element, selection), text.utf16.count == selection.length else { return nil }
            return FocusedText(element: element, application: application, processIdentifier: processIdentifier,
                               originalSelection: selection, range: selection, text: text)
        }

        let length = min(selection.location, maximumLength + 2)
        guard length > 0, settable(element, rangeAttribute),
              let prefix = string(element, CFRange(location: selection.location - length, length: length)),
              prefix.utf16.count == length else { return nil }
        let line = prefix.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).last ?? ""
        let lineLength = line.utf16.count
        guard lineLength > 0, lineLength <= maximumLength else { return nil }
        return FocusedText(element: element, application: application, processIdentifier: processIdentifier,
                           originalSelection: selection,
                           range: CFRange(location: selection.location - lineLength, length: lineLength),
                           text: String(line))
    }

    func replace(with replacement: String, sourceIsCurrent: () -> Bool) -> Bool {
        guard stillFocused(), let selection = Self.selectedRange(element),
              Self.equal(selection, originalSelection),
              Self.string(element, range) == text, sourceIsCurrent() else { return false }

        let changedSelection = !Self.equal(originalSelection, range)
        if changedSelection {
            guard setRange(range) else { return false }
        }
        guard stillFocused(), let current = Self.selectedRange(element), Self.equal(current, range),
              Self.string(element, range) == text, sourceIsCurrent() else {
            restoreSelectionIfNeeded(changedSelection)
            return false
        }
        guard AXUIElementSetAttributeValue(element, Self.textAttribute, replacement as CFString) == .success else {
            restoreSelectionIfNeeded(changedSelection)
            return false
        }
        if changedSelection, stillFocused(), let current = Self.selectedRange(element),
           current.location == range.location, current.length == replacement.utf16.count {
            _ = setRange(CFRange(location: range.location + replacement.utf16.count, length: 0))
        }
        return true
    }

    private func restoreSelectionIfNeeded(_ changedSelection: Bool) {
        if changedSelection, stillFocused(), let current = Self.selectedRange(element),
           Self.equal(current, range), Self.string(element, range) == text {
            _ = setRange(originalSelection)
        }
    }

    private func stillFocused() -> Bool {
        guard !IsSecureEventInputEnabled(),
              NSWorkspace.shared.frontmostApplication?.processIdentifier == processIdentifier,
              let focused = Self.focusedElement(in: application) else { return false }
        return CFEqual(element, focused)
    }

    private func setRange(_ range: CFRange) -> Bool {
        var range = range
        guard let value = AXValueCreate(.cfRange, &range) else { return false }
        return AXUIElementSetAttributeValue(element, Self.rangeAttribute, value) == .success
    }

    private static func focusedElement(in application: AXUIElement) -> AXUIElement? {
        guard let result = attribute(application, kAXFocusedUIElementAttribute as CFString),
              CFGetTypeID(result) == AXUIElementGetTypeID() else { return nil }
        return (result as! AXUIElement)
    }

    private static func attribute(_ element: AXUIElement, _ attribute: CFString) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &value) == .success else { return nil }
        return value
    }

    private static func selectedRange(_ element: AXUIElement) -> CFRange? {
        guard let value = attribute(element, rangeAttribute),
              CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var range = CFRange()
        return AXValueGetValue(value as! AXValue, .cfRange, &range) ? range : nil
    }

    private static func settable(_ element: AXUIElement, _ attribute: CFString) -> Bool {
        var value = DarwinBoolean(false)
        return AXUIElementIsAttributeSettable(element, attribute, &value) == .success && value.boolValue
    }

    private static func string(_ element: AXUIElement, _ range: CFRange) -> String? {
        var range = range
        var result: CFTypeRef?
        guard let parameter = AXValueCreate(.cfRange, &range),
              AXUIElementCopyParameterizedAttributeValue(element, kAXStringForRangeParameterizedAttribute as CFString,
                                                         parameter, &result) == .success else { return nil }
        return result as? String
    }

    private static func equal(_ lhs: CFRange, _ rhs: CFRange) -> Bool {
        lhs.location == rhs.location && lhs.length == rhs.length
    }
}
