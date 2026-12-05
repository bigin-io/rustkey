import AppKit

@main
struct MenuIconTests {
    static func main() {
        var failures = 0
        failures += badgeFailures()
        failures += badgeFileFailures()
        failures += titleFailures()
        failures += settingFailures()
        failures += contentFailures()
        failures += observationFailures()
        if failures > 0 {
            exit(1)
        }
        print("menu icon tests: all cases pass")
    }

    static func check(_ ok: Bool, _ message: String) -> Int {
        if ok {
            return 0
        }
        print("FAIL \(message)")
        return 1
    }

    static let badgeFiles: [StatusMark.Badge: String] = [
        .english: "macos/Assets/rustkey-badge-en.svg",
        .vietnamese: "macos/Assets/rustkey-badge-vi.svg",
    ]

    static func loadedBadges() -> [StatusMark.Badge: NSImage] {
        badgeFiles.compactMapValues { StatusMark.load(from: URL(fileURLWithPath: $0)) }
    }

    static func badgeFailures() -> Int {
        var failures = 0
        for (badge, path) in badgeFiles {
            guard let image = StatusMark.load(from: URL(fileURLWithPath: path)) else {
                failures += check(false, "the \(badge) badge did not load")
                continue
            }
            failures += check(image.isTemplate, "the \(badge) badge is not a template")
            failures += check(
                image.size.height == 16 && abs(image.size.width - 16 * 1233.839 / 400) < 0.01,
                "the \(badge) badge is \(image.size)"
            )
        }
        failures += check(
            StatusMark.Badge.allCases.map(\.resource) == ["StatusBadge-en", "StatusBadge-vi"],
            "the badges' bundle names are \(StatusMark.Badge.allCases.map(\.resource))"
        )
        failures += check(
            StatusMark.load(from: URL(fileURLWithPath: "macos/Assets/missing.svg")) == nil,
            "a missing file loaded"
        )
        return failures
    }

    static func count(_ needle: String, in text: String) -> Int {
        text.components(separatedBy: needle).count - 1
    }

    // A template is tinted by alpha alone: a white letter would vanish into the box.
    static func badgeFileFailures() -> Int {
        var failures = 0
        for (badge, path) in badgeFiles {
            guard let text = try? String(contentsOfFile: path, encoding: .utf8) else {
                failures += check(false, "the \(badge) badge file is missing")
                continue
            }
            failures += check(!text.contains("opacity"), "the \(badge) badge is not solid")
            let paths = count("<path ", in: text)
            failures += check(paths == 2, "the \(badge) badge has \(paths) paths")
            failures += check(
                count("fill-rule=\"evenodd\"", in: text) == paths,
                "the \(badge) badge's letters are not holes"
            )
            failures += check(
                count("fill=\"#000000\"", in: text) == paths && !text.uppercased().contains("#FFFFFF"),
                "the \(badge) badge is not all black"
            )
        }
        return failures
    }

    static func titleFailures() -> Int {
        var failures = 0
        failures += check(StatusMark.title(for: .vietnamese) == "VI", "the Vietnamese title")
        failures += check(StatusMark.title(for: .english) == "EN", "the English title")
        failures += check(
            AppState.statusAccessibilityLabel(for: .english) == "Rustkey: English"
                && AppState.statusAccessibilityLabel(for: .vietnamese) == "Rustkey: Vietnamese",
            "the accessibility label lost the language"
        )
        return failures
    }

    static func freshSuite() -> String {
        "dev.rustkey.badge-tests.\(UUID().uuidString)"
    }

    static func settingFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let suite = freshSuite()
        let corruptSuite = freshSuite()
        defer {
            UserDefaults().removePersistentDomain(forName: suite)
            UserDefaults().removePersistentDomain(forName: corruptSuite)
        }
        // Each launch opens the suite anew, as the app does at start-up.
        let first = AppState(defaults: UserDefaults(suiteName: suite)!)
        failures += check(first.showMark, "the badge is hidden on a fresh install")
        first.setShowMark(false)
        let second = AppState(defaults: UserDefaults(suiteName: suite)!)
        failures += check(!second.showMark, "hiding the badge was not remembered")
        second.setShowMark(true)
        failures += check(
            AppState(defaults: UserDefaults(suiteName: suite)!).showMark,
            "showing the badge again was not remembered"
        )
        let corrupt = UserDefaults(suiteName: corruptSuite)!
        corrupt.set("bogus", forKey: "rustkey.showMark")
        failures += check(AppState(defaults: corrupt).showMark, "a corrupt value did not fall back to the badge")
        return failures
    }

    static func contentFailures() -> Int {
        var failures = 0
        let badges = loadedBadges()
        for (mode, badge) in [(InputMode.english, StatusMark.Badge.english), (.vietnamese, .vietnamese)] {
            switch StatusMark.content(for: mode, badges: badges, showBadge: true) {
            case .image(let image):
                failures += check(image === badges[badge], "\(mode) does not show the \(badge) badge")
            case .title(let title):
                failures += check(false, "the badge is on but \(mode) shows \(title)")
            }
        }
        if case .title("EN") = StatusMark.content(for: .english, badges: badges, showBadge: false) {
        } else {
            failures += check(false, "the badge is off but the item is not the text EN")
        }
        var missing = badges
        missing[.vietnamese] = nil
        if case .title("VI") = StatusMark.content(for: .vietnamese, badges: missing, showBadge: true) {
        } else {
            failures += check(false, "a missing badge is not the text VI")
        }
        return failures
    }

    static func observationFailures() -> Int {
        vietkey_init(0)
        var failures = 0
        let suite = freshSuite()
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        let state = AppState(defaults: UserDefaults(suiteName: suite)!)
        let badges = loadedBadges()
        var last: (InputMode, StatusMark.Content)?
        let observer = StatusMark.contents(of: state, badges: badges).sink { last = $0 }
        defer { observer.cancel() }

        func shows(_ badge: StatusMark.Badge) -> Bool {
            if case .image(let image) = last?.1 { return image === badges[badge] }
            return false
        }

        state.setMode(.vietnamese)
        failures += check(shows(.vietnamese) && last?.0 == .vietnamese, "switching to Vietnamese did not show the VI badge")
        state.setMode(.english)
        failures += check(shows(.english) && last?.0 == .english, "switching to English did not show the EN badge")
        state.setShowMark(false)
        if case .title("EN") = last?.1 {
        } else {
            failures += check(false, "turning the badge off did not show the text EN")
        }
        return failures
    }
}
