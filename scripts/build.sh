#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

# One app for Apple Silicon and Intel: each architecture links its own slice
# of the Rust library, then lipo joins the two binaries.
triples="aarch64-apple-darwin x86_64-apple-darwin"
installed="$(rustup target list --installed)"
for triple in $triples; do
  if ! printf '%s\n' "$installed" | grep -qx "$triple"; then
    echo "error: the Rust target $triple is not installed; run: rustup target add $triple" >&2
    exit 1
  fi
done

minos="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' macos/Info.plist)"
slices="build/slices"
rm -rf "$slices"
mkdir -p "$slices"

for triple in $triples; do
  cargo build --release --locked --manifest-path rust/ffi/Cargo.toml --target "$triple"
  arch="${triple%%-*}"
  [ "$arch" = "aarch64" ] && arch="arm64"
  swiftc -O -target "$arch-apple-macos$minos" \
    -import-objc-header macos/Sources/Bridge/vietkey.h \
    macos/Sources/App/main.swift \
    macos/Sources/App/MenuBar.swift \
    macos/Sources/App/MenuContent.swift \
    macos/Sources/App/AboutNotices.swift \
    macos/Sources/App/SettingsView.swift \
    macos/Sources/App/StatusMark.swift \
    macos/Sources/App/UpdateCheck.swift \
    macos/Sources/Input/EventTapManager.swift \
    macos/Sources/Input/InjectionStrategy.swift \
    macos/Sources/Input/KeyLayout.swift \
    macos/Sources/Input/KeyProcessor.swift \
    macos/Sources/Input/TapWatchdog.swift \
    macos/Sources/Input/TextInjector.swift \
    macos/Sources/System/AppState.swift \
    macos/Sources/System/ModeShortcut.swift \
    macos/Sources/System/SingleInstance.swift \
    -L "rust/target/$triple/release" -lrustkey_ffi \
    -framework AppKit -framework ApplicationServices -framework Carbon -framework CoreGraphics -framework SwiftUI \
    -o "$slices/Rustkey-$arch"
done

app="Rustkey.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp macos/Info.plist "$app/Contents/Info.plist"
cp macos/Resources/Rustkey.icns "$app/Contents/Resources/Rustkey.icns"
for badge in en vi-telex vi-vni; do
    cp "macos/Assets/rustkey-badge-$badge.svg" "$app/Contents/Resources/StatusBadge-$badge.svg"
done
cp LICENSE ATTRIBUTION.md "$app/Contents/Resources/"
cp -R macos/Resources/en.lproj macos/Resources/vi.lproj "$app/Contents/Resources/"
# About opens them in TextEdit; read-only keeps a stray edit out of the sealed bundle.
chmod 444 "$app/Contents/Resources/LICENSE" "$app/Contents/Resources/ATTRIBUTION.md"
lipo -create "$slices/Rustkey-arm64" "$slices/Rustkey-x86_64" -o "$app/Contents/MacOS/Rustkey"
rm -rf "$slices"

./scripts/sign.sh "$app"
echo "Built $app"
