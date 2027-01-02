#!/bin/bash
# build/의 앱과 내려받기용 zip을 만든다.
# 사용법: build.sh           배포할 앱(인증서가 필요 없는 임시 서명)
#         build.sh release   Xcode에 개발자 계정으로 로그인했을 때만: 서명과 Apple 공증
#         build.sh images    AppIcon.png로 아이콘을 만들고 README 그림을 다시 그린다
set -euo pipefail
NAME=BatteryZoo    # 앱 이름. 바꾸면 README와 Text.swift도 고친다.
VERSION=0.1.1
TEAM=LYC8XX4ZNC    # 공증에 쓰는 Apple 개발자 팀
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
codesign --force --options runtime --sign - "$APP"
if [ "$MODE" = release ]; then    # 인증서와 암호 없이 Xcode에 로그인한 계정으로 서명하고 공증한다.
  T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
  ARCHIVE="$T/$NAME.xcarchive"
  mkdir -p "$ARCHIVE/Products/Applications"
  ditto "$APP" "$ARCHIVE/Products/Applications/$NAME.app"
  plutil -create xml1 "$ARCHIVE/Info.plist"
  plutil -insert ArchiveVersion -integer 2 "$ARCHIVE/Info.plist"
  plutil -insert Name -string "$NAME" "$ARCHIVE/Info.plist"
  plutil -insert SchemeName -string "$NAME" "$ARCHIVE/Info.plist"
  plutil -insert CreationDate -date "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$ARCHIVE/Info.plist"
  plutil -insert ApplicationProperties -json "{\"ApplicationPath\":\"Applications/$NAME.app\",\"Architectures\":[\"arm64\",\"x86_64\"],\"CFBundleIdentifier\":\"io.github.zaehorang.BatteryZoo\",\"CFBundleShortVersionString\":\"$VERSION\",\"CFBundleVersion\":\"$VERSION\",\"SigningIdentity\":\"\",\"Team\":\"$TEAM\"}" "$ARCHIVE/Info.plist"
  echo "{\"method\":\"developer-id\",\"destination\":\"upload\",\"signingStyle\":\"automatic\",\"teamID\":\"$TEAM\"}" | plutil -convert xml1 -o "$T/options.plist" -
  xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$T/upload" -exportOptionsPlist "$T/options.plist" -allowProvisioningUpdates
  TRIES=0    # Apple의 확인은 보통 몇 분 걸린다.
  until xcodebuild -exportNotarizedApp -archivePath "$ARCHIVE" -exportPath "$T/notarized"; do
    TRIES=$((TRIES + 1)); [ $TRIES -lt 40 ] || { echo "공증이 끝나지 않았습니다." >&2; exit 1; }
    sleep 30
  done
  rm -rf "$APP"
  ditto "$T/notarized/$NAME.app" "$APP"
  xcrun stapler validate "$APP"
  spctl --assess --type execute -v "$APP"
fi
rm -f "$ZIP"
ditto -c -k --norsrc --noextattr --keepParent "$APP" "$ZIP"
echo "$ZIP"
