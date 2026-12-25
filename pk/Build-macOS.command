#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/Practive"
build="$(mktemp -d "${TMPDIR:-/tmp}/Prolet.XXXXXXXX")"
trap 'rm -rf "$build"' EXIT
mkdir -p ../dist "$build/root"
swiftc Practive/Order.swift Tools/main.swift -o "$build/check"
"$build/check"
xcodebuild -quiet -destination "generic/platform=macOS" -project Practive.xcodeproj -scheme Practive -configuration Release \
    -derivedDataPath "$HOME/Library/Developer/Xcode/DerivedData/ProletPractice" \
    CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
    build
app="$build/root/Prolet.app"
ditto "$HOME/Library/Developer/Xcode/DerivedData/ProletPractice/Build/Products/Release/Prolet.app" "$app"
codesign --verify --strict --deep "$app"
pkgbuild --root "$build/root" --identifier yaroslavstrelkov.Practive.pkg --version "$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")" \
    --install-location /Applications --scripts Scripts "$build/Prolet.pkg"
ditto "$app" ../dist/Prolet.app
cp "$build/Prolet.pkg" ../dist/Prolet.pkg
echo "Готово — папка pk/dist"
