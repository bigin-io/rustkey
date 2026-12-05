#!/bin/sh
# The Vietnamese interface: the copy in each language, the string table's
# coverage of the sources, and the built bundle. Usage: [vi|en|coverage|bundle]
set -eu
cd "$(dirname "$0")/.."

table=macos/Resources/vi.lproj/Localizable.strings
dir=rust/target/l10n

# The test binary sits beside both tables, as the app's code sits beside its Resources.
build_tests() {
    cargo build --release --locked --quiet --manifest-path rust/ffi/Cargo.toml
    mkdir -p "$dir/vi.lproj" "$dir/en.lproj"
    cp "$table" "$dir/vi.lproj/"
    cp macos/Resources/en.lproj/Localizable.strings "$dir/en.lproj/"
    swiftc -O \
        -import-objc-header macos/Sources/Bridge/vietkey.h \
        macos/Sources/System/AppState.swift \
        macos/Sources/System/ModeShortcut.swift \
        macos/Sources/App/MenuContent.swift \
        macos/Sources/App/AboutNotices.swift \
        macos/Sources/App/SettingsView.swift \
        macos/Sources/App/UpdateCheck.swift \
        macos/Tests/LocalizationTests.swift \
        -L rust/target/release -lrustkey_ffi \
        -framework AppKit -framework SwiftUI \
        -o "$dir/localization-tests"
}

vi() {
    build_tests
    "$dir/localization-tests" vi -AppleLanguages '(vi)'
}

en() {
    build_tests
    "$dir/localization-tests" en -AppleLanguages '(en)'
    "$dir/localization-tests" en -AppleLanguages '(fr)'
}

# Every key the sources look up (SwiftUI literals, with `\(…)` as `%@`, and
# NSLocalizedString keys) has a Vietnamese entry, and every entry is used.
coverage() {
    plutil -lint -s "$table" || {
        echo "$table does not parse"
        exit 1
    }
    tmp="$(mktemp -d "${TMPDIR:-/tmp}/rustkey-l10n.XXXXXX")"
    trap 'rm -rf "$tmp"' EXIT
    literal='"(([^"\\]|\\.)*)"'
    {
        grep -hoE "(Text|Button|Toggle|Picker|Section|LabeledContent|Link|TextField)\\($literal" macos/Sources/*/*.swift |
            sed -E 's/^[A-Za-z]+\("//; s/"$//; s/\\\([^)]*\)/%@/g'
        grep -hoE "\\.(accessibilityLabel|accessibilityHint|help)\\($literal" macos/Sources/*/*.swift |
            sed -E 's/^\.[A-Za-z]+\("//; s/"$//; s/\\\([^)]*\)/%@/g'
        grep -hoE "NSLocalizedString\\($literal" macos/Sources/*/*.swift |
            sed -E 's/^NSLocalizedString\("//; s/"$//'
    } | sort -u >"$tmp/used"
    sed -nE 's/^"(([^"\\]|\\.)*)" = .*/\1/p' "$table" | sort -u >"$tmp/translated"
    missing="$(comm -23 "$tmp/used" "$tmp/translated")"
    unused="$(comm -13 "$tmp/used" "$tmp/translated")"
    [ -z "$missing" ] || {
        printf 'no Vietnamese entry for:\n%s\n' "$missing"
        exit 1
    }
    [ -z "$unused" ] || {
        printf 'Vietnamese entries the sources never use:\n%s\n' "$unused"
        exit 1
    }
    echo "localization coverage: $(wc -l <"$tmp/used" | tr -d ' ') strings, all translated"
}

bundle() {
    make app >/dev/null
    resources=Rustkey.app/Contents/Resources
    for language in en vi; do
        cmp -s "macos/Resources/$language.lproj/Localizable.strings" "$resources/$language.lproj/Localizable.strings" || {
            echo "the built bundle's $language.lproj/Localizable.strings is missing or differs from the repository's"
            exit 1
        }
        /usr/libexec/PlistBuddy -c 'Print :CFBundleLocalizations' Rustkey.app/Contents/Info.plist 2>/dev/null |
            grep -qx "    $language" || {
            echo "Info.plist does not list $language in CFBundleLocalizations"
            exit 1
        }
    done
    echo "localization bundle: en and vi"
}

case "${1:-all}" in
    vi) vi ;;
    en) en ;;
    coverage) coverage ;;
    bundle) bundle ;;
    all) vi; en; coverage; bundle ;;
    *) echo "usage: $0 [vi|en|coverage|bundle]" >&2; exit 2 ;;
esac
