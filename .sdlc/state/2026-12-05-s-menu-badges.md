# 2026-12-05-s-menu-badges
Status: done
Process: 3
Change: docs/sdlc/changes/2026-12-05-s-menu-badges.md   (this feature's record for people)
Track: M   (sized up because: three assets, the status mark, the menu bar, the build script, Settings copy, tests and docs; footprint: 12 files)
Risk: low
Top model: opus   (fable only if the user chose it)
Commands: test: (none recorded)
Started: 2026-12-05
Base: 8db2bd0
Owner: tammai.it@gmail.com
Tool: claude-code
Verified: 2b500eb tree 4e46ed4d0c0702ada0267b6ae17552d7eebcd320
Current: Stage 4 – Ship

## Stages
- [ ] 1 Define   — the change file, the plan sections below
- [ ] 2 Build
- [ ] 3 Review   — the change file's ## Review
- [ ] 4 Ship     — PR: (Learn: knowledge, recurring-defects.md)

## How the build runs
inline: this session builds it, one part

## Handoff
- Template images tint by alpha only: the user's white letters must become holes (even-odd), the box alphas stay 0.5 and 0.75. The RK mark loads via NSImage(contentsOf:) from an SVG copied by scripts/build.sh; the badges load the same way. MenuBar observes state.$mode and $showMark; it must also observe $inputMethod.

## Tasks
1. **Badge assets** — AC-002
   - Files: `macos/Assets/rustkey-badge-en.svg`, `macos/Assets/rustkey-badge-vi-telex.svg`, `macos/Assets/rustkey-badge-vi-vni.svg`, `scripts/build.sh`
2. **Status mark and menu bar** — AC-001 AC-003
   - Files: `macos/Sources/App/StatusMark.swift`, `macos/Sources/App/MenuBar.swift`, `macos/Tests/MenuIconTests.swift`
3. **Settings copy** — AC-004
   - Files: `macos/Sources/App/SettingsView.swift`, `macos/Resources/vi.lproj/Localizable.strings`, `macos/Tests/LocalizationTests.swift`
4. **Docs** — AC-004
   - Files: `README.md`, `docs/sdlc/design-system.md`, `CHANGELOG.md`

## Public Surface
- none

## Test lock
- `macos/Tests/MenuIconTests.swift` sha256:eb146f3cdda470ff93be252cad8f2ed7f07e23c243154842b2e0033ae35d02f3

## Gate log
- (oldest first: each new line goes at the bottom of this list)

## Deviations
- 2026-12-05 test-change macos/Tests/MenuIconTests.swift What: the badge file checks count substrings instead of using regex literals. Why: swiftc here doesn't enable bare-slash regex, so the literals didn't compile. Effect: the same assertions on opacities, paths, even-odd and colour
- 2026-12-05 test-change macos/Tests/MenuIconTests.swift What: observationFailures drives AppState and checks the item follows a method change; the badges' bundle names are pinned; test messages say badge. Why: review round 1 H1, M1, F1. Effect: AC-003's 'changes when the method changes' is now tested
- 2026-12-05 scope scripts/test-menu-icon.sh What: builds the app and checks the three StatusBadge files are bundled. Why: review round 1 M1, the item falls back to text silently. Effect: test-menu-icon.sh now runs make app
- 2026-12-05 test-change macos/Tests/MenuIconTests.swift What: two badges (EN, VI) at 16 pt high with the drawing's aspect, solid black, chosen by language; the method checks are gone. Why: the user replaced the design with RK mark + EN/VI badges. Effect: AC-001..003 test the new design
- 2026-12-05 scope macos/Assets/rustkey-badge-vi.svg What: replaces rustkey-badge-vi-telex.svg and rustkey-badge-vi-vni.svg. Why: the user's new design has one VI badge. Effect: the app bundles StatusBadge-en.svg and StatusBadge-vi.svg
- 2026-12-05 test-change macos/Tests/MenuIconTests.swift What: the badge size check is 12 pt high. Why: the user asked for 12 pt only. Effect: AC-001 checks 12 pt

## Open questions
-
