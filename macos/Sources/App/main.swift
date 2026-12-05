import AppKit
import ApplicationServices

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var tap: EventTapManager?
    private var state: AppState?
    private var menuBar: MenuBar?
    private var settings: SettingsPresenter?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let current = NSRunningApplication.current
        let me = SingleInstance.Copy(pid: current.processIdentifier, launched: current.launchDate, terminated: false)
        let running = NSWorkspace.shared.runningApplications
            .filter {
                SingleInstance.yields(me, to: .init(pid: $0.processIdentifier, launched: $0.launchDate, terminated: $0.isTerminated))
            }
            .map { ($0.bundleIdentifier, $0.processIdentifier) }
        if SingleInstance.other(
            bundleID: Bundle.main.bundleIdentifier,
            ownPID: ProcessInfo.processInfo.processIdentifier,
            running: running
        ) != nil {
            DistributedNotificationCenter.default().postNotificationName(
                SingleInstance.showSettings, object: nil, userInfo: nil, deliverImmediately: true
            )
            NSApp.terminate(nil)
            return
        }

        // The prompt adds Rustkey to the Accessibility list. Without the
        // permission the app waits in the menu bar; the tap's watchdog starts
        // typing once it is on, so no alert of ours competes with the system's.
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)

        let manager = EventTapManager()
        // The engine exists before the persisted mode and tone style are applied.
        vietkey_init(0)
        let state = AppState(
            learnedDirectory: LearnedWords.defaultDirectory(),
            loginItem: .mainApp,
            abbreviationsDirectory: LearnedWords.defaultDirectory()
        )
        self.state = state
        manager.onAppChange = { state.frontmostChanged(bundleID: $0) }
        manager.onModeToggle = { state.toggleMode() }
        manager.onEscapeWord = { state.learn($0) }
        manager.shortcuts = { state.shortcuts }
        manager.recordingShortcut = { state.recordingShortcut }
        // Its own layout reader, so reading names never uses up the tap's layout-change signal.
        let names = CurrentKeyLayout()
        state.keyName = { keycode in
            let ch = names.character(for: keycode, shift: false)
            guard ch != 0, ch != KeyLayout.untranslatable, let scalar = Unicode.Scalar(ch) else {
                return SwitchShortcut.usKey(keycode)
            }
            return String(Character(scalar))
        }
        guard manager.start() else {
            fail(with: .tapFailed)
            return
        }
        tap = manager

        let settings = SettingsPresenter(state: state)
        self.settings = settings
        menuBar = MenuBar(state: state, openSettings: { settings.present() })
        DistributedNotificationCenter.default().addObserver(
            forName: SingleInstance.showSettings, object: nil, queue: .main
        ) { _ in settings.present() }
    }

    // A menu-bar app has no window: opening it again shows Settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settings?.present()
        return false
    }

    // Launched from Finder there is no terminal, so the reason must be shown;
    // the stderr line still reaches a terminal launch.
    private func fail(with notice: PermissionNotice) {
        FileHandle.standardError.write(Data((notice.title + ": " + notice.message + "\n").utf8))
        // An accessory app is never frontmost on its own; the alert must be.
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = notice.title
        alert.informativeText = notice.message
        alert.addButton(withTitle: NSLocalizedString("Open System Settings", comment: "Alert button"))
        // NSAlert binds Escape only to a button titled "Cancel".
        alert.addButton(withTitle: NSLocalizedString("Quit", comment: "Alert button")).keyEquivalent = "\u{1b}"
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(notice.settingsURL)
        }
        NSApp.terminate(nil)
    }
}
