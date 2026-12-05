# 2026-12-05-m-custom-shortcut
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-m-custom-shortcut.md   (this feature's record for people)
Track: M   (sized up because: event tap, shortcut model and recorder, setting, Settings pane, menu hint, docs; footprint: 15 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: 16cddba
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 16cddba tree 92c56361fc7a2075d5e87fa930b97a5cfb44b68b
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Detection lives in macos/Sources/System/ModeShortcut.swift and must compile alone (the AC-001..004 tests build only that file): no AppState or KeyLayout there; the display takes a key-name closure. EventTapManager handles keyDown (chord) and flagsChanged (Globe and the modifier tap); the interrupting types in EventTapInput also interrupt the modifier tap. ShortcutSettings.optionZ becomes 'chosen' (the on/off), stored key unchanged.

## Tasks
1. **Shortcut model, tap and recorder** — AC-001 AC-002 AC-003 AC-004
   - Files: `macos/Sources/System/ModeShortcut.swift`, `macos/Tests/SwitchShortcutTests.swift`
2. **Event tap** — AC-003
   - Files: `macos/Sources/Input/EventTapManager.swift`, `macos/Sources/App/main.swift`
3. **Setting and menu hint** — AC-005
   - Files: `macos/Sources/System/AppState.swift`, `macos/Sources/App/MenuContent.swift`, `macos/Tests/ShortcutSettingsTests.swift`, `macos/Tests/GlobeShortcutTests.swift`, `macos/Tests/AppModesTests.swift`, `macos/Tests/MenuTests.swift`, `scripts/test-shell.sh`
4. **Shortcuts pane and recorder view** — AC-006
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`
5. **Docs** — AC-006
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`, `docs/sdlc/todo.md`

## Public Surface
- config `rustkey.shortcut.keycode` — AC-005
- config `rustkey.shortcut.modifiers` — AC-005

## Test lock
- `macos/Tests/ShortcutSettingsTests.swift` sha256:e60c5ff9462e1d39600fb63a3bd98ea969022327358e4dccb90534cdd0455259
- `macos/Tests/SwitchShortcutTests.swift` sha256:f566f2dafec476204e406347776d7eacd2a38072841c701d05b4beef0d378f27

## Gate log
- (oldest first: each new line goes at the bottom of this list)

## Deviations
- 2026-12-05 test-change macos/Tests/SwitchShortcutTests.swift What: a key pressed while only part of a modifier tap is held (Control+C, then Shift) must not toggle. Why: found while writing ModifierTap: copying with Control then adding Shift would switch the language. Effect: AC-002 covers it.
- 2026-12-05 scope macos/Sources/App/MenuBar.swift What: the menu hint passes the current layout's key names. Why: the hint names the chosen shortcut, which shows by the layout's letter (Option+W on AZERTY). Effect: one argument added.
- 2026-12-05 scope scripts/test-app-list.sh scripts/test-localization.sh scripts/test-login-item.sh scripts/test-menu-icon.sh What: each swiftc that compiles AppState.swift also compiles ModeShortcut.swift. Why: ShortcutSettings now holds a SwitchShortcut. Effect: build lines only; no test changed.
- 2026-12-05 test-change macos/Tests/SwitchShortcutTests.swift What: Control+Option refused as a tap and with a key; a tap after a refused plain key is recorded; a tap is the modifiers held together, not every one touched. Why: review CR-2 and CR-5, and UI review L6 (VoiceOver's key). Effect: AC-001 and AC-004 cover those cases.
- 2026-12-05 test-change macos/Tests/SwitchShortcutTests.swift What: while recording, every key (a letter, Escape, a chord) is the new recordShortcut decision, never typing; a letter still reaches the engine when not recording. Why: review CR2-1: keys typed while recording went through the Vietnamese engine, so Escape after a word restored and learned it instead of cancelling. Effect: AC-003 covers it.

## Open questions
-
