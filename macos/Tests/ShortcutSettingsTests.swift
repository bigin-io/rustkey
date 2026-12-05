import Foundation

@main
struct ShortcutSettingsTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func freshDefaults() -> UserDefaults {
        let name = "dev.rustkey.shortcut-settings-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    static let controlShift = SwitchShortcut(keycode: nil, modifiers: [.control, .shift])
    static let controlShiftZ = SwitchShortcut(keycode: 6, modifiers: [.control, .shift])

    static func main() {
        vietkey_init(0)

        let fresh = AppState(defaults: freshDefaults())
        expect(
            fresh.shortcuts == ShortcutSettings(custom: true, globe: true, shortcut: .optionZ),
            "a fresh install isn't Option+Z and Globe: \(fresh.shortcuts)"
        )
        expect(!fresh.recordingShortcut, "a fresh install is recording a shortcut")

        // A setting stored before shortcuts could be chosen.
        let upgraded = freshDefaults()
        upgraded.set(false, forKey: "rustkey.shortcut.optionZ")
        let old = AppState(defaults: upgraded)
        expect(
            old.shortcuts == ShortcutSettings(custom: false, globe: true, shortcut: .optionZ),
            "an Option+Z turned off before the upgrade came back on: \(old.shortcuts)"
        )

        let defaults = freshDefaults()
        let first = AppState(defaults: defaults)
        first.setShortcuts(ShortcutSettings(custom: true, globe: false, shortcut: controlShift))
        let second = AppState(defaults: defaults)
        expect(
            second.shortcuts == ShortcutSettings(custom: true, globe: false, shortcut: controlShift),
            "a Control+Shift tap didn't persist: \(second.shortcuts)"
        )
        second.setShortcuts(ShortcutSettings(custom: true, globe: true, shortcut: controlShiftZ))
        expect(
            AppState(defaults: defaults).shortcuts.shortcut == controlShiftZ,
            "Control+Shift+Z didn't persist"
        )

        let corrupt = freshDefaults()
        corrupt.set(6, forKey: "rustkey.shortcut.keycode")
        corrupt.set(SwitchShortcut.Modifiers.shift.rawValue, forKey: "rustkey.shortcut.modifiers")
        expect(AppState(defaults: corrupt).shortcuts.shortcut == .optionZ, "a refused stored shortcut was loaded")
        let wrongType = freshDefaults()
        wrongType.set("x", forKey: "rustkey.shortcut.keycode")
        wrongType.set("y", forKey: "rustkey.shortcut.modifiers")
        expect(AppState(defaults: wrongType).shortcuts.shortcut == .optionZ, "a corrupt stored shortcut wasn't Option+Z")

        fresh.setRecordingShortcut(true)
        expect(fresh.recordingShortcut, "recording didn't start")
        fresh.setRecordingShortcut(false)
        expect(!fresh.recordingShortcut, "recording didn't stop")

        let both = ShortcutHint.title(for: ShortcutSettings(custom: true, globe: true, shortcut: controlShift))
        expect(both == "Control+Shift or Globe (fn) switches the language", "hint: \(String(describing: both))")
        let alone = ShortcutHint.title(for: ShortcutSettings(custom: true, globe: false, shortcut: controlShiftZ))
        expect(alone == "Control+Shift+Z switches the language", "hint: \(String(describing: alone))")
        let layout = ShortcutHint.title(
            for: ShortcutSettings(custom: true, globe: false, shortcut: .optionZ),
            key: { $0 == 6 ? "w" : nil }
        )
        expect(layout == "Option+W switches the language", "the hint ignores the layout: \(String(describing: layout))")
        expect(
            ShortcutHint.title(for: ShortcutSettings(custom: false, globe: true, shortcut: controlShift))
                == "Globe (fn) switches the language",
            "a turned-off shortcut is named in the hint"
        )

        if failures > 0 {
            exit(1)
        }
        print("shortcut settings tests: all cases pass")
    }
}
