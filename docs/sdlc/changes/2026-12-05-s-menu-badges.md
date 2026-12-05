# Language badges in the menu bar

## Why

**Request (verbatim):** "/Users/tammai/Documents/rk-en.svg/Users/tammai/Documents/rk-vi-telex.svg/Users/tammai/Documents/rk-vi-vni.svg i want to change menubar EN/VI with these svg, color adapt with macos"

The user designed the badges, then replaced the first design (2026-12-05: "/Users/tammai/Documents/deepseek-harness/rk-en.svg/Users/tammai/Documents/deepseek-harness/rk-vi.svg replace with these new mark"). The current design is the RK mark beside a rounded box with EN or VI in it, one per language. The badge replaces the RK mark followed by `VI`/`EN` text. It must follow the menu bar's colour (light, dark, the highlighted item), as the current mark does. The user chose (2026-12-05) "Badge or plain text": the badge by default, and plain `VI`/`EN` text when the Settings toggle is off. It is the menu-bar indicator of prd.md § 6.1.

## Decisions

| Decision | Ruled out | Why |
|---|---|---|
| The badges are template images. The RK mark is one even-odd path and the box another; the EN or VI letters are cut out of the box as transparent holes. Everything is solid black | Drawing the SVGs as they are (white letters on a black box) | A template is tinted by alpha alone, so white letters would take the box's tint and disappear. Cut-out letters show the menu bar through them, the way macOS draws its own input-source badges |
| The template SVGs live in `macos/Assets/` (`rustkey-badge-en.svg`, `rustkey-badge-vi.svg`), made from the user's files with their paths moved into one coordinate space; `build.sh` copies them into the app as `StatusBadge-en.svg` and `StatusBadge-vi.svg` | Converting at run time | The app loads them the way it loaded the RK mark (`NSImage(contentsOf:)`), and the files stay reviewable |
| The badge is 12 pt high, the old mark's height, and keeps the drawing's width (1233.839 × 400, so about 37 pt) | 16 pt (about 49 pt wide) | The user chose 12 pt (2026-12-05: "12pt only") after seeing 16 pt |
| One badge per language, whatever the input method | A badge per method (the first design) | The user's new design has two badges |
| The toggle stays, renamed "Show the language badge" ("Hiện biểu tượng ngôn ngữ"), on the same stored key `rustkey.showMark`. Off shows `VI`/`EN` as text, as today | Removing the toggle | The user's choice; the stored value carries over |
| The accessibility label stays "Rustkey: Vietnamese" / "Rustkey: English" | — | It already names what the badge shows |

## Acceptance criteria

- **AC-001** Given the two badge files, then each loads as a 12 pt high template image with the drawing's aspect ratio, and the built app bundles each one; a missing file doesn't load.
- **AC-002** Given each badge file, then it is two even-odd paths in solid black, with no white fill and no opacity, so the letters are holes.
- **AC-003** Given the language and the toggle, then the menu bar shows the EN badge in English and the VI badge in Vietnamese, and the text `VI`/`EN` with the toggle off or a badge missing; it changes when the language or the toggle changes.
- **AC-004** Given Settings → General, then the toggle reads "Show the language badge" in English and "Hiện biểu tượng ngôn ngữ" in Vietnamese, and the badges look right in the light and dark menu bar.

## Acceptance tests

| AC | Test | Run |
|---|---|---|
| AC-001 | macos/Tests/MenuIconTests.swift › badgeFailures, and the built app's `StatusBadge-*.svg` (scripts/test-menu-icon.sh) | `sh scripts/test-menu-icon.sh` |
| AC-002 | macos/Tests/MenuIconTests.swift › badgeFileFailures | `sh scripts/test-menu-icon.sh` |
| AC-003 | macos/Tests/MenuIconTests.swift › contentFailures, observationFailures | `sh scripts/test-menu-icon.sh` |
| AC-004 | manual | The badges are rendered as the menu bar draws a template (light, dark, highlighted) and checked by eye; the copy is covered by `scripts/test-localization.sh` |

## Definition of Done

- [x] README and docs updated where behaviour or the privacy claims changed — README (menu bar, Settings toggle), design-system.md (Icons, Layout, Components, fixed term), CHANGELOG; no privacy claim changed
- [x] The change's record links the PRD section it implements — ## Why: prd.md § 6.1
- [x] A user-visible change tried by hand through the CLI (or TextEdit, once the macOS shell exists) — the two badges rendered as the menu bar tints a template (light, dark, highlight, 2x) and checked by eye; the built app bundles them (`scripts/test-menu-icon.sh`)

## Must never break

- The menu bar item always shows the current language, as a badge or as text.
- The item's accessibility label names the language.
- The toggle's stored setting carries over.

## Out of scope

- Changing the app icon or the RK mark asset itself (it stays in `macos/Assets/` for the app icon work).
- A badge that shows the input method.

## Review

**Rework (2026-12-05):** after round 2 passed and PR #26 opened, the user replaced the design (RK mark + EN/VI box, no per-method badges). The rounds below reviewed the first design; the rework is reviewed in round 3.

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

**Round 3 (the rework).** `sdlc:code-reviewer` PASS. The conversion matches the user's files point for point, and no reference to the first design remains.
- Fixed: F1, a stale "three badges" in the Definition of Done.
- Left:
  - L1: about 49 pt is wide for a menu-bar item, and on a notched Mac a full bar hides it sooner. It is the user's drawing, kept at its own proportions.
  - L2: the state file's Handoff and Tasks describe the first design. The record above and the Deviations are current.
- Manual check (AC-004): both badges rendered in a 22 pt bar (light, dark, highlight, at 2x) and checked by eye. `scripts/test-shell.sh` passes.

**Round 4 (height).** The user asked for 12 pt ("12pt only"). One constant, its test and the docs changed. That is too small to need another reviewer, so I checked the diff myself. Round 3's L1 (the item's width) goes away: it is now about 37 pt wide.

**Round 5 (letter position).** The user sent adjusted files: the EN and VI letters move to (741.285, 10.841) and (817.287, 10.841), centred in the box at (953.8, 200). Only the two assets changed, so no reviewer was needed. I rendered them at 12 pt on light, dark and highlight bars.
