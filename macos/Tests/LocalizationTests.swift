import Foundation

// Run beside `vi.lproj` and `en.lproj`, with `vi` or `en` as the expected
// language and `-AppleLanguages` choosing the Mac's language.
@main
struct LocalizationTests {
    static var failures = 0

    static func expect(_ actual: String?, _ expected: String) {
        if actual != expected {
            print("FAIL expected \"\(expected)\", got \"\(actual ?? "nil")\"")
            failures += 1
        }
    }

    static func main() {
        switch CommandLine.arguments.dropFirst().first {
        case "vi": vietnameseCopy()
        case "en": englishCopy()
        default:
            print("usage: localization-tests vi|en -AppleLanguages '(<language>)'")
            exit(2)
        }
        if failures > 0 {
            exit(1)
        }
        print("localization tests: all cases pass")
    }

    static func vietnameseCopy() {
        expect(SettingsTab.general.title, "Chung")
        expect(SettingsTab.typing.title, "Gõ phím")
        expect(SettingsTab.shortcuts.title, "Phím tắt")
        expect(SettingsTab.learnedWords.title, "Từ đã học")
        expect(SettingsTab.about.title, "Giới thiệu")
        expect(RememberedAppsCopy.summary(count: 0), "Chưa có")
        expect(RememberedAppsCopy.summary(count: 1), "1 ứng dụng")
        expect(RememberedAppsCopy.summary(count: 3), "3 ứng dụng")
        expect(LearnedWordsCopy.count(1), "Đã học 1 từ")
        expect(LearnedWordsCopy.count(12), "Đã học 12 từ")
        expect(
            LoginItemCopy.footer(status: .enabled, failure: nil, installed: true),
            "Mở Rustkey khi bạn đăng nhập để gõ tiếng Việt được ngay."
        )
        expect(
            LoginItemCopy.footer(status: .off, failure: nil, installed: false),
            "Chuyển Rustkey vào thư mục Ứng dụng để mở khi đăng nhập."
        )
        expect(AboutInfo.summary, "Bộ gõ tiếng Việt Telex và VNI cho macOS")
        expect(AboutInfo.versionLine(["CFBundleShortVersionString": "1.0", "CFBundleVersion": "3"]), "Phiên bản 1.0 (3)")
        expect(UpdateStatus.checking.message, "Đang kiểm tra…")
        expect(UpdateStatus.upToDate("1.0").message, "Rustkey 1.0 là phiên bản mới nhất.")
        expect(UpdateStatus.available("1.1").downloadLabel, "Tải Rustkey 1.1")
        expect(PermissionNotice.accessibilityMissing.title, "Rustkey cần quyền Trợ năng")
        expect(PermissionNotice.openSettingsTitle, "Mở cài đặt Trợ năng…")
        expect(SecureInputNotice.forSecureInput(true)?.title, "Nhập liệu bảo mật đang bật")
        expect(
            ShortcutHint.title(for: ShortcutSettings(custom: true, globe: true)),
            "Nhấn Option+Z hoặc phím Globe (fn) để chuyển ngôn ngữ"
        )
        expect(AppState.statusAccessibilityLabel(for: .vietnamese), "Rustkey: Tiếng Việt")
        expect(AppState.statusAccessibilityLabel(for: .english), "Rustkey: Tiếng Anh")
        expect(InterfaceLanguage.system.title, "Theo macOS")
        expect(AbbreviationsCopy.summary(count: 1), "1 từ tắt")
        expect(AbbreviationsCopy.summary(count: 16), "16 từ tắt")
        expect(AbbreviationsCopy.footer(nil), "Từ tắt được thay khi kết thúc từ: vn → Việt Nam.")
        expect(AbbreviationsCopy.footer(.invalidImport(line: 3)), "Từ tắt được thay khi kết thúc từ: vn → Việt Nam.")
        expect(AbbreviationsCopy.message(.invalidImport(line: 3)), "Không đọc được dòng 3 của tệp đó. Chưa nhập mục nào.")
        expect(InterfaceLanguage.vietnamese.title, "Tiếng Việt")
        expect(InterfaceLanguage.english.title, "English")
        expect(RestartCopy.footer, "Khởi động lại Rustkey để đổi ngôn ngữ.")
        expect(RestartCopy.button, "Khởi động lại ngay")
        expect(
            ShortcutHint.title(for: ShortcutSettings(custom: true, globe: false, shortcut: SwitchShortcut(keycode: nil, modifiers: [.control, .shift]))),
            "Nhấn Control+Shift để chuyển ngôn ngữ"
        )
        expect(ShortcutCopy.prompt(nil), "Nhấn tổ hợp phím…")
        expect(ShortcutCopy.prompt(.needsTwoModifiers), "Nhấn hai phím bổ trợ, như Control+Shift")
        expect(MenuBarCopy.showBadge, "Hiện biểu tượng ngôn ngữ")
    }

    static func englishCopy() {
        expect(SettingsTab.general.title, "General")
        expect(SettingsTab.learnedWords.title, "Learned Words")
        expect(RememberedAppsCopy.summary(count: 0), "None")
        expect(RememberedAppsCopy.summary(count: 1), "1 app")
        expect(RememberedAppsCopy.summary(count: 3), "3 apps")
        expect(LearnedWordsCopy.count(1), "1 word learned")
        expect(LearnedWordsCopy.count(12), "12 words learned")
        expect(AbbreviationsCopy.summary(count: 16), "16 shortcuts")
        expect(AbbreviationsCopy.footer(.unreadableFile(line: 2)), "Line 2 of abbreviations.tsv can't be read, so the built-in list is in use. Your next change keeps that file as abbreviations.tsv.bak.")
        expect(InterfaceLanguage.vietnamese.title, "Tiếng Việt")
        expect(InterfaceLanguage.english.title, "English")
        expect(
            LoginItemCopy.footer(status: .enabled, failure: nil, installed: true),
            "Starts Rustkey when you log in, so Vietnamese typing is ready."
        )
        expect(AboutInfo.summary, "Vietnamese Telex and VNI input for macOS")
        expect(AboutInfo.versionLine(["CFBundleShortVersionString": "1.0", "CFBundleVersion": "3"]), "Version 1.0 (3)")
        expect(UpdateStatus.upToDate("1.0").message, "Rustkey 1.0 is the latest version.")
        expect(UpdateStatus.available("1.1").downloadLabel, "Download Rustkey 1.1")
        expect(PermissionNotice.accessibilityMissing.title, "Rustkey needs Accessibility access")
        expect(SecureInputNotice.forSecureInput(true)?.title, "Secure Input is on")
        expect(
            ShortcutHint.title(for: ShortcutSettings(custom: true, globe: true)),
            "Option+Z or Globe (fn) switches the language"
        )
        expect(AppState.statusAccessibilityLabel(for: .vietnamese), "Rustkey: Vietnamese")
        expect(MenuBarCopy.showBadge, "Show the language badge")
    }
}
