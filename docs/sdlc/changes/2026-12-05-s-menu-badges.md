# Language badges in the menu bar

## Why

**Request (verbatim):** "/Users/tammai/Documents/rk-en.svg/Users/tammai/Documents/rk-vi-telex.svg/Users/tammai/Documents/rk-vi-vni.svg i want to change menubar EN/VI with these svg, color adapt with macos"

The user designed three badges: EN, and VI with TELEX or VNI underneath. They replace the RK mark followed by `VI`/`EN` text, and they must follow the menu bar's colour (light, dark, the highlighted item), as the current mark does. The user chose (2026-12-05) "Badge or plain text": the badge by default, and plain `VI`/`EN` text when the Settings toggle is off. It is the menu-bar indicator of prd.md § 6.1.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The badges are template images: the letters are cut out of the box as transparent holes (one even-odd path), and the box keeps the user's shades as alpha: 50% for the box, 75% for the TELEX/VNI band, where the user's SVGs layer two 50% fills. The band starts at 320/512 rather than 312, so at 16 pt the two fills meet on a pixel edge (10 pt) instead of leaving a lighter hairline | Drawing the SVGs as they are (white letters on a 50% black box) | A template is tinted by alpha alone, so white letters would take the same tint as the box and disappear; cut-out letters show the menu bar through them, the way macOS draws its own input-source badges |
| The template SVGs live in `macos/Assets/` (`rustkey-badge-en.svg`, `rustkey-badge-vi-telex.svg`, `rustkey-badge-vi-vni.svg`), made from the user's files with their paths translated into one coordinate space; `build.sh` copies them into the app | Converting at run time | The app loads them the way it loads the RK mark today (`NSImage(contentsOf:)`), and the files stay reviewable |
| The badge follows the language and the input method: EN in English; VI with TELEX or VNI in Vietnamese. It is 16 pt square | A badge that ignores the method | The user drew one VI badge per method |
| The toggle stays, renamed "Show the language badge" ("Hiện biểu tượng ngôn ngữ"), stored under the same key `rustkey.showMark`; off shows `VI`/`EN` as text as today. The RK mark is no longer used in the menu bar | Removing the toggle | The user's choice; the stored value carries over |
| The accessibility label stays "Rustkey: Vietnamese" / "Rustkey: English" | Reading out the method | The method is a setting, not the state the item reports |

## Acceptance criteria

- **AC-001** Given the three badge files, then each loads as a 16 pt square template image and the built app bundles each one; a missing file doesn't load.
- **AC-002** Given each badge file, then it is one or two even-odd paths in black: the EN and VI boxes at 50% opacity, the TELEX/VNI band at 75%, with no white fill, so the letters are holes.
- **AC-003** Given the language, the input method and the toggle, then the menu bar shows the EN badge in English, the VI+TELEX badge with Telex and the VI+VNI badge with VNI, and the text `VI`/`EN` with the toggle off or a badge missing; it changes when the method changes.
- **AC-004** Given Settings → General, then the toggle reads "Show the language badge" in English and "Hiện biểu tượng ngôn ngữ" in Vietnamese, and the badges look right in the light and dark menu bar.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/MenuIconTests.swift › badgeFailures, and the built app's `StatusBadge-*.svg` (scripts/test-menu-icon.sh) | `sh scripts/test-menu-icon.sh` |
| AC-002 | macos/Tests/MenuIconTests.swift › badgeFileFailures | `sh scripts/test-menu-icon.sh` |
| AC-003 | macos/Tests/MenuIconTests.swift › contentFailures, observationFailures | `sh scripts/test-menu-icon.sh` |
| AC-004 | manual | The badges are rendered as the menu bar draws a template (light, dark, highlighted) and checked by eye; the copy is covered by `scripts/test-localization.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (menu bar, Settings toggle), design-system.md (Icons, Color exception, Layout, Components, fixed term), CHANGELOG; no privacy claim changed
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the three badges rendered as the menu bar tints a template (light, dark, highlight, 2x) and checked by eye; the built app bundles them (`scripts/test-menu-icon.sh`)

## Must never break

- The menu bar item always shows the current language, as a badge or as text.
- The item's accessibility label names the language.
- The toggle's stored setting carries over.

## Out of scope

- Changing the app icon or the RK mark asset itself (it stays in `macos/Assets/` for the app icon work).
- A badge for other input methods than Telex and VNI.

## Review

**What fired:** Code (the diff spans many source files) and UI (`macos/Sources/**`). Security didn't fire: risk is low, and no untrusted input. Both ran without asking (low risk).

**Round 1.** UI review by `sdlc:ui-reviewer`: PASS. Code review by `sdlc:code-reviewer`: FAIL.
- Code, fixed:
  - H1: nothing tested that the item follows a change of input method. The pipeline is now `StatusMark.contents(of:badges:)`, and `observationFailures` drives it.
  - M1: nothing checked that the app bundles the badges. `test-menu-icon.sh` now builds the app and compares each file, and the bundle names are pinned.
  - L1: a possible hairline between the VI box and the band. The band now starts at 320/512, a pixel edge at 16 pt.
  - F1 and F2: wording and a comment.
- Code, left: L2, renaming `StatusMark`/`showMark`. It is cosmetic; the stored key stays.
- UI, fixed:
  - M1: design-system § Color now names the badges' alpha as an exception.
  - Low: the fixed term "Biểu tượng ngôn ngữ".
- UI, left for the user's own check on the live menu bar:
  - M2: the TELEX/VNI letters are about 2.9 pt tall at 16 pt, so check them on a 1x display.
  - M3: check vibrancy and Increase contrast.
- UI, left: the accessibility label doesn't name the method (a recorded decision), and the fallback mixes badge and text if a file is missing (as documented, and now tested at build).

**Round 2.** `sdlc:code-reviewer` PASS. Accepted as they are:
- L1: the emission on subscribe isn't asserted on its own; the first checks after it cover it.
- F1: one long line in design-system.md.

**Drift:** in Deviations: two test changes (each shown red again at Base), and `scripts/test-menu-icon.sh` now builds the app.

**Manual check (AC-004):** the badges were rendered as the menu bar tints a template (light, dark and the highlight, at 2x) and checked by eye. The letters are clear holes and there is no seam. The copy is covered by `scripts/test-localization.sh`. `scripts/test-shell.sh` passes.

**Lessons filed:** none new.
