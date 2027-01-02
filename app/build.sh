#!/bin/bash
# build/의 앱과 내려받기용 zip을 만든다.
# 사용법: build.sh           배포할 앱(인증서가 필요 없는 임시 서명)
#         build.sh release   Developer ID 인증서와 notarytool 인증 정보가 있을 때만: 서명과 Apple 공증
#         build.sh images    AppIcon.png로 아이콘을 만들고 README 그림을 다시 그린다
set -euo pipefail
NAME=BatteryZoo    # 앱 이름. 바꾸면 README와 Text.swift도 고친다.
VERSION=0.1.1
NOTARY_PROFILE=keep-awake    # xcrun notarytool store-credentials로 저장한 이름
cd "$(dirname "$0")"
OUT="$(cd .. && pwd)/build"
APP="$OUT/$NAME.app"
MODE=${1:-local}
mkdir -p "$OUT"

if [ "$MODE" = images ]; then
  T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
  mkdir "$T/icon.iconset"
  swiftc -swift-version 6 -default-isolation MainActor Text.swift History.swift Animal.swift Motion.swift make-images.swift -o "$T/make-images"
  (cd "$T" && ./make-images)
  for SIZE in 16 32 128 256 512; do
    sips -z $SIZE $SIZE AppIcon.png --out "$T/icon.iconset/icon_${SIZE}x$SIZE.png" >/dev/null
    sips -z $((SIZE * 2)) $((SIZE * 2)) AppIcon.png --out "$T/icon.iconset/icon_${SIZE}x$SIZE@2x.png" >/dev/null
  done
  iconutil -c icns "$T/icon.iconset" -o AppIcon.icns
  cp "$T/animals.gif" animals.gif
  exit
fi

SIGN=-
if [ "$MODE" = release ]; then
  SIGN=$(security find-identity -v -p codesigning | awk '/Developer ID Application/{print $2; exit}')
  [ -n "$SIGN" ] || { echo "Developer ID Application 인증서가 없습니다." >&2; exit 1; }
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp AppIcon.icns ../skills/keep-awake/scripts/keep-awake.sh "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>io.github.zaehorang.BatteryZoo</string>
<key>CFBundleName</key><string>$NAME</string>
<key>CFBundleExecutable</key><string>$NAME</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>ko</string><string>ja</string><string>zh-Hans</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
for ARCH in arm64 x86_64; do
  swiftc -O -swift-version 6 -default-isolation MainActor -target $ARCH-apple-macosx14.0 \
    main.swift App.swift Panel.swift PanelView.swift StageCard.swift History.swift HistoryList.swift Text.swift Animal.swift Motion.swift -o "$OUT/$NAME-$ARCH"
done
lipo -create "$OUT/$NAME"-{arm64,x86_64} -output "$APP/Contents/MacOS/$NAME"
rm "$OUT/$NAME"-{arm64,x86_64}

ZIP="$OUT/$NAME.zip"    # 최신 버전 내려받기 주소가 바뀌지 않게 이름에 버전을 넣지 않는다.
if [ "$MODE" = release ]; then
  codesign --force --options runtime --timestamp --sign "$SIGN" "$APP"
  ditto -c -k --norsrc --noextattr --keepParent "$APP" "$ZIP"
  xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP"
  spctl --assess --type execute -v "$APP"
else
  codesign --force --sign "$SIGN" "$APP"
fi
rm -f "$ZIP"
ditto -c -k --norsrc --noextattr --keepParent "$APP" "$ZIP"
echo "$ZIP"
