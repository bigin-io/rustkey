import AppKit
import Combine

enum StatusMark {
    static let height: CGFloat = 16

    enum Badge: String, CaseIterable {
        case english = "en"
        case vietnamese = "vi"

        init(mode: InputMode) {
            switch mode {
            case .english: self = .english
            case .vietnamese: self = .vietnamese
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
        image.size = NSSize(width: height * image.size.width / image.size.height, height: height)
        return image
    }

    enum Content {
        case image(NSImage)
        case title(String)
    }

    static func content(
        for mode: InputMode,
        badges: [Badge: NSImage],
        showBadge: Bool
    ) -> Content {
        guard showBadge, let badge = badges[Badge(mode: mode)] else {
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
        state.$mode.combineLatest(state.$showMark)
            .map { mode, showBadge in
                (mode, content(for: mode, badges: badges, showBadge: showBadge))
            }
            .eraseToAnyPublisher()
    }

    static func title(for mode: InputMode) -> String {
        AppState.statusTitle(for: mode)
    }
}
