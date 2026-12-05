# Todo

## Open

- [ ] Restore "more" at word end (Telex gives "mỏe", a valid but non-lexical syllable): add it to `english_words.txt` and its allowed-valid list with a corpus row. "row" (rơ) and "rows" (rớ) stay Escape-once words, since both are Vietnamese. Why it waits: the user's report from Orca, queued after the custom shortcut (2026-12-05)

Competitor gap list, user-approved 2026-12-05. Build in this order, one change each.

- [ ] View and edit learned words in Settings (prd.md § 7.4 *từ điển cá nhân*). Why it waits: queued, 4 of 9 (2026-12-05)
- [ ] Quick Telex (cc→ch, gg→gi, kk→kh, nn→ng, qq→qu, pp→ph, tt→th) and quick start/end consonants (f→ph, j→gi, w→qu; g→ng, h→nh, k→ch), off by default. Why it waits: queued, 5 of 9 (2026-12-05)
- [ ] Simple Telex, where `w` is a plain letter. Why it waits: queued, 6 of 9 (2026-12-05)
- [ ] Pass keys through, and show it in the menu bar, while a Chinese, Japanese or Korean input method is active. Why it waits: queued, 7 of 9 (2026-12-05)
- [ ] Back up and restore settings to and from a file. Why it waits: queued, 8 of 9 (2026-12-05)
- [ ] Opt-in daily update check, off by default (amend constitution § III). Why it waits: queued, 9 of 9 (2026-12-05)
- [ ] Letters dropped in Spotlight, Safari, Arc and Raycast address bars. Why it waits: the user tests which apps misbehave, since synthetic keys skip the tap (2026-12-05)
- [ ] Abbreviations: when a save fails while abbreviations.tsv is unreadable, show both problems, not only "not saved". Why it waits: review ticket CR3-2, 2026-12-05-m-user-abbreviations (2026-12-05)
- [ ] Abbreviations: say "no line breaks" when an expansion pasted with one is refused. Why it waits: review ticket CR3-3, 2026-12-05-m-user-abbreviations (2026-12-05)

## Done

- [x] Let the user choose their own language-switch shortcut ([record](changes/2026-12-05-m-custom-shortcut.md)) (2026-12-05)

- [x] Capitalize the first letter after `.`, `!`, `?` or Enter, off by default ([record](changes/2026-12-05-m-sentence-capitals.md)) (2026-12-05)

- [x] User-editable abbreviations: add, edit, and import or export them in Settings ([record](changes/2026-12-05-m-user-abbreviations.md)) (2026-12-05)

- [x] ~~Hold a modifier to type plain letters~~: dropped, since Option, Cmd and Control chords already pass through on macOS (2026-12-05)
