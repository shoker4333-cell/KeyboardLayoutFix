import AppKit
import ApplicationServices
import Carbon
import IOKit.hid

final class LayoutFix: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let textEditBundleID = "com.apple.TextEdit"
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private var tap: CFMachPort?
    private var tapSource: CFRunLoopSource?
    private var timer: Timer?
    private var gesture = ShiftGesture()
    private var eventRevision: UInt64 = 0
    private var paused = false
    private var layoutPair: (first: String, second: String)?
    private var message = "Shift tugmasini ikki marta bosing" {
        didSet { diagnostic(message) }
    }
    private let diagnosticMode = CommandLine.arguments.contains("--diagnose-textedit")

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.title = "⇧⇧"
        statusItem.button?.toolTip = "Klaviatura tuzatgich"
        statusItem.menu = menu
        menu.delegate = self
        updateTap(tryWithoutPreflight: true)
        if CommandLine.arguments.contains("--request-permissions") {
            requestPermissions()
        }
        if CommandLine.arguments.contains("--request-textedit-permission") {
            requestTextEditPermission()
        }
        if CommandLine.arguments.contains("--request-input-monitoring"),
           !CGPreflightListenEventAccess() {
            _ = CGRequestListenEventAccess()
        }
        if diagnosticMode {
            diagnoseTextEdit()
        }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.updateTap()
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        updateTap()
        menu.removeAllItems()

        let status: String
        if paused {
            status = "Vaqtincha to‘xtatilgan"
        } else if !AXIsProcessTrusted() {
            status = "Maxsus imkoniyatlar (Accessibility) ruxsati kerak"
        } else if tap == nil {
            status = "Kiritishni kuzatish (Input Monitoring) ruxsati kerak"
        } else {
            status = message
        }
        menu.addItem(NSMenuItem(title: status, action: nil, keyEquivalent: ""))
        if !AXIsProcessTrusted() || !CGPreflightListenEventAccess() {
            menu.addItem(item("Ruxsatlarni so‘rash", #selector(requestPermissions)))
        }
        if #available(macOS 27.3, *) {
            menu.addItem(item("TextEdit uchun ruxsat so‘rash", #selector(requestTextEditPermission)))
        }
        menu.addItem(.separator())

        let automatic = item("Avtomatik (ikkita faol joylashuv)", #selector(useAutomatic))
        automatic.state = layoutPair == nil ? .on : .off
        menu.addItem(automatic)

        if let current = KeyboardLayout.current {
            let label = NSMenuItem(title: "Joriy joylashuv: \(current.name)", action: nil, keyEquivalent: "")
            menu.addItem(label)
            for layout in KeyboardLayout.enabled where layout.id != current.id {
                let choice = item("Juftlash: \(layout.name)", #selector(chooseLayout(_:)))
                choice.representedObject = layout.id
                if let pair = layoutPair,
                   (pair.first == current.id && pair.second == layout.id) ||
                   (pair.second == current.id && pair.first == layout.id) {
                    choice.state = .on
                }
                menu.addItem(choice)
            }
        } else if KeyboardLayout.currentSourceID == KeyboardLayout.koreanTwoSetID {
            menu.addItem(NSMenuItem(title: "Koreyscha 2-Set → ABC", action: nil, keyEquivalent: ""))
        }
        menu.addItem(.separator())
        menu.addItem(item(paused ? "Davom ettirish" : "Vaqtincha to‘xtatish", #selector(togglePause)))
        menu.addItem(item("Chiqish", #selector(quit)))
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func useAutomatic() {
        layoutPair = nil
        message = "Avtomatik rejim yoqildi"
    }

    @objc private func chooseLayout(_ item: NSMenuItem) {
        guard let current = KeyboardLayout.current, let alternate = item.representedObject as? String,
              current.id != alternate else { return }
        layoutPair = (current.id, alternate)
        message = "Klaviatura jufti tanlandi"
    }

    @objc private func togglePause() {
        paused.toggle()
        updateTap()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    @objc private func requestPermissions() {
        if !AXIsProcessTrusted() {
            var options: [String: Any] = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
            if #available(macOS 27.3, *) {
                if let bundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                   bundleID != Bundle.main.bundleIdentifier {
                    options[kAXTrustedCheckOptionTargetBundleIdentifier as String] = bundleID
                    _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
                }
            } else {
                _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
            }
        }
        if !CGPreflightListenEventAccess() {
            _ = CGRequestListenEventAccess()
        }
    }

    @objc private func requestTextEditPermission() {
        if #available(macOS 27.3, *) {
            let options: [String: Any] = [
                kAXTrustedCheckOptionTargetBundleIdentifier as String: Self.textEditBundleID,
                kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
            ]
            _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
        }
    }

    private func diagnoseTextEdit() {
        diagnostic("inputMonitoring=\(CGPreflightListenEventAccess()) "
                   + "hidAccess=\(IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)) tap=\(tap != nil) "
                   + "secureInput=\(IsSecureEventInputEnabled()) "
                   + "layouts=\(KeyboardLayout.enabled.map(\.id).joined(separator: ","))")
        if #available(macOS 27.3, *) {
            let options = [kAXTrustedCheckOptionTargetBundleIdentifier as String: Self.textEditBundleID]
            diagnostic("textEdit.access=\(AXIsProcessTrustedWithOptions(options as CFDictionary))")
        }
        if let editor = NSRunningApplication.runningApplications(withBundleIdentifier: Self.textEditBundleID).first,
           !IsSecureEventInputEnabled() {
            diagnostic(FocusedText.diagnostic(processIdentifier: editor.processIdentifier))
        }
    }

    private func diagnostic(_ message: String) {
        guard diagnosticMode else { return }
        FileHandle.standardError.write(Data((message + "\n").utf8))
    }

    private func updateTap(tryWithoutPreflight: Bool = false) {
        if paused {
            if let tapSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), tapSource, .commonModes) }
            if let tap { CFMachPortInvalidate(tap) }
            tap = nil
            tapSource = nil
            gesture.reset()
            return
        }
        guard tap == nil else { return }
        guard tryWithoutPreflight || CGPreflightListenEventAccess() else { return }

        // Non-Shift key and mouse events only cancel a pending gesture.
        let types: [CGEventType] = [.flagsChanged, .keyDown, .leftMouseDown, .rightMouseDown,
                                    .otherMouseDown, .scrollWheel]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        guard let newTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, type, event, context in
                if let context {
                    Unmanaged<LayoutFix>.fromOpaque(context).takeUnretainedValue().receive(type, event)
                }
                return Unmanaged.passUnretained(event)
            }, userInfo: Unmanaged.passUnretained(self).toOpaque()),
            let source = CFMachPortCreateRunLoopSource(nil, newTap, 0) else { return }

        tap = newTap
        tapSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: newTap, enable: true)
    }

    private func receive(_ type: CGEventType, _ event: CGEvent) {
        eventRevision &+= 1
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            gesture.reset()
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        }
        guard type == .flagsChanged else {
            gesture.reset()
            return
        }
        let key = event.getIntegerValueField(.keyboardEventKeycode)
        let otherModifiers: CGEventFlags = [.maskAlternate, .maskCommand, .maskControl, .maskSecondaryFn]
        guard key == Int64(kVK_Shift) || key == Int64(kVK_RightShift),
              event.flags.intersection(otherModifiers).isEmpty else {
            gesture.reset()
            return
        }
        if diagnosticMode, NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Self.textEditBundleID {
            diagnostic(event.flags.contains(.maskShift) ? "shift.down" : "shift.up")
        }
        guard gesture.shift(key: key, down: event.flags.contains(.maskShift), timestamp: event.timestamp)
        else { return }
        diagnostic("shift.doubleTap")

        let revision = eventRevision
        let frontmost = NSWorkspace.shared.frontmostApplication
        DispatchQueue.main.async { [weak self] in
            guard let self, self.eventRevision == revision, let frontmost,
                  NSWorkspace.shared.frontmostApplication?.processIdentifier == frontmost.processIdentifier
            else { return }
            self.fixText(in: frontmost)
        }
    }

    private func fixText(in application: NSRunningApplication) {
        guard !paused, !IsSecureEventInputEnabled(), let sourceID = KeyboardLayout.currentSourceID else { return }
        let source = KeyboardLayout.current
        let isKoreanTwoSet = sourceID == KeyboardLayout.koreanTwoSetID
        guard source != nil || isKoreanTwoSet else {
            message = "Joriy klaviatura joylashuvi qo‘llanmaydi"
            return
        }
        let hasAccess: Bool
        if #available(macOS 27.3, *), let bundleID = application.bundleIdentifier {
            let target = [kAXTrustedCheckOptionTargetBundleIdentifier as String: bundleID] as CFDictionary
            hasAccess = AXIsProcessTrustedWithOptions(target)
        } else {
            hasAccess = AXIsProcessTrusted()
        }
        guard hasAccess else {
            if application.bundleIdentifier == Self.textEditBundleID {
                requestTextEditPermission()
            }
            message = "Bu ilova uchun Accessibility ruxsati kerak"
            return
        }
        let enabled = KeyboardLayout.enabled
        let target: KeyboardLayout?
        if isKoreanTwoSet {
            target = enabled.first { $0.id == "com.apple.keylayout.ABC" }
                ?? enabled.first { $0.id == "com.apple.keylayout.US" }
        } else if let pair = layoutPair {
            let targetID = sourceID == pair.first ? pair.second : sourceID == pair.second ? pair.first : nil
            target = enabled.first { $0.id == targetID }
        } else {
            target = enabled.count == 2 ? enabled.first { $0.id != sourceID } : nil
        }
        guard let target else {
            message = isKoreanTwoSet ? "Koreyscha uchun ABC yoki U.S. klaviaturasini yoqing"
                : "Menyudan klaviatura juftini tanlang"
            return
        }
        guard let focused = FocusedText.read(processIdentifier: application.processIdentifier) else {
            message = "Bu matn maydonida tuzatish imkoni yo‘q yoki matn bo‘sh"
            return
        }

        let result: String
        if let source {
            let keyboardType = UInt32(LMGetKbdType())
            result = convert(focused.text, from: source.characters(for: keyboardType),
                             to: target.characters(for: keyboardType))
        } else {
            result = KoreanTwoSet.convertToLatinKeys(focused.text)
        }
        guard result != focused.text else {
            message = "Almashtiriladigan belgilar topilmadi"
            return
        }
        guard focused.replace(with: result, sourceIsCurrent: { KeyboardLayout.currentSourceID == sourceID }) else {
            message = "Matn maydoni o‘zgardi yoki tahrirlashga ruxsat bermadi"
            return
        }
        let switched = TISSelectInputSource(target.source) == noErr
        message = switched ? "Matn tuzatildi · \(target.name)" : "Matn tuzatildi. Klaviatura tili almashmadi"
    }
}

let app = NSApplication.shared
let delegate = LayoutFix()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
