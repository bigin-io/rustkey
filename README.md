# Rustkey

Vietnamese input for macOS: a pure-Rust Telex and VNI engine and a Swift shell that taps
keys and injects the transformed word, so there is no underlined composition and
no raw keys left behind. Typing works in TextEdit, Chrome, Terminal and other apps.

## Install

With Homebrew, on macOS 13 or newer:

```sh
brew install --cask bigin-io/tap/rustkey
```

`brew upgrade --cask rustkey` updates it. The app is notarized; open it once
and grant Accessibility access (below). The first time it runs from `/Applications` (or
`~/Applications`), Rustkey adds itself to System Settings → General → Login
Items so typing is ready after every restart; Settings → General → Open at login
turns that off, and Rustkey never adds itself back. Releases with the DMG are on
[GitHub](https://github.com/bigin-io/rustkey/releases).

## Uninstall

With Homebrew, `brew uninstall --zap --cask rustkey` quits Rustkey, removes the
app and deletes its data. Without Homebrew, quit Rustkey from its menu, then
delete:

- `/Applications/Rustkey.app`
- `~/Library/Application Support/Rustkey` (learned words and your abbreviations)
- `~/Library/Preferences/dev.rustkey.app.plist` (settings)

Either way, remove Rustkey from System Settings → Privacy & Security →
Accessibility (select it, then −), and from System Settings → General → Login
Items if it is still listed there.

## Build and run

Requires macOS with the Command Line Tools and Rust, with both Mac targets
installed:

```sh
rustup target add aarch64-apple-darwin x86_64-apple-darwin
make app
open Rustkey.app
```

`make app` builds one universal app that runs on Apple Silicon and Intel Macs
with macOS 13 or newer; it stops with the `rustup` command to run if a target is
missing.

macOS asks for Accessibility permission; grant it in System Settings → Privacy &
Security → Accessibility. Until it is granted, Rustkey waits in the menu bar: its
menu says what is missing and opens that pane, and typing starts within a second
of the permission being turned on, without a relaunch. Type `vieejt` in TextEdit and it
reads `việt`.

Rustkey signs itself with the first `Developer ID Application` certificate, or failing that the first `Apple Development` certificate, installed on the Mac, so a rebuild keeps the Accessibility permission. It skips revoked certificates and signs by the certificate's SHA-1, so two certificates with the same name don't clash; `RUSTKEY_SIGN_IDENTITY` (a name or a SHA-1) overrides the choice. With no certificate it signs ad-hoc and macOS may ask for the permission again after a rebuild.

macOS can disable the tap under load or on a user-session switch. Rustkey notices within a second, re-enables or rebuilds the tap, and drops the half-typed word. Revoking Accessibility while it runs stops the tap at once instead of leaving the keyboard hanging, and granting it again brings typing back.

## Signing and distribution

Distributing Rustkey outside the App Store needs a paid Apple Developer account, a **Developer ID Application** certificate in the keychain and a notary profile:

```sh
xcrun notarytool store-credentials rustkey-notary --apple-id you@example.com --team-id TEAMID
make dmg
make notarize
```

`make dmg` builds the app, refuses to continue unless it carries a Developer ID signature with the hardened runtime, and writes a signed `Rustkey.dmg`. `make notarize` submits that image, waits for the result and staples the ticket. Set `RUSTKEY_NOTARY_PROFILE` if the profile has another name. The password is never written to the repository or a command line.

`make dmg` and `make notarize` staple only the image. `make release` also notarizes `Rustkey.app` and staples its own ticket before packing it (`./scripts/package.sh --notarize`), so Gatekeeper can verify the app offline once it is dragged out of the image. It does all of this for the version in `macos/Info.plist`. Before building, it stops if any of these hold: the version isn't `<major>.<minor>.<patch>`, the working tree is dirty, the commit isn't pushed, `gh` isn't logged in, or the version's release or tag already exists. It then publishes the GitHub Release `v<version>` with the DMG and writes the Homebrew cask to `build/rustkey.rb`, which goes to the `bigin-io/homebrew-tap` repository (`knowledge/runbooks/release.md`).

## Menu bar and Settings

Rustkey shows a badge for the frontmost app's language: `EN`, or `VI` with
`TELEX` or `VNI` under it for the input method. It takes the menu bar's colour.
Terminals, IDEs and Adobe apps start in English; choosing a language in the
menu remembers it for that app, and the switch shortcut (Option+Z unless you
choose another) or a tap of the Globe (fn) key toggles the current app. A
Globe chord (fn+arrows, fn+F-keys, fn+click) or a hold longer than half a
second never toggles. The menu also holds Settings
and Quit, and shows a lock with a hint while Secure Input is on. Opening Rustkey
again while it runs shows its Settings. A second copy (say a build beside the
installed app) quits at once, and the copy already running shows its Settings,
so only one copy ever reads the keyboard.

Settings has five tabs. General holds the default language (for apps without
a remembered mode), the remembered apps (Edit… lists each app with a language
chosen for it, where you can switch it between VI and EN or forget it, so it
goes back to its default), whether Rustkey opens at login, whether the menu bar shows the language badge (on by
default; off leaves `VI` / `EN`), and the interface language; Typing the input method (Telex or VNI) and the tone style (Old `hòa` / New
`hoà`); Shortcuts which keys switch the language (a shortcut you choose, Option+Z
at first, and Globe, both on by default); Learned Words the count and Clear; About the version, the license,
the open-source notices, a link to the source code and the update check. The
license and the notices open in TextEdit (or your default text app). All settings are remembered across launches.
macOS gives the Globe key its own action too, so set System Settings → Keyboard
→ "Press 🌐 key to" → Do Nothing to have Globe only switch Rustkey.

Shortcuts → Change… records your own switch: press a chord such as
Control+Shift+Z, or tap two or more modifiers alone, such as Control+Shift (the
Unikey habit): press them together and let go within half a second with nothing
else in between. A chord needs Control or Option, or Command with another
modifier, since Shift+letter is typing and Command+letter is an app's menu
command; a single modifier can't be a tap, and Control+Option alone is
VoiceOver's key, so it's refused too. Escape cancels, and nothing switches
the language while recording. A chord is taken from the app like Option+Z; a
modifier tap still reaches the app, as Globe does.

The menu, Settings and alerts are in Vietnamese when Vietnamese comes first in
System Settings → General → Language & Region, and in English otherwise. To
change Rustkey's language alone, choose Tiếng Việt or English in Settings →
General → Interface language (Follow macOS goes back to the Mac's language), then
Restart Now. It is the same setting as Rustkey's entry under Applications in that
pane, so either place shows the other's choice.

## Privacy

Rustkey never logs typed characters, never uses the clipboard and opens no
network connection on its own. The one exception is Settings → About → "Check
for Updates…": only when you click it, Rustkey sends one HTTPS `GET` to
`api.github.com` for the latest release's version, and compares the answer with
the installed version on the Mac. The request's headers are fixed:
`User-Agent: Rustkey`, `Accept: application/vnd.github+json` and
`Accept-Language: en`, plus what the system's HTTP stack adds to every
request (the host and path, `Accept-Encoding`, and connection details that
differ between HTTP/1.1 and HTTP/2). There are no cookies and nothing about
you, your Mac or its settings, though GitHub, like any server, sees the IP
address the request comes from. If the Mac uses a proxy, the proxy sees the
connection to `api.github.com` too. Only the word currently being typed and the words you
have learned are held in memory. It stores the words you Escape-roll back, one
per line, in `~/Library/Application Support/Rustkey/learned_words.txt`; nothing
is sent anywhere, and Settings shows the count and can clear the list. The other
preferences are the language per app (by bundle ID), the default language,
the input method (Telex or VNI) and the tone style. When Secure Input is enabled, every key passes through
untouched, the word buffer is dropped and nothing is learned.

## Layout

- `rust/engine` — the pure engine: Telex and VNI transforms, tone placement, word buffer.
  No OS code, no dependencies beyond `std`.
- `rust/ffi` — the C ABI bridge; all key mapping and pass/replace decisions.
- `macos` — the Swift shell: event tap and text injection.

## English words

An English word is restored to the keys you typed when the word ends: at Space,
Enter, a punctuation mark or, in Telex, a digit (`cert,` and `text.` come out as typed).
Arrows and other keys that move the caret end the word without changing it. The engine
checks the built-in list (`text`, `expect`, `window`) first, then whether the
rendering is a valid Vietnamese syllable: `build` and `script` render strings no
Vietnamese syllable allows, so they come back as typed. So does a syllable ending
in `c`, `ch`, `p` or `t` with a huyền, hỏi or ngã tone, which Vietnamese never
writes: `cert` shows `cẻt` while you type it and becomes `cert` at Space. Doubled
letters come back as typed (`different`, `address`, `mass`). A tone key pressed
twice to undo it is dropped when only the word without it is one of the 10,000
most common English words (`worrk` → `work`, `carr` → `car`, while `error` and
`passport` stay); three in a row end as two (`passs` → `pass`). Otherwise the
typed keys stay when they are one of 97,592 English words (`berry`, `gossip`),
the word without the undo keys when it is (`toolbarr` → `toolbar`), and what
the screen shows when neither is (`befforr` → `befor`). A rare word outside that
list with a real double `s`, `f`, `r`, `x` or `j` loses a letter; Escape
restores it. A Vietnamese word keeps
its rendering, and your own Space or Enter still reaches the app. The list is
`rust/engine/data/english_words.txt`, compiled into the engine.

An English word that both looks like valid Vietnamese and is not on the list
still needs Escape — and once you press Escape, the word is remembered and
stays English from then on.

## Abbreviations

A shortcut expands when the word ends: `vn` becomes `Việt Nam`, `ny` becomes
`người yêu`, `mn` becomes `mọi người`. Words that are not shortcuts are left
alone, an exact shortcut wins over auto-restore, and matching is by the exact
keys typed (`VN` is not `vn`).

Settings → Typing → Abbreviations → Edit… changes the list. It starts as the
built-in shortcuts (`rust/engine/data/abbreviations.tsv`). Add a shortcut (1–32
letters or digits) and what it becomes (up to 500 characters, no tabs or control
characters). Adding one that exists changes it, selecting a row fills the
fields, and Return adds what the fields hold. Remove takes one out.
The ⋯ menu imports a file (its shortcuts replace the same ones, the rest are
added), exports the list, or restores the defaults. Files are UTF-8
(a byte-order mark and Windows line endings are fine), `shortcut<TAB>expansion`
per line, with `#` comments. A shortcut can't start with `#`. Your list is kept in
`~/Library/Application Support/Rustkey/abbreviations.tsv`, written only once
you change something. If that file can't be read, Rustkey uses the built-in
list, leaves the file as it is, and Settings names the bad line; your next change
first keeps that file as `abbreviations.tsv.bak` (`.bak-2` and so on when an older
backup is there).

## Capital letters at a sentence start

Settings → Typing → Capitalize sentences (off by default) puts the first letter
of a word in capitals after `.`, `!` or `?` and a space, or after Return:
`ddi. banj` gives `đi. Bạn`. `3.5`, `e.g.x`, a digit or comma first, a deleted
character, an arrow key or a click elsewhere don't count, since Rustkey can't see
the text before the caret. For the same reason a period that doesn't end a
sentence (`...`, `TP. hcm`) and a Return that accepts a suggestion or runs a
terminal command still capitalize the next word. The capital follows the word: an abbreviation
(`vn` → `Việt Nam`), an English word Rustkey restores, and Escape all keep it.
English mode leaves your typing as it is.

## Injection strategies

The frontmost app's bundle ID decides how the replacement is injected:

| App | Strategy |
|---|---|
| Chrome, Cốc Cốc, Edge | select the current word, then retype it |
| Terminal, Cursor | keys 5 ms apart (backspaces and characters) |
| Adobe apps | keys 20 ms apart |
| everything else (TextEdit, Word, …) | fast |

A replacement that would pace past 100 ms falls back to the fast path, so one key
cannot freeze the tap. Every event is posted to the app that was frontmost when the
key arrived, and marked so the tap never reprocesses it. `make test-shell` checks
the bundle-ID mapping and the decision-path budget.

## Editing

`w` marks the word's vowel group wherever you type it: `oiw` gives `ơi`,
`nguoiwf` gives `người` and `truongw` gives `trương`. `uo` becomes `ươ` once a
letter follows it (`dduowcj` → `được`), while `huow` and `thuowr` keep `huơ`
and `thuở`.

A repeated `a`, `e` or `o` reaches back the same way, over a final consonant or
a glide: `tienges` gives `tiếng`, `vietej` gives `việt`, `homo` gives `hôm` and
`toio` gives `tôi`. English words whose rendering is not Vietnamese (`photo`,
`data`, `piece`) come back as typed; a few that render a real word (`theme` →
`thêm`) stay Vietnamese, and Escape restores them.

A `d` typed later in the word strokes a leading `d`: `dadjm` gives `đạm`,
`doand` gives `đoan` and `duongdfw` gives `đường`. It reaches back only over
vowels and a final consonant, so `demand` and `dated` keep their letters, and
the common English words `did`, `dad`, `deed(s)` and `defend` end as typed.

Backspace removes one visible letter at a time. A composed letter (`â`, `ơ`, `đ`)
and the tone that belongs to it go together; Escape restores the raw keys still
typed.

## VNI

Settings → Typing → Input method switches to VNI, where digits after the letters
add the marks: 1 sắc, 2 huyền, 3 hỏi, 4 ngã, 5 nặng, 6 the circumflex (â ê ô),
7 the horn (ơ ư), 8 the breve (ă), 9 đ, and 0 takes the tone off. A mark may come
anywhere after its vowel (`vie65t` and `viet65` both give `việt`), the same digit
twice undoes the mark and types the digit (`a11` → `a1`), and a digit with
nothing to mark stays a digit (`h2o`, `2024`). In VNI the letters s, f, r, x, j
and w are plain letters. When a word ends and isn't Vietnamese, it goes back to
the keys you typed (`abc1`). The top-row digits are VNI keys (on AZERTY, the
digit the key types with Shift); Shift+digit symbols and the keypad end the word
as in Telex. `rustkey type --vni "vie65t"` tries it from the command line.

## Keyboard layouts

Rustkey reads the letter your keyboard layout prints on each key, so AZERTY,
QWERTZ, Dvorak and Colemak type Vietnamese by the letters on their keys: on
AZERTY, the key labelled `a` pressed twice gives `â`. A letter outside A–Z (`é`,
`ç`, Cyrillic) passes through untouched and ends the word. A punctuation mark
ends it the way Space does, and so does a digit in Telex; in VNI a digit is a
mark key. Rustkey judges a key by what it types with the Shift you hold
(AZERTY's Shift+`é` is `2`). Keypad keys behave as they always
have. Switching layouts takes effect on the next key and drops the word being
typed. On a layout without Latin letters (Russian, Greek) every key passes
through, so nothing changes while the menu still shows `VI`. Dead keys (AZERTY's
`^`, QWERTZ's `´`) end the word: type a composed letter such as `ê` with the
input method instead (Telex `ee`, VNI `e6`). A chord shortcut stays on its key's position, and Settings and the
menu name it by the current layout: Option+Z shows as Option+W on AZERTY.

## Capitals

Shift and Caps Lock type Vietnamese capitals: `VIEETJ` gives `VIỆT`, and
`Ddaf` gives `Đà`. Each letter keeps the case you typed it in, and a mark key
takes the case of the letter it marks. English words come back with their
capitals (`Text`, `BUILD`). Shortcuts with Control, Option or Command still
pass through untouched.

## License

Rustkey is licensed under the GNU General Public License v3.0; see `LICENSE`.
Bundled word lists from GõViệt (MIT) and Gõ Nhanh (BSD 3-Clause) keep their own
licenses, listed in `ATTRIBUTION.md`.
