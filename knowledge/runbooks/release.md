---
type: runbook
title: Releasing Rustkey and updating the Homebrew tap
description: make release, then push the cask to bigin-io/homebrew-tap
---

# Release

Needs this Mac's Developer ID certificate, the `rustkey-notary` profile and a `gh` login with push access to `bigin-io/rustkey` and `bigin-io/homebrew-tap`.

1. Raise `CFBundleShortVersionString` (and `CFBundleVersion`) in `macos/Info.plist`, merge it, and check out `main` with a clean tree.
2. Run `make release`. Before building, it stops if the version isn't `<major>.<minor>.<patch>`, the tree is dirty, HEAD isn't on `bigin-io/rustkey`, `gh` isn't logged in to github.com, or the version's release or tag already exists. It then builds and signs the app, notarizes and staples `Rustkey.app` itself, packs and signs `Rustkey.dmg`, then notarizes and staples the image (two notarization waits), publishes the GitHub Release `v<version>` at the current commit, and writes the cask to `build/rustkey.rb`.
3. Update the tap:

   ```sh
   tap="$(mktemp -d)/homebrew-tap"
   gh repo clone bigin-io/homebrew-tap "$tap"
   mkdir -p "$tap/Casks"
   cp build/rustkey.rb "$tap/Casks/rustkey.rb"
   git -C "$tap" add Casks/rustkey.rb
   git -C "$tap" commit -m "rustkey <version>" && git -C "$tap" push
   ```

   If a step after the upload fails, `make release` leaves the release as a draft and prints the command that deletes it. Delete it and run `make release` again.

4. Check it: `brew update && brew audit --cask --online bigin-io/tap/rustkey`, then `brew upgrade --cask rustkey`. Run `spctl -a -vv /Applications/Rustkey.app` and expect `source=Notarized Developer ID`.

A cask's `sha256` must match the uploaded DMG byte for byte. Never rebuild the DMG after `make release` has uploaded it.

Gotchas:

- **`gh release create --target` needs the full commit SHA.** A short one fails with `HTTP 422: Invalid target_commitish`. The script passes `git rev-parse HEAD`.
- **Homebrew 7 trusts a tap's casks only one at a time.** `brew install --cask bigin-io/tap/rustkey` trusts the cask it names, and `brew uninstall` drops that trust again. Before that, `brew audit` and other commands refuse it with "untrusted tap". On a fresh machine, run `brew trust --cask bigin-io/tap/rustkey` first.
- **To test the cask without touching `/Applications`, install it elsewhere:** `brew install --cask --appdir=<dir> bigin-io/tap/rustkey`. Then `brew uninstall --cask rustkey`, so that Homebrew stops tracking that folder. The cask's `uninstall quit: "dev.rustkey.app"` also quits any running Rustkey, a dev build included, so relaunch it afterwards.
