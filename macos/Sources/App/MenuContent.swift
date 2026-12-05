import Foundation

struct PermissionNotice: Equatable {
    let title: String
    let message: String
    let settingsURL: URL

    private static let accessibilityPane = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    )!

    static let accessibilityMissing = PermissionNotice(
        title: NSLocalizedString("Rustkey needs Accessibility access", comment: ""),
        message: NSLocalizedString("Turn on Rustkey in System Settings → Privacy & Security → Accessibility. Typing starts once it is on.", comment: ""),
        settingsURL: accessibilityPane
    )

    static let openSettingsTitle = NSLocalizedString("Open Accessibility Settings…", comment: "Menu item")

    // NSMenu items never wrap, so the alert-length message is split for the menu.
    static let menuHints = [
        NSLocalizedString("Turn on Rustkey in Privacy & Security → Accessibility.", comment: "Menu line"),
        NSLocalizedString("Typing starts once it is on.", comment: "Menu line"),
    ]

    static func forTrust(_ trusted: Bool) -> PermissionNotice? {
        trusted ? nil : accessibilityMissing
    }

    static let tapFailed = PermissionNotice(
        title: NSLocalizedString("Rustkey could not start", comment: ""),
        message: NSLocalizedString("macOS did not let Rustkey read the keyboard. Check that Rustkey is turned on in System Settings → Privacy & Security → Accessibility, then open Rustkey again.", comment: ""),
        settingsURL: accessibilityPane
    )
}

struct SecureInputNotice: Equatable {
    let title: String
    let hint: String

    static func forSecureInput(_ enabled: Bool) -> SecureInputNotice? {
        guard enabled else {
            return nil
        }
        return SecureInputNotice(
            title: NSLocalizedString("Secure Input is on", comment: ""),
            hint: NSLocalizedString("Keys pass through. Turn it off in the app that enabled it.", comment: "")
        )
    }
}

enum ShortcutHint {
    /// `key` gives the character the current layout prints on a keycode.
    static func title(for shortcuts: ShortcutSettings, key: (UInt16) -> String? = SwitchShortcut.usKey) -> String? {
        let name = shortcuts.shortcut.name(key: key)
        switch (shortcuts.custom, shortcuts.globe) {
        case (true, true):
            return String(format: NSLocalizedString("%@ or Globe (fn) switches the language", comment: "Menu line; %@ is a shortcut such as Option+Z"), name)
        case (true, false):
            return String(format: NSLocalizedString("%@ switches the language", comment: "Menu line; %@ is a shortcut such as Option+Z"), name)
        case (false, true):
            return NSLocalizedString("Globe (fn) switches the language", comment: "Menu line")
        case (false, false):
            return nil
        }
    }

    static let globeNote = NSLocalizedString("For Globe to only switch the language, set System Settings → Keyboard → \"Press 🌐 key to\" to Do Nothing.", comment: "")
}
