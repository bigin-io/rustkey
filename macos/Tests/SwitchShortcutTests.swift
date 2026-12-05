import CoreGraphics
import Foundation

@main
struct SwitchShortcutTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static let control = SwitchShortcut.Modifiers.control
    static let option = SwitchShortcut.Modifiers.option
    static let shift = SwitchShortcut.Modifiers.shift
    static let command = SwitchShortcut.Modifiers.command

    static let controlShiftZ = SwitchShortcut(keycode: 6, modifiers: [.control, .shift])
    static let controlShift = SwitchShortcut(keycode: nil, modifiers: [.control, .shift])
    static let optionShift = SwitchShortcut(keycode: nil, modifiers: [.option, .shift])

    static func letters(_ keycode: UInt16) -> String? {
        [6: "z", 0: "a", 1: "s"][keycode]
    }

    // MARK: AC-001

    static func shortcutRules() {
        let optionZ = SwitchShortcut.optionZ
        expect(optionZ.matches(keycode: 6, flags: .maskAlternate), "Option+Z didn't match")
        expect(!optionZ.matches(keycode: 6, flags: [.maskAlternate, .maskShift]), "Option+Shift+Z matched Option+Z")
        expect(!optionZ.matches(keycode: 6, flags: []), "a plain z matched Option+Z")
        expect(!optionZ.matches(keycode: 7, flags: .maskAlternate), "Option+X matched Option+Z")
        expect(
            optionZ.matches(keycode: 6, flags: [.maskAlternate, .maskAlphaShift, .maskNonCoalesced]),
            "Caps Lock or other flags stopped Option+Z matching"
        )
        expect(controlShiftZ.matches(keycode: 6, flags: [.maskControl, .maskShift]), "Control+Shift+Z didn't match")
        expect(!controlShiftZ.matches(keycode: 6, flags: .maskControl), "Control+Z matched Control+Shift+Z")
        expect(!controlShift.matches(keycode: 6, flags: [.maskControl, .maskShift]), "a modifier tap matched a key")

        for valid in [
            optionZ, controlShiftZ, controlShift, optionShift,
            SwitchShortcut(keycode: 49, modifiers: [.command, .shift]),
            SwitchShortcut(keycode: 49, modifiers: .control),
        ] {
            expect(valid.problem == nil, "\(valid) was refused: \(String(describing: valid.problem))")
        }
        expect(SwitchShortcut(keycode: 6, modifiers: .shift).problem == .needsModifier, "Shift+Z was accepted")
        expect(SwitchShortcut(keycode: 6, modifiers: []).problem == .needsModifier, "a plain key was accepted")
        expect(SwitchShortcut(keycode: 6, modifiers: .command).problem == .commandAlone, "Command+Z was accepted")
        expect(SwitchShortcut(keycode: nil, modifiers: .control).problem == .needsTwoModifiers, "a Control tap was accepted")
        expect(SwitchShortcut(keycode: nil, modifiers: []).problem == .needsTwoModifiers, "an empty tap was accepted")
        expect(SwitchShortcut(keycode: nil, modifiers: [.control, .option]).problem == .voiceOverKeys, "a VoiceOver-key tap was accepted")
        expect(SwitchShortcut(keycode: 124, modifiers: [.control, .option]).problem == .voiceOverKeys, "a VoiceOver command was accepted")
        expect(SwitchShortcut(keycode: 6, modifiers: [.control, .option, .shift]).problem == nil, "Control+Option+Shift+Z was refused")

        expect(optionZ.name(key: letters) == "Option+Z", "name: \(optionZ.name(key: letters))")
        expect(controlShiftZ.name(key: letters) == "Control+Shift+Z", "name: \(controlShiftZ.name(key: letters))")
        expect(controlShift.name(key: letters) == "Control+Shift", "name: \(controlShift.name(key: letters))")
        let all = SwitchShortcut(keycode: 0, modifiers: [.command, .shift, .option, .control])
        expect(all.name(key: letters) == "Control+Option+Shift+Command+A", "order: \(all.name(key: letters))")
        let space = SwitchShortcut(keycode: 49, modifiers: [.command, .shift])
        expect(space.name(key: { _ in " " }) == "Shift+Command+Space", "space: \(space.name(key: { _ in " " }))")
        let f5 = SwitchShortcut(keycode: 96, modifiers: .control)
        expect(f5.name(key: { _ in nil }) == "Control+F5", "f5: \(f5.name(key: { _ in nil }))")
        let unknown = SwitchShortcut(keycode: 50, modifiers: .control)
        expect(unknown.name(key: { _ in nil }) == "Control+Key 50", "unknown: \(unknown.name(key: { _ in nil }))")

        for shortcut in [optionZ, controlShiftZ, controlShift, all] {
            let back = SwitchShortcut(storedKeycode: shortcut.storedKeycode, storedModifiers: shortcut.storedModifiers)
            expect(back == shortcut, "\(shortcut) didn't round-trip: \(String(describing: back))")
        }
        expect(SwitchShortcut(storedKeycode: 6, storedModifiers: 1 << 3) == nil, "a refused stored shortcut was loaded")
        expect(SwitchShortcut(storedKeycode: 70000, storedModifiers: 2) == nil, "an out-of-range keycode was loaded")
        expect(SwitchShortcut(storedKeycode: 6, storedModifiers: 99) == nil, "unknown modifier bits were loaded")
    }

    // MARK: AC-002

    static let ms: UInt64 = 1_000_000

    /// Runs flag changes (each with its time in ms) through a fresh tap; true if any toggled.
    static func taps(
        _ steps: [(CGEventFlags, UInt64)],
        shortcut: SwitchShortcut = controlShift,
        enabled: Bool = true,
        secure: Bool = false,
        interruptAfter: Int? = nil
    ) -> Int {
        var tap = ModifierTap()
        var toggles = 0
        for (index, step) in steps.enumerated() {
            if tap.flagsChanged(flags: step.0, shortcut: shortcut, enabled: enabled, secure: secure, timestamp: step.1 * ms) {
                toggles += 1
            }
            if index == interruptAfter {
                tap.interrupt()
            }
        }
        return toggles
    }

    static func modifierTap() {
        let both: CGEventFlags = [.maskControl, .maskShift]
        expect(taps([(.maskControl, 0), (both, 50), (.maskShift, 150), ([], 200)]) == 1, "a quick Control+Shift tap didn't toggle")
        expect(taps([(.maskShift, 0), (both, 30), ([], 120)]) == 1, "Shift first, then Control, didn't toggle")
        expect(taps([(.maskControl, 0), (both, 50), ([], 700)]) == 0, "a slow hold toggled")
        expect(taps([(.maskControl, 0), (both, 50), ([], 150)], interruptAfter: 1) == 0, "a key in between toggled")
        expect(taps([(.maskControl, 0), (both, 50), ([], 150)], interruptAfter: 0) == 0, "Control+C, then Shift, toggled")
        expect(taps([(.maskControl, 0), (both, 50), ([.maskControl, .maskShift, .maskAlternate], 80), ([], 150)]) == 0, "a third modifier toggled")
        expect(taps([(.maskControl, 0), ([], 80)]) == 0, "Control alone toggled a Control+Shift tap")
        expect(taps([(.maskControl, 0), (both, 50), ([], 150)], enabled: false) == 0, "a turned-off tap toggled")
        expect(taps([(.maskControl, 0), (both, 50), ([], 150)], secure: true) == 0, "a tap under Secure Input toggled")
        expect(taps([(.maskControl, 0), (both, 50), ([], 150)], shortcut: .optionZ) == 0, "a chord shortcut toggled on a tap")
        expect(
            taps([(.maskControl, 0), (both, 50), ([], 150), (.maskShift, 400), (both, 420), ([], 500)]) == 2,
            "two taps in a row didn't toggle twice"
        )
        expect(
            taps([(.maskControl, 0), (both, 50), (.maskControl, 90), (both, 120), ([], 200)]) == 1,
            "releasing and pressing Shift again inside one hold didn't toggle once"
        )
        expect(
            taps([(.maskControl, 0), (both, 50), ([], 150)], interruptAfter: 2) == 1,
            "a key after the release cancelled the toggle"
        )
        let optionShiftFlags: CGEventFlags = [.maskAlternate, .maskShift]
        expect(taps([(.maskAlternate, 0), (optionShiftFlags, 40), ([], 100)], shortcut: optionShift) == 1, "an Option+Shift tap didn't toggle")
        expect(taps([(.maskControl, 0), (both, 50), ([], 150)], shortcut: optionShift) == 0, "Control+Shift toggled an Option+Shift tap")
    }

    // MARK: AC-003

    static func tapDecision() {
        func action(
            _ keycode: UInt16, _ flags: CGEventFlags, shortcut: SwitchShortcut = .optionZ,
            autorepeat: Int64 = 0, secure: Bool = false, enabled: Bool = true, recording: Bool = false
        ) -> ModeShortcut.Action {
            ModeShortcut.action(
                keycode: keycode, flags: flags, secure: secure, autorepeat: autorepeat,
                enabled: enabled, shortcut: shortcut, recording: recording
            )
        }
        let controlShiftFlags: CGEventFlags = [.maskControl, .maskShift]
        expect(action(6, controlShiftFlags, shortcut: controlShiftZ) == .toggle, "Control+Shift+Z didn't toggle")
        expect(action(6, controlShiftFlags, shortcut: controlShiftZ, autorepeat: 1) == .consume, "its autorepeat wasn't consumed")
        expect(action(6, .maskAlternate, shortcut: controlShiftZ) == .passThrough, "Option+Z still toggled after another chord was chosen")
        expect(action(6, .maskAlternate) == .toggle, "the default Option+Z didn't toggle")
        expect(action(6, controlShiftFlags, shortcut: controlShift) == .passThrough, "a key toggled a modifier-tap shortcut")
        expect(action(6, controlShiftFlags, shortcut: controlShiftZ, secure: true) == .passThrough, "a chord fired under Secure Input")
        expect(action(6, controlShiftFlags, shortcut: controlShiftZ, enabled: false) == .passThrough, "a turned-off chord fired")
        expect(action(6, controlShiftFlags, shortcut: controlShiftZ, recording: true) == .recordShortcut, "a chord fired while recording")
        expect(action(6, .maskAlternate, recording: true) == .recordShortcut, "Option+Z fired while recording")
        expect(action(0, [], recording: true) == .recordShortcut, "a letter typed while recording reaches the engine")
        expect(action(53, [], recording: true) == .recordShortcut, "Escape while recording reaches the engine")
        expect(action(0, []) == .passThrough, "a letter stopped reaching the engine")
        expect(action(6, .maskShift, shortcut: controlShiftZ) == .passThrough, "a capital Z matched")
        expect(action(6, [], shortcut: controlShiftZ) == .passThrough, "a plain z matched")

        var tap = ModifierTap()
        _ = tap.flagsChanged(flags: .maskControl, shortcut: controlShift, enabled: true, secure: false, timestamp: 0, recording: true)
        _ = tap.flagsChanged(flags: controlShiftFlags, shortcut: controlShift, enabled: true, secure: false, timestamp: 20 * ms, recording: true)
        let fired = tap.flagsChanged(flags: [], shortcut: controlShift, enabled: true, secure: false, timestamp: 90 * ms, recording: true)
        expect(!fired, "a modifier tap fired while recording")
    }

    // MARK: AC-004

    static func recorder() {
        var recorder = ShortcutRecorder()
        expect(recorder.flagsChanged(flags: .maskControl) == .waiting, "a modifier alone ended recording")
        expect(recorder.flagsChanged(flags: [.maskControl, .maskShift]) == .waiting, "two modifiers ended recording")
        expect(recorder.keyDown(keycode: 6, flags: [.maskControl, .maskShift]) == .recorded(controlShiftZ), "Control+Shift+Z wasn't recorded")

        recorder = ShortcutRecorder()
        _ = recorder.flagsChanged(flags: .maskAlternate)
        _ = recorder.flagsChanged(flags: [.maskAlternate, .maskShift])
        expect(recorder.flagsChanged(flags: .maskShift) == .waiting, "a partial release ended recording")
        expect(recorder.flagsChanged(flags: []) == .recorded(optionShift), "an Option+Shift tap wasn't recorded")

        recorder = ShortcutRecorder()
        _ = recorder.flagsChanged(flags: .maskControl)
        expect(recorder.flagsChanged(flags: []) == .refused(.needsTwoModifiers), "a Control tap wasn't refused")

        recorder = ShortcutRecorder()
        expect(recorder.keyDown(keycode: 6, flags: .maskShift) == .refused(.needsModifier), "Shift+Z wasn't refused")
        recorder = ShortcutRecorder()
        expect(recorder.keyDown(keycode: 6, flags: .maskCommand) == .refused(.commandAlone), "Command+Z wasn't refused")
        recorder = ShortcutRecorder()
        expect(recorder.keyDown(keycode: 53, flags: []) == .cancelled, "Escape didn't cancel")
        recorder = ShortcutRecorder()
        expect(recorder.keyDown(keycode: 53, flags: .maskControl) == .cancelled, "Control+Escape didn't cancel")

        // A refusal keeps listening for another try.
        recorder = ShortcutRecorder()
        _ = recorder.keyDown(keycode: 6, flags: .maskShift)
        expect(recorder.keyDown(keycode: 6, flags: .maskAlternate) == .recorded(.optionZ), "recording stopped after a refusal")

        // Modifiers held for a chord don't record a tap when they're let go.
        recorder = ShortcutRecorder()
        _ = recorder.flagsChanged(flags: [.maskControl, .maskShift])
        _ = recorder.keyDown(keycode: 6, flags: .maskShift)
        expect(recorder.flagsChanged(flags: []) == .waiting, "releasing a chord's modifiers recorded a tap")

        // A refused plain key doesn't spoil the tap that follows.
        recorder = ShortcutRecorder()
        expect(recorder.keyDown(keycode: 0, flags: []) == .refused(.needsModifier), "a plain key wasn't refused")
        _ = recorder.flagsChanged(flags: .maskControl)
        _ = recorder.flagsChanged(flags: [.maskControl, .maskShift])
        expect(recorder.flagsChanged(flags: []) == .recorded(controlShift), "the tap after a refused key wasn't recorded")

        // A tap is the modifiers held together, not every modifier touched.
        recorder = ShortcutRecorder()
        _ = recorder.flagsChanged(flags: .maskControl)
        _ = recorder.flagsChanged(flags: [.maskControl, .maskShift])
        _ = recorder.flagsChanged(flags: .maskControl)
        _ = recorder.flagsChanged(flags: [.maskControl, .maskAlternate])
        let outcome = recorder.flagsChanged(flags: [])
        expect(outcome != .recorded(SwitchShortcut(keycode: nil, modifiers: [.control, .option, .shift])), "a set never held together was recorded")
        expect(outcome == .recorded(controlShift), "the first set held together wasn't recorded: \(outcome)")

        recorder = ShortcutRecorder()
        _ = recorder.flagsChanged(flags: .maskControl)
        _ = recorder.flagsChanged(flags: [.maskControl, .maskAlternate])
        expect(recorder.flagsChanged(flags: []) == .refused(.voiceOverKeys), "a VoiceOver-key tap wasn't refused")
    }

    static func main() {
        let modes = CommandLine.arguments.dropFirst()
        let run = modes.isEmpty ? ["rules", "tap", "decision", "recorder"] : Array(modes)
        for mode in run {
            switch mode {
            case "rules": shortcutRules()
            case "tap": modifierTap()
            case "decision": tapDecision()
            case "recorder": recorder()
            default:
                print("FAIL unknown mode \(mode)")
                failures += 1
            }
        }
        if failures > 0 {
            exit(1)
        }
        print("switch shortcut tests: all cases pass")
    }
}
