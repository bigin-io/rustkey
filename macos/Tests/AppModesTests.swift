import CoreGraphics
import Foundation

@main
struct AppModesTests {
    static func main() {
        var failures = 0
        failures += defaultsFailures()
        failures += memoryFailures()
        failures += shortcutFailures()
        failures += applyFailures()
        if failures > 0 {
            exit(1)
        }
        print("app mode tests: all cases pass")
    }

    static func freshDefaults() -> UserDefaults {
        let name = "dev.rustkey.app-mode-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    static func defaultsFailures() -> Int {
        let modes = AppModes(defaults: freshDefaults())
        var failures = 0
        let english = [
            "com.apple.Terminal",
            "com.googlecode.iterm2",
            "com.microsoft.VSCode",
            "com.apple.dt.Xcode",
            "com.adobe.Photoshop",
            "com.jetbrains.intellij",
            "com.todesktop.230313mzl4w4u92",
        ]
        for bundle in english where modes.mode(for: bundle) != .english {
            print("FAIL \(bundle) should default to English")
            failures += 1
        }
        for bundle in ["com.apple.TextEdit", "com.google.Chrome", "dev.rustkey.app"] where modes.mode(for: bundle) != .vietnamese {
            print("FAIL \(bundle) should default to Vietnamese")
            failures += 1
        }
        if modes.mode(for: nil) != .vietnamese {
            print("FAIL no bundle ID should use the default language")
            failures += 1
        }
        return failures
    }

    static func memoryFailures() -> Int {
        let defaults = freshDefaults()
        let modes = AppModes(defaults: defaults)
        var failures = 0

        modes.setMode(.vietnamese, for: "com.apple.Terminal")
        if modes.mode(for: "com.apple.Terminal") != .vietnamese {
            print("FAIL a remembered mode did not override the exclusion default")
            failures += 1
        }
        let again = AppModes(defaults: defaults)
        if again.mode(for: "com.apple.Terminal") != .vietnamese {
            print("FAIL a remembered mode did not persist")
            failures += 1
        }

        modes.setDefaultMode(.english)
        if modes.mode(for: "com.apple.TextEdit") != .english {
            print("FAIL an unlisted app did not follow the default")
            failures += 1
        }
        if modes.mode(for: "com.apple.Terminal") != .vietnamese {
            print("FAIL the remembered mode lost to the default")
            failures += 1
        }
        if modes.mode(for: "com.adobe.Photoshop") != .english {
            print("FAIL the exclusion default changed with the default language")
            failures += 1
        }

        modes.setDefaultMode(.vietnamese)
        if modes.mode(for: "com.apple.TextEdit") != .vietnamese {
            print("FAIL the default language did not follow back")
            failures += 1
        }

        let corrupt = freshDefaults()
        corrupt.set(
            ["com.apple.Terminal": "vi", "com.apple.TextEdit": 3],
            forKey: "rustkey.appModes"
        )
        let corrupted = AppModes(defaults: corrupt)
        if corrupted.mode(for: "com.apple.Terminal") != .vietnamese {
            print("FAIL a corrupt entry dropped a good one")
            failures += 1
        }
        if corrupted.mode(for: "com.apple.TextEdit") != .vietnamese {
            print("FAIL a corrupt entry did not fall back")
            failures += 1
        }
        return failures
    }

    static func shortcutFailures() -> Int {
        var failures = 0
        let z: UInt16 = 6
        if !SwitchShortcut.optionZ.matches(keycode: z, flags: [.maskAlternate]) {
            print("FAIL Option+Z did not match")
            failures += 1
        }
        let chords: [CGEventFlags] = [
            [.maskAlternate, .maskShift],
            [.maskAlternate, .maskCommand],
            [.maskAlternate, .maskControl],
        ]
        for flags in chords where SwitchShortcut.optionZ.matches(keycode: z, flags: flags) {
            print("FAIL a chord matched the shortcut")
            failures += 1
        }
        if SwitchShortcut.optionZ.matches(keycode: z, flags: []) {
            print("FAIL Z without Option matched")
            failures += 1
        }
        if SwitchShortcut.optionZ.matches(keycode: 0, flags: [.maskAlternate]) {
            print("FAIL Option+A matched")
            failures += 1
        }
        if !ModeShortcut.toggles(autorepeat: 0) {
            print("FAIL the first press did not toggle")
            failures += 1
        }
        if ModeShortcut.toggles(autorepeat: 1) {
            print("FAIL an autorepeat toggled")
            failures += 1
        }
        let option: CGEventFlags = [.maskAlternate]
        if ModeShortcut.action(keycode: z, flags: option, secure: false, autorepeat: 0) != .toggle {
            print("FAIL the first press was not a toggle")
            failures += 1
        }
        if ModeShortcut.action(keycode: z, flags: option, secure: false, autorepeat: 1) != .consume {
            print("FAIL an autorepeat was not consumed")
            failures += 1
        }
        if ModeShortcut.action(keycode: z, flags: option, secure: true, autorepeat: 0) != .passThrough {
            print("FAIL Secure Input did not pass the shortcut through")
            failures += 1
        }
        if ModeShortcut.action(keycode: 0, flags: option, secure: false, autorepeat: 0) != .passThrough {
            print("FAIL a non-shortcut was consumed")
            failures += 1
        }
        return failures
    }

    static func applyFailures() -> Int {
        vietkey_init(0)
        let state = AppState(defaults: freshDefaults(), ownBundleID: "dev.rustkey.app")
        var failures = 0

        state.frontmostChanged(bundleID: "com.apple.Terminal")
        if state.mode != .english {
            print("FAIL Terminal did not switch to English")
            failures += 1
        }
        if vietkey_process_key(9, 0, 0).action != VIETKEY_PASS_THROUGH {
            print("FAIL English mode transformed a key")
            failures += 1
        }

        state.frontmostChanged(bundleID: "com.apple.TextEdit")
        if state.mode != .vietnamese {
            print("FAIL TextEdit did not switch to Vietnamese")
            failures += 1
        }
        // Opening our own Settings must not change the typing mode.
        state.frontmostChanged(bundleID: "dev.rustkey.app")
        if state.mode != .vietnamese || state.bundleID != "com.apple.TextEdit" {
            print("FAIL the app treated its own window as the typing app")
            failures += 1
        }
        var tone: vietkey_result?
        for keycode in [UInt16(9), 34, 14, 14, 38] {
            tone = vietkey_process_key(keycode, 0, 0)
        }
        if let text = tone?.text, String(cString: text) == "việ" {
            // The Vietnamese path still transforms.
        } else {
            print("FAIL Vietnamese mode did not transform")
            failures += 1
        }

        state.toggleMode()
        if state.mode != .english {
            print("FAIL the shortcut did not toggle to English")
            failures += 1
        }
        state.frontmostChanged(bundleID: "com.apple.Terminal")
        if state.mode != .english {
            print("FAIL Terminal lost its English mode")
            failures += 1
        }
        state.frontmostChanged(bundleID: "com.apple.TextEdit")
        if state.mode != .english {
            print("FAIL the toggled mode was not remembered")
            failures += 1
        }
        if vietkey_process_key(14, 0, 0).action != VIETKEY_PASS_THROUGH {
            print("FAIL the remembered English mode did not reach the engine")
            failures += 1
        }

        state.setMode(.vietnamese)
        state.frontmostChanged(bundleID: "com.apple.TextEdit")
        if state.mode != .vietnamese {
            print("FAIL choosing Vietnamese was not remembered")
            failures += 1
        }

        // The default applies to an app without a remembered mode, never to one with it.
        state.frontmostChanged(bundleID: "com.google.Chrome")
        if state.mode != .vietnamese {
            print("FAIL Chrome started outside the default language")
            failures += 1
        }
        state.setDefaultMode(.english)
        if state.mode != .english {
            print("FAIL the default language did not reach the frontmost app")
            failures += 1
        }
        if vietkey_process_key(9, 0, 0).action != VIETKEY_PASS_THROUGH {
            print("FAIL the new default did not reach the engine")
            failures += 1
        }
        state.frontmostChanged(bundleID: "com.apple.TextEdit")
        if state.mode != .vietnamese {
            print("FAIL the default overrode a remembered mode")
            failures += 1
        }
        return failures
    }
}
