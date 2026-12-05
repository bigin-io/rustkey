import CoreGraphics
import Foundation

/// The language switch the user chose: a chord (modifiers and one key) or a tap of modifiers alone.
struct SwitchShortcut: Equatable, CustomStringConvertible {
    struct Modifiers: OptionSet, Hashable {
        let rawValue: Int
        static let control = Modifiers(rawValue: 1 << 0)
        static let option = Modifiers(rawValue: 1 << 1)
        static let shift = Modifiers(rawValue: 1 << 2)
        static let command = Modifiers(rawValue: 1 << 3)
        static let all: Modifiers = [.control, .option, .shift, .command]

        init(rawValue: Int) {
            self.rawValue = rawValue
        }

        /// Only the four modifiers a shortcut can use: Caps Lock, fn and the rest don't count.
        init(flags: CGEventFlags) {
            var modifiers: Modifiers = []
            if flags.contains(.maskControl) { modifiers.insert(.control) }
            if flags.contains(.maskAlternate) { modifiers.insert(.option) }
            if flags.contains(.maskShift) { modifiers.insert(.shift) }
            if flags.contains(.maskCommand) { modifiers.insert(.command) }
            self = modifiers
        }

        var count: Int {
            rawValue.nonzeroBitCount
        }

        /// In the macOS order: Control, Option, Shift, Command.
        var names: [String] {
            [(Modifiers.control, "Control"), (.option, "Option"), (.shift, "Shift"), (.command, "Command")]
                .filter { contains($0.0) }
                .map(\.1)
        }
    }

    enum Problem: Equatable {
        /// A chord without Control, Option or Command is typing.
        case needsModifier
        /// Command and one key is an app's menu shortcut.
        case commandAlone
        /// One modifier tapped alone happens by accident.
        case needsTwoModifiers
        /// Control+Option is VoiceOver's key: taking it would break VoiceOver's commands.
        case voiceOverKeys
    }

    /// nil for a modifier tap.
    let keycode: UInt16?
    let modifiers: Modifiers

    static let optionZ = SwitchShortcut(keycode: 6, modifiers: .option)

    init(keycode: UInt16?, modifiers: Modifiers) {
        self.keycode = keycode
        self.modifiers = modifiers
    }

    var problem: Problem? {
        if modifiers == [.control, .option] {
            return .voiceOverKeys
        }
        guard keycode != nil else {
            return modifiers.count < 2 ? .needsTwoModifiers : nil
        }
        if modifiers.isDisjoint(with: [.control, .option, .command]) {
            return .needsModifier
        }
        if modifiers == .command {
            return .commandAlone
        }
        return nil
    }

    func matches(keycode: UInt16, flags: CGEventFlags) -> Bool {
        self.keycode == keycode && Modifiers(flags: flags) == modifiers
    }

    /// "Control+Shift+Z": `key` gives the character the layout prints on a keycode.
    func name(key: (UInt16) -> String? = SwitchShortcut.usKey) -> String {
        var parts = modifiers.names
        if let keycode {
            parts.append(Self.keyName(keycode, key: key))
        }
        return parts.joined(separator: "+")
    }

    var description: String {
        name()
    }

    private static let namedKeys: [UInt16: String] = [
        36: "Return", 48: "Tab", 49: "Space", 51: "Delete", 53: "Escape", 76: "Enter", 117: "Forward Delete",
        115: "Home", 119: "End", 116: "Page Up", 121: "Page Down",
        123: "Left", 124: "Right", 125: "Down", 126: "Up",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8",
        101: "F9", 109: "F10", 103: "F11", 111: "F12", 105: "F13", 107: "F14", 113: "F15",
    ]

    private static func keyName(_ keycode: UInt16, key: (UInt16) -> String?) -> String {
        if let named = namedKeys[keycode] {
            return named
        }
        if let printed = key(keycode)?.trimmingCharacters(in: .whitespacesAndNewlines), !printed.isEmpty,
           printed.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) }) {
            return printed.uppercased()
        }
        return "Key \(keycode)"
    }

    /// The US layout's letters and digits, for when the current layout isn't known.
    static func usKey(_ keycode: UInt16) -> String? {
        let keys: [UInt16: String] = [
            0: "a", 1: "s", 2: "d", 3: "f", 4: "h", 5: "g", 6: "z", 7: "x", 8: "c", 9: "v", 11: "b",
            12: "q", 13: "w", 14: "e", 15: "r", 16: "y", 17: "t", 18: "1", 19: "2", 20: "3", 21: "4",
            22: "6", 23: "5", 24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0", 30: "]", 31: "o",
            32: "u", 33: "[", 34: "i", 35: "p", 37: "l", 38: "j", 39: "'", 40: "k", 41: ";", 42: "\\",
            43: ",", 44: "/", 45: "n", 46: "m", 47: ".", 50: "`",
        ]
        return keys[keycode]
    }

    /// Stored as the keycode (−1 for a modifier tap) and the modifiers' raw value.
    var storedKeycode: Int {
        keycode.map(Int.init) ?? -1
    }

    var storedModifiers: Int {
        modifiers.rawValue
    }

    /// nil for anything a recorder would refuse, so a damaged setting falls back to the default.
    init?(storedKeycode: Int, storedModifiers: Int) {
        guard storedKeycode >= -1, storedKeycode <= Int(UInt16.max),
              storedModifiers & ~Modifiers.all.rawValue == 0 else {
            return nil
        }
        self.init(
            keycode: storedKeycode == -1 ? nil : UInt16(storedKeycode),
            modifiers: Modifiers(rawValue: storedModifiers)
        )
        if problem != nil {
            return nil
        }
    }
}

enum ModeShortcut {
    enum Action: Equatable {
        case passThrough
        case consume
        case toggle
        /// Settings is recording a shortcut: the key goes to it untouched, never to the engine.
        case recordShortcut
    }

    // The global language switch (prd.md § 6.1), Option+Z unless the user chose another chord.
    static func action(
        keycode: UInt16,
        flags: CGEventFlags,
        secure: Bool,
        autorepeat: Int64,
        enabled: Bool = true,
        shortcut: SwitchShortcut = .optionZ,
        recording: Bool = false
    ) -> Action {
        if recording {
            return .recordShortcut
        }
        guard enabled, shortcut.matches(keycode: keycode, flags: flags), !secure else {
            return .passThrough
        }
        return toggles(autorepeat: autorepeat) ? .toggle : .consume
    }

    static func toggles(autorepeat: Int64) -> Bool {
        autorepeat == 0
    }
}

/// A modifier-tap shortcut such as Control+Shift: exactly its modifiers pressed and all
/// released quickly, with no key, click or other modifier in between. Its events always pass.
struct ModifierTap {
    static let maxTapNanoseconds: UInt64 = 500_000_000

    private var holding = false
    private var armed = false
    private var interrupted = false
    private var armedAt: UInt64 = 0

    mutating func flagsChanged(
        flags: CGEventFlags,
        shortcut: SwitchShortcut,
        enabled: Bool,
        secure: Bool,
        timestamp: UInt64,
        recording: Bool = false
    ) -> Bool {
        let held = SwitchShortcut.Modifiers(flags: flags)
        guard shortcut.keycode == nil else {
            reset()
            return false
        }
        if held.isEmpty {
            let quick = timestamp >= armedAt && timestamp - armedAt <= Self.maxTapNanoseconds
            let completed = armed && !interrupted && quick
            reset()
            return completed && enabled && !secure && !recording
        }
        holding = true
        if !held.isSubset(of: shortcut.modifiers) {
            interrupted = true
        } else if held == shortcut.modifiers, !armed {
            armed = true
            armedAt = timestamp
            // Secure Input hides the keys of a chord, so a hold under it can't be proven lone.
            interrupted = interrupted || secure
        }
        return false
    }

    /// A key, a click or a media key while modifiers are held makes the hold a chord.
    mutating func interrupt() {
        if holding {
            interrupted = true
        }
    }

    mutating func reset() {
        holding = false
        armed = false
        interrupted = false
        armedAt = 0
    }
}

/// Turns the keys pressed while Settings records a shortcut into one.
struct ShortcutRecorder {
    enum Outcome: Equatable {
        case waiting
        case recorded(SwitchShortcut)
        case refused(SwitchShortcut.Problem)
        case cancelled
    }

    private var held: SwitchShortcut.Modifiers = []
    private var peak: SwitchShortcut.Modifiers = []
    private var keyPressed = false

    mutating func keyDown(keycode: UInt16, flags: CGEventFlags) -> Outcome {
        // Only a key pressed while modifiers are held makes their release a chord, not a tap.
        if !held.isEmpty {
            keyPressed = true
        }
        if keycode == 53 {
            return .cancelled
        }
        let shortcut = SwitchShortcut(keycode: keycode, modifiers: SwitchShortcut.Modifiers(flags: flags))
        if let problem = shortcut.problem {
            return .refused(problem)
        }
        return .recorded(shortcut)
    }

    mutating func flagsChanged(flags: CGEventFlags) -> Outcome {
        held = SwitchShortcut.Modifiers(flags: flags)
        // The most modifiers held at once: a tap fires only when its whole set is held together.
        if held.count > peak.count {
            peak = held
        }
        guard held.isEmpty else {
            return .waiting
        }
        defer {
            peak = []
            keyPressed = false
        }
        guard !keyPressed, !peak.isEmpty else {
            return .waiting
        }
        let shortcut = SwitchShortcut(keycode: nil, modifiers: peak)
        if let problem = shortcut.problem {
            return .refused(problem)
        }
        return .recorded(shortcut)
    }
}

// A lone Globe (fn) tap: pressed and released quickly with nothing in between,
// so the fn chords (Home/End on the arrows, the F-keys, fn+click) never toggle.
struct GlobeShortcut {
    static let keycode: UInt16 = 63
    static let maxTapNanoseconds: UInt64 = 500_000_000
    private static let otherModifiers: CGEventFlags = [
        .maskShift, .maskControl, .maskAlternate, .maskCommand,
    ]

    private var down = false
    private var interrupted = false
    private var pressedAt: UInt64 = 0

    // True when this flags change completes a lone Globe tap that should toggle.
    mutating func flagsChanged(
        keycode: UInt16,
        flags: CGEventFlags,
        enabled: Bool,
        secure: Bool,
        timestamp: UInt64 = 0
    ) -> Bool {
        guard keycode == Self.keycode else {
            if down {
                interrupted = true
            }
            return false
        }
        if flags.contains(.maskSecondaryFn) {
            down = true
            pressedAt = timestamp
            // Secure Input hides the keys of a chord, so a hold that starts
            // under it can never be proven lone.
            interrupted = secure || !flags.isDisjoint(with: Self.otherModifiers)
            return false
        }
        let quick = timestamp >= pressedAt && timestamp - pressedAt <= Self.maxTapNanoseconds
        let completed = down && !interrupted && quick && flags.isDisjoint(with: Self.otherModifiers)
        reset()
        return completed && enabled && !secure
    }

    // Any other input (a key, a click, a media key) while Globe is held makes the hold a chord.
    mutating func keyDown() {
        if down {
            interrupted = true
        }
    }

    mutating func reset() {
        down = false
        interrupted = false
        pressedAt = 0
    }
}

// Beside GlobeShortcut, not in Input/, so the chord tests compile without a live tap.
enum EventTapInput {
    // 14 is NX_SYSDEFINED: brightness, volume and Touch Bar keys, which an fn
    // chord can send instead of a keyDown. CGEventType has no case for it.
    static let systemDefined = CGEventType(rawValue: 14)!

    static let globeInterruptingTypes: [CGEventType] = [
        systemDefined, .leftMouseDown, .rightMouseDown, .otherMouseDown,
    ]

    static let mask: CGEventMask = ([CGEventType.keyDown, .flagsChanged] + globeInterruptingTypes)
        .reduce(0) { $0 | (1 << $1.rawValue) }

    static func interruptsGlobe(_ type: CGEventType) -> Bool {
        globeInterruptingTypes.contains(type)
    }
}
