#!/bin/sh
# Build and sign the native macOS app. SwiftPM remains the test builder;
# Xcode owns the app bundle and generated Bundle.module resource accessors.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"

command -v xcodegen >/dev/null 2>&1 || {
    echo "error: XcodeGen 2.48+ is required" >&2
    exit 1
}

APP="$ROOT/.build/MenuReader.app"
DERIVED_DATA="$ROOT/.build/xcode"
PACKAGES="$ROOT/.build/xcode-packages"
PROJECT="$ROOT/MenuReader.xcodeproj"

rm -rf "$APP"
xcodegen generate --spec project.yml >/dev/null

RESOLVED="$PROJECT/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
mkdir -p "$(dirname "$RESOLVED")"
cp Package.resolved "$RESOLVED"

echo "==> xcodebuild Release (Universal, unsigned build)"
xcodebuild -project "$PROJECT" -scheme MenuReader -configuration Release \
    -destination 'platform=macOS' \
    -derivedDataPath "$DERIVED_DATA" \
    -clonedSourcePackagesDirPath "$PACKAGES" \
    -disableAutomaticPackageResolution \
    -onlyUsePackageVersionsFromResolvedFile \
    ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build

cmp Package.resolved "$RESOLVED"
rm -rf "$APP"
ditto "$DERIVED_DATA/Build/Products/Release/MenuReader.app" "$APP"
cp LICENSE "$APP/Contents/Resources/LICENSE.txt"
cp Sources/MenuReader/Resources/KeyboardShortcuts-LICENSE.txt \
    "$APP/Contents/Resources/KeyboardShortcuts-LICENSE.txt"

if ! security find-certificate -c "DEV X" >/dev/null 2>&1; then
    echo "error: DEV X signing certificate not found" >&2
    exit 1
fi

echo '==> codesign --force --sign "DEV X"'
for bundle in "$APP/Contents/Resources/"*.bundle; do
    [ -e "$bundle" ] || continue
    codesign --force --sign "DEV X" --timestamp=none "$bundle" >/dev/null
done
codesign --force --sign "DEV X" --timestamp=none "$APP" >/dev/null
codesign --verify --deep --strict "$APP"
codesign -dvv "$APP" 2>&1 | grep -q 'Authority=DEV X'

echo "built $APP"
