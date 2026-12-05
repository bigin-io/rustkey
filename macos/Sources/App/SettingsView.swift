import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers

enum SettingsTab: CaseIterable {
    case general
    case typing
    case shortcuts
    case learnedWords
    case about

    var title: String {
        switch self {
        case .general: return NSLocalizedString("General", comment: "Settings tab")
        case .typing: return NSLocalizedString("Typing", comment: "Settings tab")
        case .shortcuts: return NSLocalizedString("Shortcuts", comment: "Settings tab")
        case .learnedWords: return NSLocalizedString("Learned Words", comment: "Settings tab")
        case .about: return NSLocalizedString("About", comment: "Settings tab")
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .typing: return "keyboard"
        case .shortcuts: return "command"
        case .learnedWords: return "book"
        case .about: return "info.circle"
        }
    }

    @MainActor
    func pane(state: AppState, updates: UpdateChecker) -> AnyView {
        switch self {
        case .general: return AnyView(GeneralPane(state: state))
        case .typing: return AnyView(TypingPane(state: state))
        case .shortcuts: return AnyView(ShortcutsPane(state: state, recording: ShortcutRecording(state: state)))
        case .learnedWords: return AnyView(LearnedWordsPane(state: state))
        case .about: return AnyView(AboutPane(updates: updates))
        }
    }
}

struct GeneralPane: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section {
                Picker("Default language", selection: Binding(
                    get: { state.defaultMode },
                    set: { state.setDefaultMode($0) }
                )) {
                    Text("Vietnamese").tag(InputMode.vietnamese)
                    Text("English").tag(InputMode.english)
                }
                .pickerStyle(.segmented)
                LabeledContent("Remembered apps") {
                    HStack {
                        Text(RememberedAppsCopy.summary(count: state.rememberedApps.count))
                            .foregroundStyle(.secondary)
                        Button("Edit…") {
                            RememberedAppsSheet.present(state: state)
                        }
                        .disabled(!RememberedAppsCopy.canEdit(count: state.rememberedApps.count))
                        .accessibilityLabel("Edit remembered apps")
                    }
                }
            } footer: {
                Text("Used for apps without a remembered language. Terminals, IDEs and Adobe apps start in English.")
            }
            Section {
                Toggle("Open at login", isOn: Binding(
                    get: { LoginItemCopy.isOn(state.launchAtLogin) },
                    set: { state.setLaunchAtLogin($0) }
                ))
                .disabled(!LoginItemCopy.canToggle(status: state.launchAtLogin, installed: state.loginItemInstalled))
                if state.launchAtLogin == .needsApproval {
                    Button("Open Login Items Settings…") {
                        LoginItem.openSystemSettings()
                    }
                }
            } header: {
                Text("Startup")
            } footer: {
                Text(LoginItemCopy.footer(
                    status: state.launchAtLogin,
                    failure: state.loginItemFailure,
                    installed: state.loginItemInstalled
                ))
            }
            Section("Menu bar") {
                Toggle(MenuBarCopy.showBadge, isOn: Binding(
                    get: { state.showMark },
                    set: { state.setShowMark($0) }
                ))
            }
            // A footer only with the restart row: an empty footer still takes space in a grouped Form.
            if state.interfaceRestartNeeded() {
                Section {
                    languagePicker
                    Button(RestartCopy.button) {
                        Relaunch.restartNow()
                    }
                } header: {
                    Text("Language")
                } footer: {
                    Text(RestartCopy.footer)
                }
            } else {
                Section("Language") {
                    languagePicker
                }
            }
        }
        .settingsPane()
        .onAppear { state.refreshLoginItem() }
    }

    private var languagePicker: some View {
        Picker("Interface language", selection: Binding(
            get: { state.interfaceLanguage },
            set: { state.setInterfaceLanguage($0) }
        )) {
            ForEach(InterfaceLanguage.allCases, id: \.self) { language in
                Text(verbatim: language.title).tag(language)
            }
        }
        .pickerStyle(.menu)
    }
}

enum MenuBarCopy {
    static let showBadge = NSLocalizedString("Show the language badge", comment: "Settings toggle for the menu bar item")
}

enum RestartCopy {
    static let footer = NSLocalizedString("Restart Rustkey to change its language.", comment: "")
    static let button = NSLocalizedString("Restart Now", comment: "Relaunch to change the interface language")
}

enum Relaunch {
    /// A shell that waits for `pid` to exit, then opens the bundle; the path is an argument, never script text.
    static func command(pid: Int32, bundlePath: String, opener: String = "/usr/bin/open") -> (executable: String, arguments: [String]) {
        // The single-instance guard makes a copy started while this one runs quit at once.
        let script = "while /bin/kill -0 \"$1\" 2>/dev/null; do /bin/sleep 0.1; done; exec \"$0\" \"$2\""
        return ("/bin/sh", ["-c", script, opener, String(pid), bundlePath])
    }

    static func restart(pid: Int32, bundlePath: String, run: (String, [String]) throws -> Void, quit: () -> Void) {
        let launch = command(pid: pid, bundlePath: bundlePath)
        do {
            try run(launch.executable, launch.arguments)
        } catch {
            return
        }
        quit()
    }

    static func restartNow() {
        restart(
            pid: ProcessInfo.processInfo.processIdentifier,
            bundlePath: Bundle.main.bundlePath,
            run: { executable, arguments in
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executable)
                process.arguments = arguments
                try process.run()
            },
            quit: { NSApp.terminate(nil) }
        )
    }
}

enum RememberedAppsCopy {
    struct Row {
        let app: RememberedApp
        let title: String
    }

    static func summary(count: Int) -> String {
        switch count {
        case 0: return NSLocalizedString("None", comment: "No remembered apps")
        case 1: return NSLocalizedString("1 app", comment: "")
        default: return String(format: NSLocalizedString("%lld apps", comment: ""), count)
        }
    }

    static func canEdit(count: Int) -> Bool {
        count > 0
    }

    /// Sorted by name; an app that isn't installed shows its bundle ID.
    static func rows(_ apps: [RememberedApp], name: (String) -> String?) -> [Row] {
        apps
            .map { Row(app: $0, title: name($0.bundleID) ?? $0.bundleID) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    fileprivate static func installedName(_ bundleID: String) -> String? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            return nil
        }
        let name = FileManager.default.displayName(atPath: url.path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }
}

/// App names, each looked up once: the lookup reads the disk, and the sheet redraws on every change.
final class AppNames {
    private let lookup: (String) -> String?
    private var cache: [String: String?] = [:]

    init(lookup: @escaping (String) -> String? = RememberedAppsCopy.installedName) {
        self.lookup = lookup
    }

    func name(_ bundleID: String) -> String? {
        if let cached = cache[bundleID] {
            return cached
        }
        let found = lookup(bundleID)
        cache[bundleID] = found
        return found
    }
}

/// Escape closes the sheet as Done does.
private final class SheetWindow: NSWindow {
    var onCancel: (() -> Void)?

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}

struct RememberedAppsSheet: View {
    @ObservedObject var state: AppState
    let names: AppNames
    let done: () -> Void

    // An AppKit sheet: the Command Line Tools build has no SwiftUI macros, so no `@State` flag.
    @MainActor
    static func present(state: AppState) {
        guard let window = settingsWindow(key: NSApp.keyWindow, windows: NSApp.windows) else {
            return
        }
        var sheet: NSWindow?
        sheet = makeWindow(state: state) { [weak window] in
            if let window, let sheet {
                window.endSheet(sheet)
            }
        }
        if let sheet {
            window.beginSheet(sheet)
        }
    }

    @MainActor
    static func makeWindow(state: AppState, done: @escaping () -> Void) -> NSWindow {
        let sheet = SheetWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: true)
        sheet.onCancel = done
        sheet.contentViewController = NSHostingController(rootView: RememberedAppsSheet(state: state, names: AppNames(), done: done))
        return sheet
    }

    /// The Settings window (the one holding the tabs), key or not.
    static func settingsWindow(key: NSWindow?, windows: [NSWindow]) -> NSWindow? {
        if let key, key.contentViewController is NSTabViewController {
            return key
        }
        return windows.first { $0.contentViewController is NSTabViewController }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Remembered apps")
                .font(.headline)
                .padding()
            if state.rememberedApps.isEmpty {
                Text("No app has a remembered language.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(RememberedAppsCopy.rows(state.rememberedApps, name: names.name), id: \.app.bundleID) { row in
                        HStack {
                            Text(row.title)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help(row.app.bundleID)
                            Spacer()
                            Picker("Language for \(row.title)", selection: Binding(
                                get: { row.app.mode },
                                set: { state.setMode($0, forApp: row.app.bundleID) }
                            )) {
                                Text(verbatim: "VI").tag(InputMode.vietnamese)
                                Text(verbatim: "EN").tag(InputMode.english)
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                            .fixedSize()
                            Button("Forget") {
                                state.forgetApp(row.app.bundleID)
                            }
                            .accessibilityLabel("Forget \(row.title)")
                        }
                    }
                }
            }
            Divider()
            HStack {
                Button("Forget All") {
                    state.forgetAllApps()
                }
                .disabled(state.rememberedApps.isEmpty)
                Spacer()
                Button("Done") {
                    done()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(width: SettingsLayout.windowWidth, height: 320)
    }
}

enum LoginItemCopy {
    // A login item the user switched off in System Settings also reads as
    // awaiting approval, so only an enabled item shows as on.
    static func isOn(_ status: LoginItemStatus) -> Bool {
        status == .enabled
    }

    // A copy outside Applications may still turn an existing item off.
    static func canToggle(status: LoginItemStatus, installed: Bool) -> Bool {
        installed || isOn(status)
    }

    static func footer(status: LoginItemStatus, failure: LoginItemRequest?, installed: Bool) -> String {
        switch failure {
        case .add:
            return NSLocalizedString("macOS didn't add Rustkey to Login Items. Try again, or add it in System Settings → General → Login Items.", comment: "")
        case .remove:
            return NSLocalizedString("macOS didn't remove Rustkey from Login Items. Try again, or remove it in System Settings → General → Login Items.", comment: "")
        case nil:
            break
        }
        if !canToggle(status: status, installed: installed) {
            return NSLocalizedString("Move Rustkey to the Applications folder to open it at login.", comment: "")
        }
        if status == .needsApproval {
            return NSLocalizedString("Rustkey is switched off or awaiting approval in System Settings → General → Login Items.", comment: "")
        }
        return NSLocalizedString("Starts Rustkey when you log in, so Vietnamese typing is ready.", comment: "")
    }
}

struct TypingPane: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section("Input method") {
                Picker("Method", selection: Binding(
                    get: { state.inputMethod },
                    set: { state.setInputMethod($0) }
                )) {
                    Text(verbatim: "Telex (aa → â, s → á)").tag(InputMethod.telex)
                    Text(verbatim: "VNI (a6 → â, a1 → á)").tag(InputMethod.vni)
                }
                .pickerStyle(.radioGroup)
                .labelsHidden()
            }
            Section("Tone") {
                Picker("Style", selection: Binding(
                    get: { state.toneStyle },
                    set: { state.setToneStyle($0) }
                )) {
                    Text("Old (hòa)").tag(ToneStyle.old)
                    Text("New (hoà)").tag(ToneStyle.new)
                }
                .pickerStyle(.radioGroup)
                .labelsHidden()
            }
            Section {
                Toggle("Capitalize sentences", isOn: Binding(
                    get: { state.capitalizeSentences },
                    set: { state.setCapitalizeSentences($0) }
                ))
            } header: {
                Text("Capitals")
            } footer: {
                Text("Capitalizes the first letter after . ! or ? and a space, or after Return. Not at the start of a field.")
            }
            Section {
                LabeledContent("Abbreviations") {
                    HStack {
                        Text(AbbreviationsCopy.summary(count: state.abbreviations.count))
                            .foregroundStyle(.secondary)
                        Button("Edit…") {
                            AbbreviationsSheet.present(state: state)
                        }
                        .accessibilityLabel("Edit abbreviations")
                    }
                }
            } footer: {
                Text(AbbreviationsCopy.footer(state.abbreviationProblem))
            }
        }
        .settingsPane()
    }
}

enum AbbreviationsCopy {
    static func summary(count: Int) -> String {
        switch count {
        case 0: return NSLocalizedString("None", comment: "No abbreviations")
        case 1: return NSLocalizedString("1 shortcut", comment: "")
        default: return String(format: NSLocalizedString("%lld shortcuts", comment: ""), count)
        }
    }

    /// The pane shows only the file's lasting problems; the sheet shows the rest.
    static func footer(_ problem: AbbreviationProblem?) -> String {
        switch problem {
        case .some(let lasting) where lasting == .notSaved || isUnreadable(lasting):
            return message(lasting)
        default:
            return NSLocalizedString("A shortcut expands when the word ends: vn → Việt Nam.", comment: "")
        }
    }

    private static func isUnreadable(_ problem: AbbreviationProblem) -> Bool {
        if case .unreadableFile = problem {
            return true
        }
        return false
    }

    static func message(_ problem: AbbreviationProblem) -> String {
        switch problem {
        case .notSaved:
            return NSLocalizedString("Rustkey couldn't save your abbreviations. The previous list is still in use.", comment: "")
        case .unreadableFile(line: 0):
            return NSLocalizedString("Rustkey can't read abbreviations.tsv, so the built-in list is in use. Your next change keeps that file as abbreviations.tsv.bak.", comment: "")
        case let .unreadableFile(line):
            return String(format: NSLocalizedString("Line %lld of abbreviations.tsv can't be read, so the built-in list is in use. Your next change keeps that file as abbreviations.tsv.bak.", comment: ""), line)
        case .invalidImport(line: 0):
            return NSLocalizedString("That file isn't text Rustkey can read. Nothing was imported.", comment: "")
        case let .invalidImport(line):
            return String(format: NSLocalizedString("Line %lld of that file can't be read. Nothing was imported.", comment: ""), line)
        case .invalidEntry:
            return NSLocalizedString("A shortcut is 1–32 letters or digits, and an expansion 1–500 characters.", comment: "")
        }
    }
}

/// The add fields' text: the Command Line Tools build has no SwiftUI macros, so no `@State`.
final class AbbreviationDraft: ObservableObject {
    // A selection that no longer matches the field would show the wrong row as the one Add changes.
    @Published var shortcut = "" {
        didSet {
            if selected != nil, selected != shortcut {
                selected = nil
            }
        }
    }
    @Published var expansion = ""
    @Published var selected: String?

    var canAdd: Bool {
        !shortcut.isEmpty && !expansion.isEmpty
    }

    var isEmpty: Bool {
        shortcut.isEmpty && expansion.isEmpty
    }
}

enum AbbreviationsLayout {
    /// The list's shortcut column and the Shortcut field share it, so they line up.
    static let shortcutWidth: CGFloat = 80
}

struct AbbreviationsSheet: View {
    @ObservedObject var state: AppState
    @ObservedObject var draft: AbbreviationDraft
    let done: () -> Void

    @MainActor
    static func present(state: AppState) {
        guard let window = RememberedAppsSheet.settingsWindow(key: NSApp.keyWindow, windows: NSApp.windows) else {
            return
        }
        var sheet: NSWindow?
        sheet = makeWindow(state: state) { [weak window] in
            if let window, let sheet {
                window.endSheet(sheet)
            }
        }
        if let sheet {
            window.beginSheet(sheet)
        }
    }

    @MainActor
    static func makeWindow(state: AppState, done: @escaping () -> Void) -> NSWindow {
        let sheet = SheetWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: true)
        let close = {
            state.clearAbbreviationNotice()
            done()
        }
        sheet.onCancel = close
        sheet.contentViewController = NSHostingController(
            rootView: AbbreviationsSheet(state: state, draft: AbbreviationDraft(), done: close)
        )
        return sheet
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Abbreviations")
                .font(.headline)
                .padding()
            if state.abbreviations.isEmpty {
                Text("No abbreviations.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Picking a row fills the fields, so Add changes its expansion.
                List(selection: Binding(
                    get: { draft.selected },
                    set: { shortcut in
                        draft.selected = shortcut
                        if let entry = state.abbreviations.first(where: { $0.shortcut == shortcut }) {
                            draft.shortcut = entry.shortcut
                            draft.expansion = entry.expansion
                        }
                    }
                )) {
                    ForEach(state.abbreviations, id: \.shortcut) { entry in
                        HStack {
                            Text(verbatim: entry.shortcut)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help(entry.shortcut)
                                .frame(width: AbbreviationsLayout.shortcutWidth, alignment: .leading)
                            Text(verbatim: entry.expansion)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .help(entry.expansion)
                            Spacer()
                            Button("Remove") {
                                state.removeAbbreviation(entry.shortcut)
                            }
                            .accessibilityLabel("Remove \(entry.shortcut)")
                        }
                        .tag(entry.shortcut)
                    }
                }
            }
            Divider()
            VStack(alignment: .leading) {
                HStack {
                    TextField("Shortcut", text: $draft.shortcut)
                        .frame(width: AbbreviationsLayout.shortcutWidth)
                        .onSubmit(add)
                    TextField("Expansion", text: $draft.expansion)
                        .onSubmit(add)
                    // Return adds a complete entry, does nothing for a half-typed one, and is Done when both fields are empty.
                    Button("Add", action: add)
                        .disabled(!draft.canAdd)
                        .keyboardShortcut(draft.canAdd ? .defaultAction : nil)
                }
                if let problem = state.abbreviationProblem {
                    Text(AbbreviationsCopy.message(problem))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding()
            Divider()
            HStack {
                Menu {
                    Button("Import…") { importFile() }
                    Button("Export…") { exportFile() }
                    Divider()
                    Button("Restore Defaults") { confirmRestore() }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .accessibilityLabel("More")
                Spacer()
                Button("Done") { done() }
                    .keyboardShortcut(draft.isEmpty ? .defaultAction : nil)
            }
            .padding()
        }
        .frame(width: SettingsLayout.windowWidth, height: 440)
    }

    private func add() {
        guard draft.canAdd else {
            return
        }
        if state.addAbbreviation(shortcut: draft.shortcut, expansion: draft.expansion) {
            draft.shortcut = ""
            draft.expansion = ""
            draft.selected = nil
        }
    }

    private func importFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.tabSeparatedText, .plainText]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        state.importAbbreviations(contentsOf: url)
    }

    private func exportFile() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.tabSeparatedText]
        panel.nameFieldStringValue = "abbreviations.tsv"
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        do {
            try Data(state.exportAbbreviations().utf8).write(to: url, options: .atomic)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    private func confirmRestore() {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = NSLocalizedString("Restore the built-in abbreviations?", comment: "")
        alert.informativeText = NSLocalizedString("Your own shortcuts and changes are removed.", comment: "")
        alert.addButton(withTitle: NSLocalizedString("Restore Defaults", comment: "Confirm button"))
            .hasDestructiveAction = true
        alert.addButton(withTitle: NSLocalizedString("Cancel", comment: ""))
        if alert.runModal() == .alertFirstButtonReturn {
            state.restoreDefaultAbbreviations()
        }
    }
}

struct ShortcutsPane: View {
    @ObservedObject var state: AppState
    @ObservedObject var recording: ShortcutRecording

    var body: some View {
        Form {
            Section {
                if recording.active {
                    HStack {
                        Text(ShortcutCopy.prompt(recording.problem))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Cancel") { recording.stop() }
                            .accessibilityLabel("Cancel recording the shortcut")
                            .accessibilityHint("Escape cancels too.")
                    }
                } else {
                    // The button beside the switch, not in its label, so each is its own control.
                    HStack {
                        Text(verbatim: shortcutName)
                        Spacer()
                        Button("Change…") { recording.start() }
                            .accessibilityLabel("Change the shortcut")
                        Toggle(isOn: Binding(
                            get: { state.shortcuts.custom },
                            set: {
                                var shortcuts = state.shortcuts
                                shortcuts.custom = $0
                                state.setShortcuts(shortcuts)
                            }
                        )) {
                            Text(verbatim: shortcutName)
                        }
                        .labelsHidden()
                    }
                }
                Toggle("Globe (fn) key", isOn: Binding(
                    get: { state.shortcuts.globe },
                    set: {
                        var shortcuts = state.shortcuts
                        shortcuts.globe = $0
                        state.setShortcuts(shortcuts)
                    }
                ))
            } header: {
                Text("Switch language with")
            } footer: {
                Text(ShortcutHint.globeNote)
            }
        }
        // Another tab or a closed window ends recording; the window stays key across tabs.
        .onDisappear { recording.stop() }
        .settingsPane()
    }

    private var shortcutName: String {
        state.shortcuts.shortcut.name(key: state.keyName)
    }
}

enum ShortcutCopy {
    static func prompt(_ problem: SwitchShortcut.Problem?) -> String {
        switch problem {
        case nil:
            return NSLocalizedString("Type a shortcut…", comment: "Recording the language-switch shortcut")
        case .needsModifier:
            return NSLocalizedString("Add Control, Option or Command", comment: "A refused shortcut")
        case .commandAlone:
            return NSLocalizedString("Add another modifier to Command", comment: "A refused shortcut")
        case .needsTwoModifiers:
            return NSLocalizedString("Tap two modifiers, like Control+Shift", comment: "A refused shortcut")
        case .voiceOverKeys:
            return NSLocalizedString("Control+Option is VoiceOver's key", comment: "A refused shortcut")
        }
    }
}

/// Records the language-switch shortcut from the keys pressed while Settings is key.
final class ShortcutRecording: ObservableObject {
    @Published private(set) var active = false
    @Published private(set) var problem: SwitchShortcut.Problem?
    private let state: AppState
    private var recorder = ShortcutRecorder()
    private var monitor: Any?
    private var resignObserver: NSObjectProtocol?

    init(state: AppState) {
        self.state = state
    }

    // A monitor left behind would take every key in the app and keep the switch paused.
    deinit {
        stop()
    }

    func start() {
        stop()
        recorder = ShortcutRecorder()
        active = true
        state.setRecordingShortcut(true)
        Self.announce(ShortcutCopy.prompt(nil))
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            self?.handle(event)
            // Modifier changes still reach the window; keys are taken.
            return event.type == .flagsChanged ? event : nil
        }
        // Leaving the window, or closing it, ends recording.
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.stop() }
    }

    func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        if let resignObserver {
            NotificationCenter.default.removeObserver(resignObserver)
        }
        resignObserver = nil
        problem = nil
        if active {
            active = false
            state.setRecordingShortcut(false)
        }
    }

    /// The row swaps without moving focus, so VoiceOver is told what it now says.
    private static func announce(_ text: String) {
        NSAccessibility.post(
            element: NSApp.keyWindow as Any,
            notification: .announcementRequested,
            userInfo: [
                .announcement: text,
                .priority: NSAccessibilityPriorityLevel.high.rawValue,
            ]
        )
    }

    private func handle(_ event: NSEvent) {
        // NSEvent's modifier bits are the CGEvent ones.
        let flags = CGEventFlags(rawValue: UInt64(event.modifierFlags.rawValue))
        let outcome = event.type == .keyDown
            ? recorder.keyDown(keycode: event.keyCode, flags: flags)
            : recorder.flagsChanged(flags: flags)
        switch outcome {
        case .waiting:
            break
        case .recorded(let shortcut):
            var shortcuts = state.shortcuts
            shortcuts.custom = true
            shortcuts.shortcut = shortcut
            state.setShortcuts(shortcuts)
            stop()
        case .refused(let reason):
            problem = reason
            // The prompt and the refusal look alike, so the refusal is heard too.
            NSSound.beep()
            Self.announce(ShortcutCopy.prompt(reason))
        case .cancelled:
            stop()
        }
    }
}

struct LearnedWordsPane: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section {
                HStack {
                    Text(LearnedWordsCopy.count(state.learnedCount))
                    Spacer()
                    Button("Clear") {
                        state.clearLearnedWords()
                    }
                    .disabled(state.learnedCount == 0)
                    .accessibilityLabel("Clear learned words")
                }
            } footer: {
                Text("Words you Escape-roll back are stored on this Mac and never sent. Clear removes them.")
            }
        }
        .settingsPane()
    }
}

enum LearnedWordsCopy {
    static func count(_ count: Int) -> String {
        count == 1
            ? NSLocalizedString("1 word learned", comment: "")
            : String(format: NSLocalizedString("%lld words learned", comment: ""), count)
    }
}

enum AboutInfo {
    static let summary = NSLocalizedString("Vietnamese Telex and VNI input for macOS", comment: "")
    static let license = "GNU GPL v3.0"
    static let acknowledgments = NSLocalizedString("Open-source notices", comment: "")
    static let sourceTitle = "github.com/bigin-io/rustkey"
    static let sourceURL = URL(string: "https://github.com/bigin-io/rustkey")!

    static func versionLine(_ info: [String: Any]?) -> String {
        guard let version = info?["CFBundleShortVersionString"] as? String else {
            return NSLocalizedString("Version unknown", comment: "")
        }
        guard let build = info?["CFBundleVersion"] as? String else {
            return String(format: NSLocalizedString("Version %@", comment: ""), version)
        }
        return String(format: NSLocalizedString("Version %@ (%@)", comment: ""), version, build)
    }
}

struct AboutPane: View {
    @ObservedObject var updates: UpdateChecker

    var body: some View {
        Form {
            Section {
                VStack {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 64, height: 64)
                        .accessibilityHidden(true)
                    Text(verbatim: "Rustkey")
                        .font(.headline)
                    Text(AboutInfo.versionLine(Bundle.main.infoDictionary))
                        .foregroundStyle(.secondary)
                    Text(AboutInfo.summary)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            Section {
                LabeledContent("License") {
                    NoticeLink(title: AboutInfo.license, notice: .license)
                }
                LabeledContent("Acknowledgments") {
                    NoticeLink(title: AboutInfo.acknowledgments, notice: .acknowledgements)
                }
                LabeledContent("Source code") {
                    Link(AboutInfo.sourceTitle, destination: AboutInfo.sourceURL)
                }
            }
            Section {
                LabeledContent("Updates") {
                    Button("Check for Updates…") {
                        updates.check()
                    }
                    .disabled(!updates.canCheck)
                }
                if updates.status != .idle {
                    Text(updates.status.message)
                        .foregroundStyle(.secondary)
                }
                if let download = updates.status.download {
                    Link("Download", destination: download)
                        .accessibilityLabel(updates.status.downloadLabel ?? NSLocalizedString("Download", comment: ""))
                }
            } footer: {
                if updates.status.download != nil {
                    Text(UpdateStatus.homebrewHint)
                        .textSelection(.enabled)
                }
            }
        }
        .settingsPane()
    }
}

/// Opens a bundled notice in the user's text viewer; plain text when the file is missing.
private struct NoticeLink: View {
    let title: String
    let notice: AboutNotices

    var body: some View {
        if let url = notice.url(in: .main) {
            Button(title) {
                // `LICENSE` has no extension and `.md` may have no default app.
                let workspace = NSWorkspace.shared
                if let textEdit = workspace.urlForApplication(withBundleIdentifier: "com.apple.TextEdit") {
                    workspace.open([url], withApplicationAt: textEdit, configuration: NSWorkspace.OpenConfiguration())
                } else {
                    workspace.open(url)
                }
            }
            .buttonStyle(.link)
            .accessibilityHint("Opens in TextEdit")
        } else {
            Text(title)
        }
    }
}

private extension View {
    // The window takes each pane's fitting height, so a pane never scrolls.
    func settingsPane() -> some View {
        formStyle(.grouped)
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: SettingsLayout.windowWidth)
    }
}

enum SettingsLayout {
    static let windowWidth: CGFloat = 380
}

final class SettingsTabController: NSTabViewController {
    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        fitWindow()
    }

    /// Sizes the window to the selected pane, keeping its top edge in place.
    func fitWindow() {
        guard let window = view.window,
              let pane = tabViewItems[safe: selectedTabViewItemIndex]?.viewController?.view else {
            return
        }
        pane.layoutSubtreeIfNeeded()
        let top = window.frame.maxY
        window.setContentSize(NSSize(width: SettingsLayout.windowWidth, height: pane.fittingSize.height))
        window.setFrameOrigin(NSPoint(x: window.frame.minX, y: top - window.frame.height))
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

final class SettingsWindowController: NSWindowController {
    private let tabs = SettingsTabController()
    private var statusObserver: AnyCancellable?
    private var loginItemObservers: [AnyCancellable] = []
    private var keyObserver: NSObjectProtocol?

    init(state: AppState, updates: UpdateChecker = .live()) {
        tabs.tabStyle = .toolbar
        for tab in SettingsTab.allCases {
            let pane = NSHostingController(rootView: tab.pane(state: state, updates: updates))
            pane.title = tab.title
            let item = NSTabViewItem(viewController: pane)
            item.label = tab.title
            item.image = NSImage(systemSymbolName: tab.symbol, accessibilityDescription: tab.title)
            tabs.addTabViewItem(item)
        }
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        super.init(window: window)
        tabs.fitWindow()
        // The Startup section gains or loses a row and footer lines.
        loginItemObservers = [
            state.$launchAtLogin.removeDuplicates().dropFirst().sink { [weak self] _ in self?.refit() },
            state.$loginItemFailure.removeDuplicates().dropFirst().sink { [weak self] _ in self?.refit() },
            // The Abbreviations footer swaps its line for a longer message.
            state.$abbreviationProblem.removeDuplicates().dropFirst().sink { [weak self] _ in self?.refit() },
            // A long shortcut name wraps, so the Shortcuts row changes height with
            // the shortcut and when recording swaps it for the one-line prompt.
            state.$shortcuts.removeDuplicates().dropFirst().sink { [weak self] _ in self?.refit() },
            state.$recordingShortcut.removeDuplicates().dropFirst().sink { [weak self] _ in self?.refit() },
            // The restart row and footer come and go with the interface language.
            state.$interfaceLanguage.dropFirst().sink { [weak self] _ in self?.refit() },
        ]
        // Approving or removing Rustkey happens in System Settings, so the
        // status is re-read whenever the user comes back to this window.
        keyObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didBecomeKeyNotification,
            object: window,
            queue: .main
        ) { _ in state.refreshLoginItem() }
        // A result adds lines to About; the window grows once SwiftUI has laid them out.
        // VoiceOver stays on the button, so the result is announced.
        statusObserver = updates.$status.dropFirst().sink { [weak self] status in
            DispatchQueue.main.async { self?.tabs.fitWindow() }
            if let announcement = status.announcement {
                NSAccessibility.post(
                    element: NSApp as Any,
                    notification: .announcementRequested,
                    userInfo: [
                        .announcement: announcement,
                        .priority: NSAccessibilityPriorityLevel.high.rawValue,
                    ]
                )
            }
        }
    }

    required init?(coder: NSCoder) {
        fatalError("SettingsWindowController is never loaded from a nib")
    }

    deinit {
        if let keyObserver {
            NotificationCenter.default.removeObserver(keyObserver)
        }
    }

    // After SwiftUI has laid out the changed pane.
    private func refit() {
        DispatchQueue.main.async { [weak self] in self?.tabs.fitWindow() }
    }

    var selectedTab: SettingsTab {
        SettingsTab.allCases[safe: tabs.selectedTabViewItemIndex] ?? .general
    }

    func select(_ tab: SettingsTab) {
        tabs.selectedTabViewItemIndex = SettingsTab.allCases.firstIndex(of: tab) ?? 0
    }

    func present() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }
}

/// Builds the Settings window on first open, since its SwiftUI panes cost more memory than the rest of the app, and drops it on close.
final class SettingsPresenter {
    private let state: AppState
    private(set) var controller: SettingsWindowController?
    private var closeObserver: NSObjectProtocol?
    // A rebuilt window opens where the closed one was, as a kept window would.
    private var lastTab: SettingsTab?
    private var lastTopLeft: NSPoint?

    init(state: AppState) {
        self.state = state
    }

    func present() {
        if controller == nil {
            let controller = SettingsWindowController(state: state)
            if let lastTab {
                controller.select(lastTab)
            }
            if let lastTopLeft {
                controller.window?.setFrameTopLeftPoint(lastTopLeft)
            }
            self.controller = controller
            closeObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: controller.window,
                queue: .main
            ) { [weak self] _ in
                // AppKit still messages the window while it closes.
                DispatchQueue.main.async { self?.release() }
            }
        }
        controller?.present()
    }

    private func release() {
        // "Settings…" chosen again before this ran has shown the window again.
        guard let controller, controller.window?.isVisible != true else {
            return
        }
        lastTab = controller.selectedTab
        if let frame = controller.window?.frame {
            lastTopLeft = NSPoint(x: frame.minX, y: frame.maxY)
        }
        if let closeObserver {
            NotificationCenter.default.removeObserver(closeObserver)
        }
        closeObserver = nil
        self.controller = nil
    }
}
