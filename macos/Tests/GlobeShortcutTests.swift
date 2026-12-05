import CoreGraphics
import Foundation

@main
struct GlobeShortcutTests {
    static let globe: UInt16 = 63
    static let fn: CGEventFlags = [.maskSecondaryFn]

    static func main() {
        var failures = 0
        failures += globeTapFailures()
        failures += disabledFailures()
        failures += settingsFailures()
        failures += hintFailures()
        failures += noteFailures()
        if failures > 0 {
            exit(1)
        }
        print("globe shortcut tests: all cases pass")
    }

    static func freshDefaults() -> UserDefaults {
        let name = "dev.rustkey.globe-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    static func check(_ ok: Bool, _ message: String) -> Int {
        if ok {
            return 0
        }
        print("FAIL \(message)")
        return 1
    }

    // Presses and releases Globe, running `between` while it is held; true when it toggled.
    static func tap(
        _ shortcut: inout GlobeShortcut,
        enabled: Bool = true,
        secure: Bool = false,
        between: (inout GlobeShortcut) -> Void = { _ in }
    ) -> Bool {
        let down = shortcut.flagsChanged(keycode: globe, flags: fn, enabled: enabled, secure: secure)
        between(&shortcut)
        let up = shortcut.flagsChanged(keycode: globe, flags: [], enabled: enabled, secure: secure)
        return down || up
    }

    static func globeTapFailures() -> Int {
        var failures = 0
        var shortcut = GlobeShortcut()
        failures += check(tap(&shortcut), "a lone Globe tap did not toggle")
        failures += check(tap(&shortcut), "a second Globe tap did not toggle")

        var pressOnly = GlobeShortcut()
        failures += check(
            !pressOnly.flagsChanged(keycode: globe, flags: fn, enabled: true, secure: false),
            "Globe toggled on press"
        )

        var arrow = GlobeShortcut()
        failures += check(!tap(&arrow) { $0.keyDown() }, "Globe+arrow toggled")
        failures += check(tap(&arrow), "a lone tap after a chord did not toggle")

        var shift = GlobeShortcut()
        failures += check(
            !tap(&shift) {
                _ = $0.flagsChanged(keycode: 56, flags: [.maskSecondaryFn, .maskShift], enabled: true, secure: false)
                _ = $0.flagsChanged(keycode: 56, flags: fn, enabled: true, secure: false)
            },
            "Globe with Shift toggled"
        )

        var held = GlobeShortcut()
        failures += check(
            !held.flagsChanged(keycode: globe, flags: [.maskSecondaryFn, .maskCommand], enabled: true, secure: false)
                && !held.flagsChanged(keycode: globe, flags: [.maskCommand], enabled: true, secure: false),
            "Globe pressed with Command held toggled"
        )

        var releaseOnly = GlobeShortcut()
        failures += check(
            !releaseOnly.flagsChanged(keycode: globe, flags: [], enabled: true, secure: false),
            "a release without a press toggled"
        )

        var secure = GlobeShortcut()
        failures += check(!tap(&secure, secure: true), "Globe toggled under Secure Input")
        return failures
    }

    static func disabledFailures() -> Int {
        var failures = 0
        let z: UInt16 = 6
        let option: CGEventFlags = [.maskAlternate]
        failures += check(
            ModeShortcut.action(keycode: z, flags: option, secure: false, autorepeat: 0, enabled: false) == .passThrough,
            "a turned-off Option+Z did not pass through"
        )
        failures += check(
            ModeShortcut.action(keycode: z, flags: option, secure: false, autorepeat: 1, enabled: false) == .passThrough,
            "a turned-off Option+Z autorepeat did not pass through"
        )
        failures += check(
            ModeShortcut.action(keycode: z, flags: option, secure: false, autorepeat: 0, enabled: true) == .toggle,
            "an enabled Option+Z did not toggle"
        )
        var shortcut = GlobeShortcut()
        failures += check(!tap(&shortcut, enabled: false), "a turned-off Globe toggled")
        return failures
    }

    static func settingsFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let defaults = freshDefaults()
        let first = AppState(defaults: defaults)
        failures += check(
            first.shortcuts == ShortcutSettings(custom: true, globe: true),
            "a fresh install did not have both shortcuts on: \(first.shortcuts)"
        )
        first.setShortcuts(ShortcutSettings(custom: false, globe: true))
        let second = AppState(defaults: defaults)
        failures += check(
            second.shortcuts == ShortcutSettings(custom: false, globe: true),
            "Option+Z off was not remembered: \(second.shortcuts)"
        )
        second.setShortcuts(ShortcutSettings(custom: true, globe: false))
        let third = AppState(defaults: defaults)
        failures += check(
            third.shortcuts == ShortcutSettings(custom: true, globe: false),
            "Globe off was not remembered: \(third.shortcuts)"
        )

        let corrupt = freshDefaults()
        corrupt.set("bogus", forKey: "rustkey.shortcut.optionZ")
        corrupt.set(["x"], forKey: "rustkey.shortcut.globe")
        let fallback = AppState(defaults: corrupt)
        failures += check(
            fallback.shortcuts == ShortcutSettings(custom: true, globe: true),
            "corrupt shortcut values did not fall back to on: \(fallback.shortcuts)"
        )
        return failures
    }

    static func hintFailures() -> Int {
        var failures = 0
        failures += check(
            ShortcutHint.title(for: ShortcutSettings(custom: true, globe: true))
                == "Option+Z or Globe (fn) switches the language",
            "hint with both on"
        )
        failures += check(
            ShortcutHint.title(for: ShortcutSettings(custom: true, globe: false))
                == "Option+Z switches the language",
            "hint with Option+Z only"
        )
        failures += check(
            ShortcutHint.title(for: ShortcutSettings(custom: false, globe: true))
                == "Globe (fn) switches the language",
            "hint with Globe only"
        )
        failures += check(
            ShortcutHint.title(for: ShortcutSettings(custom: false, globe: false)) == nil,
            "hint with both off"
        )
        return failures
    }

    static func noteFailures() -> Int {
        var failures = 0
        let note = ShortcutHint.globeNote
        failures += check(note.contains("Keyboard"), "the Globe note does not name the Keyboard pane: \(note)")
        failures += check(note.contains("Press 🌐 key to"), "the Globe note does not quote the setting: \(note)")
        failures += check(note.contains("Do Nothing"), "the Globe note does not name Do Nothing: \(note)")
        return failures
    }
}
