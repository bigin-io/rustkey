import AppKit
import ApplicationServices
import Carbon
import CoreGraphics
import Foundation

final class EventTapManager {
    private struct AppIdentity: Equatable {
        let bundleID: String?
        let pid: pid_t
    }

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var watchdog: TapWatchdog?
    private let processor = KeyProcessor()
    private var globe = GlobeShortcut()
    private var modifierTap = ModifierTap()
    /// Command, Shift, Option and Control, left and right.
    private static let shortcutModifierKeycodes: Set<UInt16> = [54, 55, 56, 58, 59, 60, 61, 62]
    private var frontmost = AppIdentity(bundleID: nil, pid: 0)
    private var lastKeyApp: AppIdentity?
    private var observer: NSObjectProtocol?
    private var sessionObservers: [NSObjectProtocol] = []

    var onAppChange: ((String?) -> Void)?
    var onModeToggle: (() -> Void)?
    var onEscapeWord: ((String) -> Void)?
    var shortcuts: () -> ShortcutSettings = { ShortcutSettings(custom: true, globe: true) }
    var recordingShortcut: () -> Bool = { false }

    func start() -> Bool {
        observeFrontmost()
        observeSessions()
        processor.onEscape = { [weak self] word in
            self?.onEscapeWord?(word)
        }
        let watchdog = TapWatchdog(
            isTrusted: { AXIsProcessTrusted() },
            hasTap: { [weak self] in self?.tap != nil },
            isEnabled: { [weak self] in
                guard let tap = self?.tap else {
                    return false
                }
                return CGEvent.tapIsEnabled(tap: tap)
            },
            reEnable: { [weak self] in
                guard let tap = self?.tap else {
                    return
                }
                CGEvent.tapEnable(tap: tap, enable: true)
            },
            tearDown: { [weak self] in self?.tearDownTap() },
            rebuild: { [weak self] in _ = self?.installTap() },
            resetBuffer: { [weak self] in
                self?.processor.reset()
                self?.globe.reset()
                self?.modifierTap.reset()
            }
        )
        self.watchdog = watchdog
        guard TapWatchdog.startOutcome(trusted: AXIsProcessTrusted(), install: installTap) != .failed else {
            return false
        }
        watchdog.start()
        return true
    }

    private func installTap() -> Bool {
        // The tapDisabledBy* events reach the callback regardless of this mask;
        // `handle` re-enables the tap when it sees them.
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: EventTapInput.mask,
            callback: EventTapManager.callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }
        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    private func tearDownTap() {
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap {
            CFMachPortInvalidate(tap)
        }
        source = nil
        tap = nil
    }

    deinit {
        watchdog?.stop()
        if let observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        for observer in sessionObservers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }

    // Caches the frontmost app so the key callback does no workspace lookup, and
    // so a mouse-driven app switch is noticed on the next key.
    private func observeFrontmost() {
        setFrontmost(NSWorkspace.shared.frontmostApplication)
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            self?.setFrontmost(app)
        }
    }

    private func observeSessions() {
        let center = NSWorkspace.shared.notificationCenter
        sessionObservers = [
            center.addObserver(
                forName: NSWorkspace.sessionDidResignActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.watchdog?.sessionResigned()
            },
            center.addObserver(
                forName: NSWorkspace.sessionDidBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.watchdog?.sessionBecameActive()
            },
        ]
    }

    private func setFrontmost(_ app: NSRunningApplication?) {
        frontmost = AppIdentity(
            bundleID: app?.bundleIdentifier,
            pid: app?.processIdentifier ?? 0
        )
        onAppChange?(frontmost.bundleID)
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            // Re-enabling without the permission is what can hang system input;
            // the watchdog tears the tap down on its next tick.
            if AXIsProcessTrusted(), let tap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            processor.reset()
            globe.reset()
            modifierTap.reset()
            return Unmanaged.passUnretained(event)
        }

        if EventTapInput.interruptsGlobe(type) {
            globe.keyDown()
            modifierTap.interrupt()
            return Unmanaged.passUnretained(event)
        }

        // Our own injected keystrokes must never be processed again.
        if event.getIntegerValueField(.eventSourceUserData) == TextInjector.marker {
            return Unmanaged.passUnretained(event)
        }

        // Modifier events always pass through: fn and the tap's modifiers must
        // reach the system and the app.
        if type == .flagsChanged {
            let keycode = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
            if !Self.shortcutModifierKeycodes.contains(keycode) {
                // fn or Caps Lock in the middle of a hold makes it a chord.
                modifierTap.interrupt()
            }
            let settings = shortcuts()
            let recording = recordingShortcut()
            let secure = IsSecureEventInputEnabled()
            let now = DispatchTime.now().uptimeNanoseconds
            let globeTapped = globe.flagsChanged(
                keycode: keycode,
                flags: event.flags,
                enabled: settings.globe && !recording,
                secure: secure,
                timestamp: now
            )
            let modifiersTapped = modifierTap.flagsChanged(
                flags: event.flags,
                shortcut: settings.shortcut,
                enabled: settings.custom,
                secure: secure,
                timestamp: now,
                recording: recording
            )
            if globeTapped || modifiersTapped {
                processor.reset()
                onModeToggle?()
            }
            return Unmanaged.passUnretained(event)
        }

        if type == .keyDown {
            globe.keyDown()
            modifierTap.interrupt()
            let keycode = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
            let secure = IsSecureEventInputEnabled()
            let settings = shortcuts()
            switch ModeShortcut.action(
                keycode: keycode,
                flags: event.flags,
                secure: secure,
                autorepeat: event.getIntegerValueField(.keyboardEventAutorepeat),
                enabled: settings.custom,
                shortcut: settings.shortcut,
                recording: recordingShortcut()
            ) {
            case .toggle:
                processor.reset()
                onModeToggle?()
                return nil
            case .consume:
                return nil
            case .recordShortcut:
                // A transformed word would turn Escape into an undo (and teach the
                // word) instead of cancelling the recording.
                processor.reset()
                return Unmanaged.passUnretained(event)
            case .passThrough:
                break
            }
            let app = frontmost
            if app != lastKeyApp {
                // A word typed in another app must not be replaced here.
                lastKeyApp = app
                processor.reset()
            }
            if processor.process(
                keycode: keycode,
                flags: event.flags.rawValue,
                secure: secure,
                bundleID: app.bundleID,
                pid: app.pid
            ) {
                return nil
            }
        }
        return Unmanaged.passUnretained(event)
    }

    private static let callback: CGEventTapCallBack = { _, type, event, userInfo in
        guard let userInfo else {
            return Unmanaged.passUnretained(event)
        }
        let manager = Unmanaged<EventTapManager>.fromOpaque(userInfo).takeUnretainedValue()
        return manager.handle(type: type, event: event)
    }
}
