#!/bin/bash
# 가짜 pmset·sudo·launchctl로 스크립트를 시험한다. 실제 맥 설정은 건드리지 않는다.
set -u
SRC="$(cd "$(dirname "$0")/.." && pwd)/skills/keep-awake/scripts/keep-awake.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export T HOME="$T/home"
mkdir -p "$T/bin" "$T/app" "$HOME"
S="$T/app/keep-awake.sh"; STATE="$HOME/.local/state/keep-awake"

cat > "$T/bin/pmset" <<'M'
#!/bin/bash
case "$*" in
  "-g") echo " SleepDisabled $(cat "$T/flag")" ;;
  "-g batt") echo "Now drawing from '$(cat "$T/power") Power'"; echo " -InternalBattery-0	$(cat "$T/charge")%; x" ;;
  "-a disablesleep "[01]) echo "$3" > "$T/flag" ;;
  sleepnow) echo sleepnow >> "$T/log" ;;
esac
M
cat > "$T/bin/sudo" <<'M'
#!/bin/bash
[ "$1" = -n ] && [ -f "$T/allowed" ] || exit 1
shift; "$@"
M
cat > "$T/bin/launchctl" <<'M'
#!/bin/bash
case "$1" in print) [ -f "$T/loaded" ] ;; bootstrap) touch "$T/loaded" ;; bootout) rm -f "$T/loaded" ;; esac
M
cat > "$T/bin/osascript" <<'M'
#!/bin/bash
echo "$*" > "$T/admin"
M
cat > "$T/bin/ioreg" <<'M'
#!/bin/bash
echo "\"AppleClamshellState\" = $(cat "$T/lid")"; echo '"AppleClamshellCausesSleep" = Yes'
M
printf '#!/bin/bash\n' > "$T/bin/sleep"
chmod +x "$T/bin"/*
sed -E "s#(/usr/bin|/usr/sbin|/bin)/(pmset|sudo|launchctl|osascript|ioreg|sleep)#$T/bin/\2#g" "$SRC" > "$S"
if sed "s#$T/bin/##g" "$S" | grep -qE '(/usr/s?bin|/bin)/(pmset|sudo|launchctl|osascript)'; then echo "가짜로 바꾸지 못한 명령이 있습니다."; exit 1; fi

fails=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi; }
reset() {
  rm -rf "$HOME"; mkdir "$HOME"; rm -f "$T/loaded" "$T/log" "$T/admin"; touch "$T/allowed"
  echo 0 > "$T/flag"; echo AC > "$T/power"; echo 80 > "$T/charge"; echo No > "$T/lid"
}
run() { out=$(/bin/bash "$S" "$@" 2>&1); code=$?; }
tick() { /bin/bash "$STATE/keep-awake.sh" tick; }
on_now() { [ "$(cat "$T/flag")" = 1 ]; }

reset; rm "$T/allowed"; run on
ok "허용이 없으면 3을 돌려주고 켜지 않는다" '[ $code = 3 ] && ! on_now && [ ! -f "$STATE/active" ] && [ ! -f "$T/loaded" ]'
run setup
ok "setup은 사용자 번호로 두 명령만 허용한다" 'grep -q "#$(id -u) ALL=(root) NOPASSWD:.*disablesleep 0,.*disablesleep 1.*visudo -cf" "$T/admin"'
reset; run on
ok "켜면 켜짐을 알린다" '[ $code = 0 ] && on_now && [[ "$out" == 켜짐:* ]]'
ok "자동 꺼짐은 앱 밖의 사본을 실행한다" 'grep -q "$STATE/keep-awake.sh" "$HOME/Library/LaunchAgents/local.keep-awake.plist"'
echo "1 20 $(date +%s)" > "$STATE/active"; tick
ok "충전 중에는 시간이 지나도 켜져 있다" on_now
echo Battery > "$T/power"; echo $(( $(date +%s) - 5 )) > "$STATE/unplugged"; echo Yes > "$T/lid"
mv "$S" "$S.moved"; tick; mv "$S.moved" "$S"
ok "앱을 지워도 배터리 시간이 지나면 꺼진다" '! on_now && [ ! -f "$STATE/active" ] && [ ! -f "$T/loaded" ]'
ok "덮인 채 꺼지면 맥을 재운다" 'grep -q sleepnow "$T/log"'
reset; echo Battery > "$T/power"; run on; echo 21 > "$T/charge"; tick
ok "배터리 하한보다 높으면 켜져 있다" on_now
echo 20 > "$T/charge"; tick
ok "배터리 하한이 되면 꺼진다" '! on_now'
run on
ok "배터리가 이미 하한이면 켜지 않는다" '[ $code != 0 ] && ! on_now'
reset; run on; echo Battery > "$T/power"; tick; first=$(cat "$STATE/unplugged"); echo AC > "$T/power"; tick
ok "다시 충전하면 시간을 처음부터 센다" '[ -n "$first" ] && [ ! -f "$STATE/unplugged" ] && on_now'
run off
ok "끄면 꺼짐을 알리고 자동 실행을 없앤다" '[[ "$out" == 꺼짐:* ]] && ! on_now && [ ! -f "$T/loaded" ]'
echo 1 > "$T/flag"; run status
ok "자동 꺼짐 없이 켜져 있으면 주의를 알린다" '[[ "$out" == 주의:* ]]'
run uninstall
ok "uninstall은 끄고 허용과 상태를 지운다" '! on_now && grep -q "rm -f /etc/sudoers.d/keep-awake" "$T/admin" && [ ! -d "$STATE" ]'
reset; run on 5x
ok "잘못된 시간은 거부한다" '[ $code = 1 ] && ! on_now'

[ $fails = 0 ] && echo "모두 통과" || { echo "$fails개 실패"; exit 1; }
