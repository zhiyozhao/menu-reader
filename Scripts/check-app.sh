#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"
PROJECT="$ROOT/MenuReader.xcodeproj"
DERIVED_DATA="$ROOT/.build/xcode-check"
PACKAGES="$ROOT/.build/xcode-check-packages"

xcodegen generate --spec project.yml >/dev/null
RESOLVED="$PROJECT/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
mkdir -p "$(dirname "$RESOLVED")"
cp Package.resolved "$RESOLVED"

xcodebuild -project "$PROJECT" -scheme MenuReader -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath "$DERIVED_DATA" \
  -clonedSourcePackagesDirPath "$PACKAGES" \
  -disableAutomaticPackageResolution \
  -onlyUsePackageVersionsFromResolvedFile \
  ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build
cmp Package.resolved "$RESOLVED"
