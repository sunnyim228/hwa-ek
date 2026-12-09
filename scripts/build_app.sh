#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/HWAEK.app"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"

cd "$ROOT_DIR"

echo "1/4 Generating macOS AppIcon.icns..."
rm -rf "$APP_BUNDLE" "$ICONSET_DIR"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$ICONSET_DIR"

ICON_SRC="$ROOT_DIR/Sources/HWAEK/Resources/hwaek_icon.png"
swiftc -O "$ROOT_DIR/scripts/make_iconset.swift" -o "$BUILD_DIR/make_iconset"
"$BUILD_DIR/make_iconset" "$ICON_SRC" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
rm -f "$BUILD_DIR/make_iconset"
rm -rf "$ICONSET_DIR"

echo "2/4 Compiling HWAEK native ARM64 binary..."
SWIFT_FILES=$(find "$ROOT_DIR/Sources/HWAEK" -name '*.swift' | sort)
swiftc \
    -O \
    -parse-as-library \
    -target arm64-apple-macosx14.0 \
    -framework AppKit \
    -framework SwiftUI \
    -framework QuickLookThumbnailing \
    -framework CoreServices \
    -framework IOKit \
    $SWIFT_FILES \
    -o "$APP_BUNDLE/Contents/MacOS/HWAEK"

chmod +x "$APP_BUNDLE/Contents/MacOS/HWAEK"

echo "3/4 Assembling HWAEK.app bundle..."
cp "$ROOT_DIR/Sources/HWAEK/Resources/"*.png "$APP_BUNDLE/Contents/Resources/"

cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>ko</string>
    <key>CFBundleDisplayName</key>
    <string>홱 (HWAEK)</string>
    <key>CFBundleExecutable</key>
    <string>HWAEK</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.hwaek.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>HWAEK</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSDesktopFolderUsageDescription</key>
    <string>바탕화면의 오래된 캡쳐와 임시 파일을 안전하게 찾아 정리하기 위해 접근해요.</string>
    <key>NSDocumentsFolderUsageDescription</key>
    <string>문서 폴더의 오래된 대용량 파일을 찾아 보여드리기 위해 접근해요.</string>
    <key>NSDownloadsFolderUsageDescription</key>
    <string>다운로드 폴더의 설치 끝난 dmg와 오래된 파일을 찾아 정리하기 위해 접근해요.</string>
</dict>
</plist>
EOF

echo "4/4 Ad-hoc signing HWAEK.app..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "Done! App bundle ready at: $APP_BUNDLE"
du -sh "$APP_BUNDLE"
