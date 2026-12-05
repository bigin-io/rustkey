# Changelog

Each release's notes. Every change links its record in `docs/sdlc/changes/`.

## Unreleased

### Added

- Rustkey opens at login once it runs from Applications; Settings → General → Open at login turns that off (#11).
- Typing follows the keyboard layout: AZERTY, QWERTZ, Dvorak and Colemak type Vietnamese by the letters on their keys (#13).
- Settings → About opens the license and the open-source notices, which now ship inside the app (#14).
- Settings → General lists the apps with a remembered language, to change or forget them (#18).
- VNI input: digits after the letters add the marks (`a1` → á, `d9` → đ); choose it in Settings → Typing (#19).
- The menu, Settings and alerts are in Vietnamese on a Mac set to Vietnamese ([record](docs/sdlc/changes/2026-12-05-m-vietnamese-ui.md)).
- Your own abbreviations: Settings → Typing → Abbreviations edits the list, which starts as the built-ins, and imports or exports it as TSV ([record](docs/sdlc/changes/2026-12-05-m-user-abbreviations.md)).
- Settings → Shortcuts → Change… sets your own language switch: a chord such as Control+Shift+Z, or a tap of modifiers alone such as Control+Shift ([record](docs/sdlc/changes/2026-12-05-m-custom-shortcut.md)).
- Settings → Typing → Capitalize sentences puts a capital letter after `.`, `!` or `?` and a space, or after Return; off by default ([record](docs/sdlc/changes/2026-12-05-m-sentence-capitals.md)).
- Settings → General → Interface language shows Rustkey in Tiếng Việt or English whatever the Mac's language ([record](docs/sdlc/changes/2026-12-05-m-interface-language.md)).
- The menu bar shows a language badge, `EN` or `VI` over `TELEX` or `VNI`, that takes the menu bar's colour ([record](docs/sdlc/changes/2026-12-05-s-menu-badges.md)).

### Fixed

- Changing a tone and then deleting its vowel no longer leaves a stray key (#9).
- A bug inside the engine passes the key through instead of quitting Rustkey (#10).
- A second copy of Rustkey quits and shows the running copy's Settings (#12).
- The app inside the DMG carries its own notarization ticket, so Gatekeeper can verify it offline (#15).
- The `k0` shortcut, which could never expand, is gone.
- Settings → Typing lays out the Tone choices like the input method's, one row each ([record](docs/sdlc/changes/2026-12-05-s-tone-radio-rows.md)).

## 0.2.0 — 2026-12-04

### Added

- Install with Homebrew: `brew install --cask bigin-io/tap/rustkey` (#5).
- Settings → About checks GitHub for a newer release, only when you click (#6).

## 0.1.0 — 2026-12-04

The first release: Telex input with English auto-restore, learned words, shortcut expansions, per-app modes, the Option+Z and Globe switches, and a menu-bar Settings window.
