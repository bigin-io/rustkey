#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

cargo build --release --manifest-path rust/ffi/Cargo.toml > /dev/null 2>&1
binary="$(mktemp "${TMPDIR:-/tmp}/rustkey-app-list-tests.XXXXXX")"
trap 'rm -f "$binary"' EXIT
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Sources/App/AboutNotices.swift \
  macos/Sources/App/SettingsView.swift \
  macos/Sources/App/UpdateCheck.swift \
  macos/Tests/AppListTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$binary"
"$binary"
