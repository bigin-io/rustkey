# Your own language-switch shortcut

## Why

**Request (verbatim):** "immplement likely worth building list and worth considering list". This is item 3 of the competitor gap list in `docs/sdlc/todo.md`: let the user choose their own language-switch shortcut. The user chose (2026-12-05) "Chord or modifier tap": a chord such as Control+Shift+Z, or a tap of modifiers alone such as Control+Shift, the Unikey/EVKey habit most Vietnamese typists know.

Today the switch is a fixed Option+Z (prd.md § 6.1) plus the Globe key. Option+Z clashes with some apps' own shortcuts and isn't what people moving from Unikey, OpenKey or EVKey expect. It extends the shortcut settings in prd.md § 7.4.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| A shortcut is either a **chord** (modifiers plus one key, matched by keycode with exactly those modifiers) or a **modifier tap** (two or more modifiers pressed together and released with nothing in between, within 0.5 s, like the Globe tap) | A single-modifier tap; a key sequence | One modifier tapped alone (Shift, Option) happens by accident all the time; two together don't |
| A chord needs Control or Option, or Command with another modifier. Shift alone, no modifier, or plain Command+key is refused, with a message naming what to add | Allowing any chord | Shift+letter is typing, and Command+letter is every app's menu shortcut (⌘C, ⌘Q) |
| Control+Option alone, as a tap or with a key, is refused | Allowing it | It is VoiceOver's key: a VoiceOver user moving around while recording would record a VoiceOver command, and the switch would then take it from VoiceOver everywhere |
| A chord is consumed, as Option+Z is now (autorepeats too, toggling once). A modifier tap is never consumed: the modifiers still reach the app, as Globe does | Consuming the tap's modifiers | Swallowing modifier changes breaks every chord the user types with them |
| Option+Z stays the default. The on/off toggle keeps its stored key `rustkey.shortcut.optionZ`, so an existing "off" carries over. The shortcut is stored as `rustkey.shortcut.keycode` (−1 for a modifier tap) and `rustkey.shortcut.modifiers` | A new on/off key | Nobody's current setting changes on upgrade |
| A shortcut is shown as names joined by `+` in the macOS order Control, Option, Shift, Command, then the key as the current layout prints it ("Control+Shift+Z", "Option+Shift"), in both languages | Symbols (⌃⇧Z) | The app already writes "Option+Z" in the menu and Settings; key names stay English (design-system Language rules) |
| Settings → Shortcuts: the toggle row names the shortcut, and a "Change…" button records a new one. While recording, the next chord or modifier tap is taken, Escape cancels, a refused one shows why, and no shortcut switches the language | A list of presets | The user chose recording; pausing the switch stops the old shortcut toggling mid-record |
| Detection stays in Swift (`ModeShortcut.swift`) | Moving it to the engine | It reads OS key events, not text; Constitution § I keeps *input transforms* in the engine |

## Acceptance criteria

- **AC-001** Given a `SwitchShortcut`, then a chord matches only its keycode with exactly its modifiers. The rules refuse Shift-only, no-modifier and plain-Command chords and one-modifier taps, and accept Option+Z, Control+Shift+Z, Command+Shift+Space, Control+Shift and Option+Shift. The display name is "Option+Z", "Control+Shift+Z" or "Control+Shift" (a key the layout can't print uses its name: Space, Return, F5…). Storage round-trips.
- **AC-002** Given a modifier-tap shortcut, then pressing exactly its modifiers and releasing them within 0.5 s toggles once. It doesn't toggle when a key, a click, another modifier, a slow hold or Secure Input comes in between, or when the shortcut is off, and its events always pass through.
- **AC-003** Given the event tap's decision for a key, then the chosen chord toggles and is consumed (autorepeat consumed without a toggle). Option+Z passes through once another shortcut is chosen, and nothing toggles while a shortcut is being recorded.
- **AC-004** Given the recorder, then a valid chord or a modifier tap released with no key becomes the new shortcut. A refused one leaves the old shortcut and gives the reason, and Escape cancels.
- **AC-005** Given Settings, then Option+Z is the default, a stored "off" from before is kept, a chosen shortcut persists across launches, and the menu's hint names it ("Control+Shift or Globe (fn) switches the language").
- **AC-006** Given Settings → Shortcuts, then the toggle row names the shortcut beside "Change…", recording shows "Type a shortcut…" and a refusal shows its reason, in English and Vietnamese, and the pane fits without scrolling.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/SwitchShortcutTests.swift › shortcutRules | `swiftc -O macos/Sources/System/ModeShortcut.swift macos/Tests/SwitchShortcutTests.swift -o rust/target/switch-shortcut-tests && rust/target/switch-shortcut-tests rules` |
| AC-002 | macos/Tests/SwitchShortcutTests.swift › modifierTap | `swiftc -O macos/Sources/System/ModeShortcut.swift macos/Tests/SwitchShortcutTests.swift -o rust/target/switch-shortcut-tests && rust/target/switch-shortcut-tests tap` |
| AC-003 | macos/Tests/SwitchShortcutTests.swift › tapDecision | `swiftc -O macos/Sources/System/ModeShortcut.swift macos/Tests/SwitchShortcutTests.swift -o rust/target/switch-shortcut-tests && rust/target/switch-shortcut-tests decision` |
| AC-004 | macos/Tests/SwitchShortcutTests.swift › recorder | `swiftc -O macos/Sources/System/ModeShortcut.swift macos/Tests/SwitchShortcutTests.swift -o rust/target/switch-shortcut-tests && rust/target/switch-shortcut-tests recorder` |
| AC-005 | macos/Tests/ShortcutSettingsTests.swift › main | `cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml && swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Sources/App/MenuContent.swift macos/Tests/ShortcutSettingsTests.swift -L rust/target/release -lrustkey_ffi -o rust/target/shortcut-settings-tests && rust/target/shortcut-settings-tests` |
| AC-006 | manual | SwiftUI layout can't be measured off-screen. The Shortcuts pane is rendered in en and vi (idle, recording, refused) and checked by eye; copy is covered by `scripts/test-localization.sh`, fit by `SettingsWindowTests` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (menu, Settings, § Shortcuts → Change…, layouts), design-system.md (Shortcuts tab, menu hint, fixed terms), CHANGELOG; no privacy claim changed (only the shortcut's keycode and modifiers are stored)
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 6.1 and § 7.4
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the Shortcuts pane rendered in en and vi (idle, recording, refused, a four-modifier name, the longest refusals), with recording driven by real key events through the window's monitor; the tap and chord decisions are covered by SwitchShortcutTests

## Must never break

- With the default (Option+Z on, Globe on), every key behaves exactly as before (GlobeShortcutTests, GlobeChordTests, AppModesTests).
- A modifier tap never swallows a modifier event, and a chord never fires under Secure Input.
- Typing (letters with or without Shift) never matches a shortcut.

## Out of scope

- More than one custom shortcut at a time, a key sequence, and a single-modifier tap (left/right Option or Shift alone).
- Telling left and right modifiers apart.
- Shortcuts for anything other than switching the language.

## Review

**What fired:** Code (Public Surface lists new config keys, and the diff spans many source files) and UI (`macos/Sources/**`). Security didn't fire: risk is low, and no input reaches a shell, a path or a database. Both ran without asking (low risk). The user granted round 3 past the 2-round cap.

**Round 1.** The code review used the built-in `code-review high`, with my ratings. The UI review used `sdlc:ui-reviewer` and passed.
- Code, fixed:
  - CR-1 (high): recording outlived the Shortcuts tab, swallowing keys and pausing the switch.
  - CR-2 (medium): a refused plain key made the next modifier tap be ignored.
  - CR-3: fn or Caps Lock during a tap hold didn't interrupt it.
  - CR-4: the watchdog didn't reset the tap.
  - CR-5: the recorder saved modifiers never held together.
  - CR-6: a wrong comment about the tap's thread.
- UI, fixed:
  - M1: the Change… button sat inside the toggle's label; it is now a sibling.
  - M2: VoiceOver announces the prompt and each refusal.
  - M3: Cancel's hint names Escape.
  - M4: a refusal beeps.
  - M5: the longest strings were rendered. A long name wraps, so the window now refits on the shortcut and on recording, and one Vietnamese refusal was shortened.
  - M6: same as CR-1.
  - L1: fixed terms Phím tắt and Phím bổ trợ.
  - L5: recording turns the shortcut on.
  - L6: Control+Option alone is refused as VoiceOver's key.
- UI L3 ("Press a shortcut…") was left: the spec fixes the copy. L4 (⌘W while recording) was left: Escape and Cancel end recording.

**Round 2.** `sdlc:code-reviewer` FAIL.
- CR2-1 (high), fixed: keys typed while recording went through the Vietnamese engine, so Escape after a transformed word restored and learned it instead of cancelling. Every key while recording is now `.recordShortcut`: the processor is reset and the key passes untouched.
- CR2-2 (low), fixed: a `deinit` stops recording.
- CR2-3 (low), accepted: the tap's half second counts from when the whole set is held, as Globe's does.

**Round 3.** `sdlc:code-reviewer` PASS, no findings.

**Drift:** recorded in Deviations:
- `MenuBar.swift`;
- the build lines in four test scripts;
- four test changes, each shown red again at Base.

**Manual check (AC-006):** the Shortcuts pane was rendered in en and vi in the light appearance and checked by eye: idle, recording, refused, a four-modifier name and the longest refusals. `scripts/test-shell.sh` passes (31 suites).

**Lessons filed:** none new. The window refit is an existing recurring defect ("a Settings pane changes height without refitting the window"), caught here by rendering the longest name.
