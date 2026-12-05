# Rustkey design system

The app's interface is native macOS: a menu-bar item and a Settings window, plus
a system alert when the keyboard tap is refused. There is no custom visual identity, no custom font, and no
custom color: the system draws the app, and it follows light and dark mode on
its own.

## Platform and type

- AppKit for the menu bar (`NSStatusItem`, `NSMenu`) and SwiftUI for Settings.
- Type: the system font only (SF Pro), through SwiftUI's semantic styles
  (`.body`, `.headline`, `Section` headers). No custom fonts, no point sizes.

## Color

- Semantic colors only: `Color.primary`, `Color.secondary`,
  `NSColor.labelColor`, `NSColor.controlAccentColor`, `NSColor.separatorColor`.
- No raw hex, RGB or opacity for decoration. Light and dark come from the
  system; nothing is styled for one appearance only.
- One exception: the menu bar's language badges are black at 50% (the box)
  and 75% (the TELEX/VNI band) opacity. They are template images, so that
  alpha is all the system keeps, and it tints them for each appearance.

## Icons

- SF Symbols only, sized by the system: `lock.fill` for Secure Input; the
  Settings tabs `gearshape` (General), `keyboard` (Typing), `command`
  (Shortcuts), `book` (Learned Words) and `info.circle` (About).
- Two exceptions: the status item's language badges (`StatusBadge-*.svg`), and the app's
  own icon (`NSApp.applicationIconImage`, 64 pt) at the top of Settings' About
  tab. No emoji as icons and no other custom image assets in the UI.

## Layout

- The Settings window is toolbar tabs: an `NSTabViewController` with the
  toolbar tab style in a window with the preference toolbar style, five tabs in
  the order General, Typing, Shortcuts, Learned Words, About, and the selected tab's
  name as the window title. Each tab is a SwiftUI `Form` with the grouped style
  and its own margins (no extra padding), 380 pt wide
  (`SettingsLayout.windowWidth`), never scrolling: the window takes the selected
  pane's fitting height and keeps its top edge in place.
- Spacing follows the Form's standard row spacing; no custom spacing tokens
  beyond that value.
- General's sections, in order: Default language (the segmented picker, then a
  `LabeledContent` row "Remembered apps" whose value is the count, "None",
  "1 app" or "N apps", in `.secondary`, beside a system `Button` "Edit…",
  disabled at none, accessibility label "Edit remembered apps"), Startup, Menu
  bar, Language: the menu-style picker "Interface language" (Follow macOS, Tiếng
  Việt, English; the language names through `Text(verbatim:)`), which, while the
  choice differs from the language running now, adds a `Button` "Restart Now"
  and the footer "Restart Rustkey to change its language." Edit… opens an AppKit sheet on the Settings window, 380 × 320 pt: the
  title "Remembered apps" (`.headline`), a `List` with one row per app (its
  name, or its bundle ID when it isn't installed, truncated in the middle; a
  segmented `VI` / `EN` picker, accessibility label "Language for <app>"; a
  `Button` "Forget", accessibility label "Forget <app>"), sorted by name, or
  "No app has a remembered language." in `.secondary` when empty; then a
  divider and "Forget All" (disabled when empty) and "Done" (the default
  button, Return). Escape closes the sheet too; a change in it applies at once.
  The row's tooltip is the app's bundle ID. Startup is
  one `Toggle` ("Open at login"), on only while macOS reports the login item
  enabled; a plain `Button` ("Open Login Items Settings…") only while macOS
  reports it switched off or awaiting approval; and a footer for the state
  (ready, awaiting approval, refused to add or remove, or a copy outside
  Applications, where the toggle is disabled). A change to these rows refits
  the window, as About's update result does.
- The menu bar item is one template image, 16 pt square: the language badge
  for the frontmost app's mode and the input method, `EN`, or `VI` over a
  band reading `TELEX` or `VNI` (`macos/Assets/rustkey-badge-*.svg`, bundled
  as `StatusBadge-*.svg`). The letters are holes in the box, which is black at
  50% opacity and the band at 75%, so the menu bar tints it for light, dark
  and the highlighted item. Without the badge (Settings' "Show the language
  badge" off, or the file missing) the title is the text `VI` / `EN`.

## Components and states

- `NSStatusItem` with the badge (the text `VI` / `EN` when the badge is off or
  missing), and an accessibility label naming the
  language ("Rustkey: Vietnamese" / "Rustkey: English").
- `NSMenu` items: a check mark on the active language, a disabled Secure Input
  lock item plus its hint, Settings, Quit. The Secure Input item is present only
  while `IsSecureEventInputEnabled()` is true.
- While Accessibility is not allowed, the menu opens with a disabled title
  ("Rustkey needs Accessibility access") and two short hint lines
  (`PermissionNotice.menuHints`; a menu item never wraps), then
  "Open Accessibility Settings…" (opens the Accessibility pane) and a separator.
  No icon. The items go away once the permission is on.
- SwiftUI `Picker` with the segmented style for the default language, and the
  radio-group style for the input method and the tone style. Settings' Typing
  tab: an "Input method" section first (Telex "Telex (aa → â, s → á)", VNI
  "VNI (a6 → â, a1 → á)", Telex by default), then "Tone". Both pickers hide
  their label (the section header names them), so each choice is its own row
  with the radio on the right. Next, "Capitals" ("Chữ hoa"), with the `Toggle`
  "Capitalize sentences" (off by default) and the footer "Capitalizes the first
  letter after . ! or ? and a space, or after Return. Not at the start of a
  field." Last comes a section with the `LabeledContent` row
  "Abbreviations": the count ("1 shortcut" / "N shortcuts") in `.secondary` beside
  `Button` "Edit…" (accessibility label "Edit abbreviations"). Its footer is the
  hint "A shortcut expands when the word ends: vn → Việt Nam.", or a lasting
  problem with the file (not saved, or unreadable); a refused entry or import
  shows in the sheet and goes when it closes. Edit… opens a 380 × 440 pt
  AppKit sheet, built the way Remembered apps is: the title "Abbreviations", a
  `List` of rows (the shortcut, then the expansion in `.secondary` truncated at
  the tail, then `Button` "Remove"; selecting a row fills the fields), the
  `TextField`s "Shortcut" and "Expansion" with `Button` "Add", the shortcut
  column and field sharing one 80 pt width, the problem in `.callout`
  `.secondary`, then a borderless `Menu` (`ellipsis.circle`, accessibility label
  "More": Import…, Export…, Restore Defaults, which asks first in a warning alert
  whose Restore Defaults is the destructive action) and "Done". Return adds while
  both fields hold text, does nothing while only one does, and is Done when both
  are empty. Changing the Shortcut field away from the selected row clears the
  selection.
- The status item's badge or title, its accessibility label and the menu check marks
  follow the frontmost app's mode. Terminals, IDEs and Adobe apps start in
  English; a language chosen for an app is remembered and wins until it is
  forgotten in General → Remembered apps.
- Settings' General tab: "Default language" is the fallback for apps without a remembered
  mode; a one-line `Section` footer states that scope. The menu shows a disabled
  hint naming the shortcuts that are on ("Option+Z or Globe (fn) switches the
  language"), absent when both are off.
- Settings' General tab: the "Menu bar" section holds one system `Toggle`, "Show the language
  badge" ("Hiện biểu tượng ngôn ngữ"), on by default.
- Settings' Shortcuts tab: the "Switch language with" section holds a system `Toggle` per shortcut,
  both on by default: the chosen shortcut, labelled with its name ("Option+Z",
  "Control+Shift": modifiers in the order Control, Option, Shift, Command, then
  the key as the current layout prints it) beside `Button` "Change…"
  (accessibility label "Change the shortcut"), then "Globe (fn) key". Change…
  swaps that row for the prompt "Type a shortcut…" in `.secondary` and `Button`
  "Cancel" (Escape cancels too, and so does leaving the tab or the window); a
  refused shortcut beeps and replaces the prompt with its reason ("Add Control,
  Option or Command", "Add another modifier to Command", "Tap two modifiers,
  like Control+Shift", "Control+Option is VoiceOver's key"). VoiceOver hears the
  prompt and each refusal as announcements. The name, `Button` "Change…" and the
  switch (labelled with the name) are siblings in one row, not a button inside
  the toggle's label. Recording a shortcut turns it on. A long name wraps,
  so the window refits when the shortcut changes and when recording starts or
  ends. A footer tells the user to set "Press 🌐 key to" to Do Nothing
  (the quoted macOS label is the only place the glyph appears).
- Settings' Learned Words tab shows "1 word learned" or "N words learned" and a
  system `Button` ("Clear", disabled at zero, accessibility label "Clear learned
  words"). A `Section` footer states that the words are stored on this Mac and
  never sent, and that Clear removes them.
- Settings' About tab: a first `Section` holds, centred, the app icon (64 pt),
  "Rustkey" (`.headline`), the version ("Version 0.1.0 (1)") and the line
  "Vietnamese Telex and VNI input for macOS" (both `.secondary`). A second `Section`
  holds `LabeledContent` rows: License "GNU GPL v3.0" and Acknowledgments
  "Open-source notices", each a `.link`-style `Button` (hint "Opens in
  TextEdit") that opens the bundled, read-only `LICENSE` or `ATTRIBUTION.md` in
  TextEdit, or the default app without it (plain text when the file is not in
  the bundle), and Source code, a SwiftUI `Link` to the repository that opens
  in the default browser. A third
  `Section` holds the row Updates with a system `Button` "Check for Updates…"
  (disabled while checking), then the result as `.secondary` text ("Checking…",
  "Rustkey 0.1.0 is the latest version.", "Rustkey 0.2.0 is available.",
  "Couldn't check for updates. Try again later."). When a newer version exists,
  a `Link` "Download" opens its release page, and the footer reads "Installed
  with Homebrew? Run brew upgrade --cask rustkey."
- A launch failure (the keyboard tap refused while Accessibility is allowed) is
  a system `NSAlert`, warning style, with the title and message from
  `PermissionNotice` and two buttons: **Open System Settings** (the default;
  opens the Accessibility pane) and **Quit** (Escape). The app quits after either. It
  is the only surface before the menu-bar item exists. A missing permission is
  not a launch failure: macOS's own prompt asks, and the app waits in the menu bar.
- Settings opens three ways: the menu's Settings item, opening Rustkey again
  while it runs, and launching a second copy, which shows nothing of its own and
  quits while the running copy brings its Settings forward on the last tab used.
- Every interactive control has a visible label; the status item carries an
  accessibility label naming the language.

## Language

- Every word the user reads exists in English and Vietnamese. macOS picks the
  language (System Settings → General → Language & Region, for the Mac or for
  Rustkey alone). Settings → General → Interface language writes the same
  per-app setting, so the two always agree; the change shows after a restart.
- English is the key: SwiftUI literals (`Text("…")`, `Toggle("…")`) are looked
  up as they are, and copy built in code goes through `NSLocalizedString`, with
  `%lld` for counts. The Vietnamese is in
  `macos/Resources/vi.lproj/Localizable.strings`.
- Names stay as they are, through `Text(verbatim:)`: Rustkey, Telex, VNI, VI
  and EN, key names (Option+Z, Globe (fn)) and addresses, and the language
  names Tiếng Việt and English, so each reader finds their own.
- Vietnamese copy is short and plain and uses macOS's own Vietnamese names for
  its settings: Cài đặt hệ thống, Cài đặt chung, Quyền riêng tư & Bảo mật, Trợ
  năng, Mục đăng nhập, Bàn phím. Accents sit as macOS places them (Xóa, hòa).
- Fixed terms: Kiểu gõ (input method), Dấu thanh (tone), Từ đã học (learned
  words), Gõ tắt (abbreviations), Từ tắt (an abbreviation's shortcut), Phím tắt (a keyboard shortcut, never Từ tắt), Phím bổ trợ (a modifier key), Biểu tượng ngôn ngữ (the menu bar's language badge), Ứng dụng đã nhớ (remembered apps), Nhập liệu bảo mật (Secure Input),
  "Nhấn … để chuyển ngôn ngữ" for a shortcut line, Quên (forget), and Chung
  for the General tab (short, so the five toolbar tabs fit at 380 pt).

## Motion and effects

- None beyond the system's menu and window animations. No custom shadows,
  blurs, gradients or glows.

## When something new is needed

A new surface (per-app mode, a personal dictionary, a shortcut editor) extends
this file with its tokens and components before it ships, and reuses the
system controls above. A custom look is a design decision for the owner, not a
default.
