#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

binary="$(mktemp "${TMPDIR:-/tmp}/rustkey-login-item-tests.XXXXXX")"
review="$(mktemp "${TMPDIR:-/tmp}/rustkey-login-item-review-tests.XXXXXX")"
trap 'rm -f "$binary" "$review"' EXIT

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Tests/LoginItemTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$binary"
"$binary"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Sources/App/AboutNotices.swift \
  macos/Sources/App/SettingsView.swift \
  macos/Sources/App/UpdateCheck.swift \
  macos/Tests/LoginItemReviewTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$review"
"$review"
