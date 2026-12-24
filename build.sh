#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

architecture="$(uname -m)"
mkdir -p build
staging="$(mktemp -d "$PWD/build/staging.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
app="$staging/Keyboard Layout Fix.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/Info.plist"

xcrun swiftc -swift-version 5 -target "$architecture-apple-macos13.0" -O \
    -module-cache-path "$PWD/build/module-cache" \
    Sources/*.swift -o "$app/Contents/MacOS/KeyboardLayoutFix"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
destination="$PWD/build/Keyboard Layout Fix.app"
if [[ -d "$destination" ]]; then
    mv "$destination" "$staging/previous.app"
fi
if ! mv "$app" "$destination"; then
    if [[ -d "$staging/previous.app" ]]; then
        mv "$staging/previous.app" "$destination"
    fi
    exit 1
fi
printf '%s\n' "$destination"
