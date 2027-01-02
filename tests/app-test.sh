#!/bin/bash
# 앱의 패널과 움직임을 시험한다. 가짜 스크립트를 쓰므로 실제 잠자기 설정은 건드리지 않는다.
# 화면이 켜져 있어야 하고, 약 30초 동안 메뉴 막대에 동물이 하나 더 보인다.
# 그동안 다른 곳을 누르면 패널이 닫혀 실패할 수 있다.
set -euo pipefail
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"; defaults delete keep-awake.test >/dev/null 2>&1 || true' EXIT
APP="$T/Test.app"; export S="$T/home/.local/state/keep-awake"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$S"
cat > "$APP/Contents/Resources/keep-awake.sh" <<'M'
say() { if [ "$KEEP_AWAKE_LANG" = ko ]; then echo "$1"; else echo "$2"; fi; }
case "$1" in
  setup) [ -f "$S/refuse" ] && { echo "승인되지 않았습니다." >&2; exit 4; }; touch "$S/allowed"; exit ;;
  on) [ -f "$S/allowed" ] || { echo "setup을 먼저 실행하세요."; exit 3; }
      echo "14400 20 $(date +%s)" > "$S/active"; echo "$(date +%s) on" >> "$S/history"; rm -f "$S/until-done"; [ "${2:-}" = --until-done ] && touch "$S/until-done" ;;
  until-done) if [ "${2:-}" = off ]; then rm -f "$S/until-done"; else touch "$S/until-done"; fi ;;
  when-hot) if [ "$2" = off ]; then touch "$S/hot-ok"; else rm -f "$S/hot-ok"; fi; exit ;;
  off) [ -f "$S/stuck" ] && { echo "실패"; exit 1; }; rm -f "$S/active" "$S/until-done"; echo "$(date +%s) off manual" >> "$S/history" ;;
esac
ACTIVE=; [ -f "$S/active" ] && ACTIVE=1
[ "$1" = status ] && [ -f "$S/slow" ] && sleep 1
if [ -f "$S/broken" ]; then say "주의: 자동 꺼짐이 작동하지 않습니다." "Warning: Not working."
elif [ "$ACTIVE" ]; then
  say "켜짐: 충전 중이라 끌 때까지 계속 작동합니다." "On: Plugged in."
  [ -f "$S/until-done" ] && say "작업이 끝나면 끄기: 작업이 시작되기를 기다립니다." "Off when work ends: Waiting for work to start."
else say "꺼짐: 외장 모니터 없이 덮으면 잠듭니다." "Off: Sleeps when closed."; fi
echo "Now drawing from 'AC Power'"
M
/usr/libexec/PlistBuddy -c "Add CFBundleIdentifier string keep-awake.test" -c "Add CFBundleExecutable string Test" \
  -c "Add CFBundlePackageType string APPL" -c "Add CFBundleDevelopmentRegion string en" \
  -c "Add CFBundleLocalizations array" -c "Add CFBundleLocalizations:0 string en" -c "Add CFBundleLocalizations:1 string ko" \
  -c "Add CFBundleLocalizations:2 string ja" -c "Add CFBundleLocalizations:3 string zh-Hans" "$APP/Contents/Info.plist" >/dev/null
cp tests/AppTest.swift "$T/main.swift"
swiftc -O -swift-version 6 -default-isolation MainActor app/App.swift app/Panel.swift app/PanelView.swift app/StageCard.swift app/History.swift app/HistoryList.swift app/Text.swift app/Animal.swift app/Motion.swift "$T/main.swift" -o "$APP/Contents/MacOS/Test"
export CFFIXED_USER_HOME="$T/home"
"$APP/Contents/MacOS/Test" -AppleLanguages "(fr)"    # 지원하지 않는 언어면 영어
for L in ja zh-Hans; do rm -f "$S"/*; "$APP/Contents/MacOS/Test" -AppleLanguages "($L)"; done
rm -f "$S"/*
"$APP/Contents/MacOS/Test" -AppleLanguages "(ko)"
