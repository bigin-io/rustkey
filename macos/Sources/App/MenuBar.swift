import AppKit
import ApplicationServices
import Carbon
import Combine

final class MenuBar: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let state: AppState
    private let openSettings: () -> Void
    private var modeObserver: AnyCancellable?
    private var mark: NSImage?

    init(state: AppState, openSettings: @escaping () -> Void) {
        self.state = state
        self.openSettings = openSettings
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        mark = Bundle.main.url(forResource: "StatusMark", withExtension: "svg").flatMap(StatusMark.load)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        // @Published emits before the property is set, so the item is built
        // from the emitted values, not from `state.mode` or `state.showMark`.
        modeObserver = state.$mode.combineLatest(state.$showMark).sink { [weak self] mode, showMark in
            self?.apply(mode, showMark: showMark)
        }
    }

    private func apply(_ mode: InputMode, showMark: Bool) {
        switch StatusMark.content(for: mode, mark: mark, showMark: showMark) {
        case .image(let image):
            statusItem.button?.title = ""
            statusItem.button?.image = image
        case .title(let title):
            statusItem.button?.image = nil
            statusItem.button?.title = title
        }
        statusItem.button?.setAccessibilityLabel(AppState.statusAccessibilityLabel(for: mode))
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if let notice = PermissionNotice.forTrust(AXIsProcessTrusted()) {
            let title = NSMenuItem(title: notice.title, action: nil, keyEquivalent: "")
            title.isEnabled = false
            menu.addItem(title)
            for line in PermissionNotice.menuHints {
                let hint = NSMenuItem(title: line, action: nil, keyEquivalent: "")
                hint.isEnabled = false
                menu.addItem(hint)
            }
            let open = NSMenuItem(
                title: PermissionNotice.openSettingsTitle,
                action: #selector(openAccessibilitySettings),
                keyEquivalent: ""
            )
            open.target = self
            menu.addItem(open)
            menu.addItem(.separator())
        }

        let vietnamese = NSMenuItem(
            title: NSLocalizedString("Vietnamese (VI)", comment: "Menu item"),
            action: #selector(useVietnamese),
            keyEquivalent: ""
        )
        vietnamese.target = self
        vietnamese.state = state.mode == .vietnamese ? .on : .off
        menu.addItem(vietnamese)

        let english = NSMenuItem(
            title: NSLocalizedString("English (EN)", comment: "Menu item"),
            action: #selector(useEnglish),
            keyEquivalent: ""
        )
        english.target = self
        english.state = state.mode == .english ? .on : .off
        menu.addItem(english)

        if let hint = ShortcutHint.title(for: state.shortcuts, key: state.keyName) {
            let shortcut = NSMenuItem(title: hint, action: nil, keyEquivalent: "")
            shortcut.isEnabled = false
            menu.addItem(shortcut)
        }

        if let notice = SecureInputNotice.forSecureInput(IsSecureEventInputEnabled()) {
            menu.addItem(.separator())
            let lock = NSMenuItem(title: notice.title, action: nil, keyEquivalent: "")
            lock.image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: nil)
            lock.isEnabled = false
            menu.addItem(lock)
            let hint = NSMenuItem(title: notice.hint, action: nil, keyEquivalent: "")
            hint.isEnabled = false
            menu.addItem(hint)
        }

        menu.addItem(.separator())
        let settings = NSMenuItem(
            title: NSLocalizedString("Settings…", comment: "Menu item"),
            action: #selector(openSettingsAction),
            keyEquivalent: ""
        )
        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: NSLocalizedString("Quit Rustkey", comment: "Menu item"), action: #selector(quit), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
    }

    @objc private func useVietnamese() {
        state.setMode(.vietnamese)
    }

    @objc private func useEnglish() {
        state.setMode(.english)
    }

    @objc private func openAccessibilitySettings() {
        NSWorkspace.shared.open(PermissionNotice.accessibilityMissing.settingsURL)
    }

    @objc private func openSettingsAction() {
        openSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
