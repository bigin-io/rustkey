import AppKit
import Combine

enum StatusMark {
    static let size: CGFloat = 16

    enum Badge: String, CaseIterable {
        case english = "en"
        case vietnameseTelex = "vi-telex"
        case vietnameseVNI = "vi-vni"

        init(mode: InputMode, method: InputMethod) {
            switch (mode, method) {
            case (.english, _): self = .english
            case (.vietnamese, .telex): self = .vietnameseTelex
            case (.vietnamese, .vni): self = .vietnameseVNI
            }
        }

        var resource: String { "StatusBadge-\(rawValue)" }
    }

    // A template image, so the menu bar tints the badge for light, dark and
    // the highlighted item; the letters are holes, so they show the bar.
    static func load(from url: URL) -> NSImage? {
        guard let image = NSImage(contentsOf: url), image.size.height > 0 else {
            return nil
        }
        image.isTemplate = true
        image.size = NSSize(width: size, height: size)
        return image
    }

    enum Content {
        case image(NSImage)
        case title(String)
    }

    static func content(
        for mode: InputMode,
        method: InputMethod,
        badges: [Badge: NSImage],
        showBadge: Bool
    ) -> Content {
        guard showBadge, let badge = badges[Badge(mode: mode, method: method)] else {
            return .title(title(for: mode))
        }
        return .image(badge)
    }

    // @Published emits before the property is set, so the content is built
    // from the emitted values, never from the state's properties.
    static func contents(
        of state: AppState,
        badges: [Badge: NSImage]
    ) -> AnyPublisher<(InputMode, Content), Never> {
        state.$mode.combineLatest(state.$inputMethod, state.$showMark)
            .map { mode, method, showBadge in
                (mode, content(for: mode, method: method, badges: badges, showBadge: showBadge))
            }
            .eraseToAnyPublisher()
    }

    static func title(for mode: InputMode) -> String {
        AppState.statusTitle(for: mode)
    }
}
