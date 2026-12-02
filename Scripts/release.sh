#!/bin/sh
# Build a relocatable local release and package it as a drag-install DMG.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
VERSION=1.0
STAGE=$(mktemp -d "/tmp/menu-reader-release-${VERSION}.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT INT TERM

/usr/bin/rsync -a \
    --exclude .git \
    --exclude .build \
    --exclude build \
    --exclude Artifacts \
    --exclude .swiftpm \
    --exclude '*.xcodeproj' \
    --exclude .local \
    --exclude '.env*' \
    "$ROOT/" "$STAGE/"

(cd "$STAGE" && Scripts/build-app.sh)

APP="$STAGE/.build/MenuReader.app"
BINARY="$APP/Contents/MacOS/MenuReader"
Scripts/verify-release-strings.sh "$BINARY"
codesign --verify --deep --strict "$APP"
codesign -dvv "$APP" 2>&1 | grep -q 'Authority=DEV X'
cmp LICENSE "$APP/Contents/Resources/LICENSE.txt"
cmp Sources/MenuReader/Resources/KeyboardShortcuts-LICENSE.txt \
    "$APP/Contents/Resources/KeyboardShortcuts-LICENSE.txt"

ARCHS=$(lipo -archs "$BINARY")
case " $ARCHS " in
    *' arm64 '* ) : ;;
    * ) echo "error: arm64 missing from $ARCHS" >&2; exit 1 ;;
esac
case " $ARCHS " in
    *' x86_64 '* ) : ;;
    * ) echo "error: x86_64 missing from $ARCHS" >&2; exit 1 ;;
esac

# Resource verification never launches MenuReader: it is a menu-bar app and
# must not appear in the user's menu bar during packaging.
RESOURCE_DIR="$APP/Contents/Resources"
RESOURCE_BUNDLE=$(find "$RESOURCE_DIR" -maxdepth 1 -type d -name '*KeyboardShortcuts*.bundle' -print -quit)
[ -n "$RESOURCE_BUNDLE" ] || { echo 'error: KeyboardShortcuts resource bundle missing' >&2; exit 1; }
[ -f "$RESOURCE_BUNDLE/Contents/Resources/en.lproj/Localizable.strings" ] || {
    echo "error: KeyboardShortcuts localization resource missing" >&2
    exit 1
}

mkdir -p "$ROOT/.build"
rm -rf "$ROOT/.build/MenuReader.app"
ditto "$APP" "$ROOT/.build/MenuReader.app"

# Hide the stage build tree to prove resources are inside the relocated app.
mv "$STAGE/.build" "$STAGE/.build-hidden"
HIDDEN_RESOURCE_DIR="$ROOT/.build/MenuReader.app/Contents/Resources"
HIDDEN_RESOURCE_BUNDLE=$(find "$HIDDEN_RESOURCE_DIR" -maxdepth 1 -type d -name '*KeyboardShortcuts*.bundle' -print -quit)
[ -n "$HIDDEN_RESOURCE_BUNDLE" ]
/usr/bin/swift -e '
import Foundation
let path = CommandLine.arguments[1]
guard let bundle = Bundle(path: path) else {
    fatalError("cannot load relocated KeyboardShortcuts resource bundle")
}
let value = bundle.localizedString(forKey: "record_shortcut", value: "__missing__", table: "Localizable")
guard value != "__missing__", value != "record_shortcut" else {
    fatalError("cannot read relocated KeyboardShortcuts localization")
}
print("relocated resource load OK: \(value)")
' "$HIDDEN_RESOURCE_BUNDLE"

ARTIFACTS="$ROOT/Artifacts"
DMG_STAGE="$ARTIFACTS/release-dmg"
DMG="$ARTIFACTS/MenuReader-${VERSION}.dmg"
rm -rf "$DMG_STAGE" "$DMG"
mkdir -p "$DMG_STAGE"
ditto "$ROOT/.build/MenuReader.app" "$DMG_STAGE/MenuReader.app"
ln -s /Applications "$DMG_STAGE/Applications"
cp "$ROOT/packaging/install-instructions.txt" "$ARTIFACTS/安装说明.txt"
hdiutil create -volname MenuReader -srcfolder "$DMG_STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$DMG_STAGE"

echo "built $DMG"
