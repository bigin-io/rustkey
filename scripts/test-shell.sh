#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

strategy="$(mktemp "${TMPDIR:-/tmp}/rustkey-strategy-tests.XXXXXX")"
menu="$(mktemp "${TMPDIR:-/tmp}/rustkey-menu-tests.XXXXXX")"
settings="$(mktemp "${TMPDIR:-/tmp}/rustkey-settings-tests.XXXXXX")"
updates="$(mktemp "${TMPDIR:-/tmp}/rustkey-update-tests.XXXXXX")"
modes="$(mktemp "${TMPDIR:-/tmp}/rustkey-app-mode-tests.XXXXXX")"
learned="$(mktemp "${TMPDIR:-/tmp}/rustkey-learned-tests.XXXXXX")"
watchdog="$(mktemp "${TMPDIR:-/tmp}/rustkey-watchdog-tests.XXXXXX")"
single="$(mktemp "${TMPDIR:-/tmp}/rustkey-single-instance-tests.XXXXXX")"
layout="$(mktemp "${TMPDIR:-/tmp}/rustkey-key-layout-tests.XXXXXX")"
notices="$(mktemp "${TMPDIR:-/tmp}/rustkey-about-notices-tests.XXXXXX")"
methods="$(mktemp "${TMPDIR:-/tmp}/rustkey-input-method-tests.XXXXXX")"
language="$(mktemp "${TMPDIR:-/tmp}/rustkey-interface-language-tests.XXXXXX")"
abbreviations="$(mktemp "${TMPDIR:-/tmp}/rustkey-abbreviations-tests.XXXXXX")"
capitalize="$(mktemp "${TMPDIR:-/tmp}/rustkey-capitalize-tests.XXXXXX")"
switch="$(mktemp "${TMPDIR:-/tmp}/rustkey-switch-shortcut-tests.XXXXXX")"
shortcutSettings="$(mktemp "${TMPDIR:-/tmp}/rustkey-shortcut-settings-tests.XXXXXX")"
trap 'rm -f "$strategy" "$menu" "$settings" "$updates" "$modes" "$learned" "$watchdog" "$single" "$layout" "$notices" "$methods" "$language" "$abbreviations" "$capitalize" "$switch" "$shortcutSettings"' EXIT

swiftc -O macos/Sources/Input/InjectionStrategy.swift macos/Tests/InjectionStrategyTests.swift -o "$strategy"
"$strategy"

swiftc -O macos/Sources/Input/TapWatchdog.swift macos/Tests/TapWatchdogTests.swift -o "$watchdog"
"$watchdog"

cargo build --release --manifest-path rust/ffi/Cargo.toml
swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Tests/MenuTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$menu"
"$menu"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Sources/App/AboutNotices.swift \
  macos/Sources/App/SettingsView.swift \
  macos/Sources/App/UpdateCheck.swift \
  macos/Tests/SettingsWindowTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$settings"
"$settings"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Sources/App/AboutNotices.swift \
  macos/Sources/App/SettingsView.swift \
  macos/Sources/App/UpdateCheck.swift \
  macos/Tests/UpdateCheckTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$updates"
"$updates"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Sources/App/AboutNotices.swift \
  macos/Sources/App/SettingsView.swift \
  macos/Sources/App/UpdateCheck.swift \
  macos/Tests/InterfaceLanguageTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework AppKit -framework SwiftUI \
  -o "$language"
"$language" all

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Tests/AppModesTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -framework CoreGraphics \
  -o "$modes"
"$modes"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Tests/LearnedWordsTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$learned"
"$learned"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Tests/AbbreviationsTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$abbreviations"
"$abbreviations" all

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Tests/CapitalizeTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$capitalize"
"$capitalize"

swiftc -O macos/Sources/System/ModeShortcut.swift macos/Tests/SwitchShortcutTests.swift -o "$switch"
"$switch"

swiftc -O \
  -import-objc-header macos/Sources/Bridge/vietkey.h \
  macos/Sources/System/AppState.swift \
  macos/Sources/System/ModeShortcut.swift \
  macos/Sources/App/MenuContent.swift \
  macos/Tests/ShortcutSettingsTests.swift \
  -L rust/target/release -lrustkey_ffi \
  -o "$shortcutSettings"
"$shortcutSettings"

sh ./scripts/test-login-item.sh
sh ./scripts/test-app-list.sh
swiftc -O -import-objc-header macos/Sources/Bridge/vietkey.h macos/Sources/System/AppState.swift macos/Sources/System/ModeShortcut.swift macos/Tests/InputMethodTests.swift -L rust/target/release -lrustkey_ffi -o "$methods"
"$methods"

swiftc -O macos/Sources/App/AboutNotices.swift macos/Tests/AboutNoticesTests.swift -o "$notices"
"$notices"
sh ./scripts/test-notices.sh
sh ./scripts/test-localization.sh

swiftc -O macos/Sources/Input/KeyLayout.swift macos/Tests/KeyLayoutTests.swift -framework Carbon -o "$layout"
"$layout"
swiftc -O macos/Sources/Input/KeyLayout.swift macos/Tests/KeyLayoutReviewTests.swift -framework Carbon -o "$layout"
"$layout"

swiftc -O macos/Sources/System/SingleInstance.swift macos/Tests/SingleInstanceTests.swift -o "$single"
"$single"
swiftc -O macos/Sources/System/SingleInstance.swift macos/Tests/SingleInstanceOrderTests.swift -o "$single"
"$single"

sh ./scripts/test-globe.sh

sh ./scripts/test-menu-icon.sh

sh ./scripts/test-signing.sh
sh ./scripts/test-staple.sh
sh ./scripts/test-ffi-unit-repeat.sh

sh ./scripts/test-universal.sh

sh ./scripts/test-release.sh
