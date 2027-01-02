#!/bin/bash
# 가짜 pmset·sudo·launchctl로 스크립트를 시험한다. 실제 맥 설정은 건드리지 않는다.
set -u
SRC="$(cd "$(dirname "$0")/.." && pwd)/skills/keep-awake/scripts/keep-awake.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export T HOME="$T/home" KEEP_AWAKE_LANG=ko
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
case "$1" in print) cat "$T/loaded" 2>/dev/null ;; bootstrap) cp "$3" "$T/loaded" ;; bootout) rm -f "$T/loaded" ;; esac
M
cat > "$T/bin/osascript" <<'M'
#!/bin/bash
echo "$*" > "$T/admin"
[ -f "$T/refuse" ] || exit 0
cat "$T/refuse" >&2; exit 1
M
cat > "$T/bin/ioreg" <<'M'
#!/bin/bash
echo "\"AppleClamshellState\" = $(cat "$T/lid")"; echo '"AppleClamshellCausesSleep" = Yes'
M
printf '#!/bin/bash\n' > "$T/bin/sleep"
cat > "$T/bin/sysctl" <<'M'
#!/bin/bash
[ "$2" = kern.sleeptime ] && n=1 || n=2
echo "{ sec = $(cut -d' ' -f$n "$T/slept"), usec = 1 } Thu"
M
printf '#!/bin/bash\n[ "$1" = -axo ] && exec cat "$T/children"\ncat "$T/procs/$4" 2>/dev/null\n' > "$T/bin/ps"
printf '#!/bin/bash\ncat "$T/open" 2>/dev/null\n' > "$T/bin/lsof"
printf '#!/bin/bash\necho "$2 $(cat "$T/heat")"\n' > "$T/bin/notifyutil"
chmod +x "$T/bin"/*
sed -E "s#(/usr/bin|/usr/sbin|/bin)/(pmset|sudo|launchctl|osascript|ioreg|sleep|ps|lsof|sysctl|notifyutil)#$T/bin/\2#g" "$SRC" > "$S"
if sed "s#$T/bin/##g" "$S" | grep -qE '(/usr/s?bin|/bin)/(pmset|sudo|launchctl|osascript|ps|lsof|sysctl) '; then echo "가짜로 바꾸지 못한 명령이 있습니다."; exit 1; fi

fails=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi; }
reset() {
  rm -rf "$HOME"; mkdir "$HOME"; rm -rf "$T/loaded" "$T/log" "$T/admin" "$T/open" "$T/procs" "$T/refuse"; mkdir "$T/procs"; touch "$T/allowed"; : > "$T/children"
  echo 0 > "$T/flag"; echo AC > "$T/power"; echo 0 > "$T/heat"; echo 80 > "$T/charge"; echo No > "$T/lid"; echo "1 2" > "$T/slept"
}
run() { out=$(/bin/bash "$S" "$@" 2>&1); code=$?; }
tick() { /bin/bash "$STATE/keep-awake.sh" tick; }
on_now() { [ "$(cat "$T/flag")" = 1 ]; }

reset; rm "$T/allowed"; run on
ok "허용이 없으면 3을 돌려주고 켜지 않는다" '[ $code = 3 ] && ! on_now && [ ! -f "$STATE/active" ] && [ ! -f "$T/loaded" ]'
run setup
ok "setup은 사용자 번호로 두 명령만 허용한다" 'grep -q "#$(id -u) ALL=(root) NOPASSWD:.*disablesleep 0,.*disablesleep 1.*visudo -cf" "$T/admin"'
echo "0:97: execution error: User canceled. (-128)" > "$T/refuse"; run setup
ok "암호를 취소하면 4와 우리 안내 한 줄만 돌려준다" '[ $code = 4 ] && [ "$out" = "승인되지 않아 설정하지 않았습니다." ]'
run uninstall
ok "지우다 취소해도 우리 안내 한 줄만 보인다" '[ $code = 4 ] && [[ "$out" == "잠자기 방지는 껐지만,"* && "$out" != *$'"'\\n'"'* ]]'
echo "0:97: execution error: disk full (1)" > "$T/refuse"; run setup
ok "취소가 아닌 오류는 원문도 보여 준다" '[ $code = 1 ] && [[ "$out" == *"disk full"* ]]'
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
last() { grep -v ' slept ' "$STATE/history" 2>/dev/null | tail -n 1 | cut -d' ' -f3-; }
events() { cut -d' ' -f2 "$STATE/history" 2>/dev/null | tr '\n' ' '; }
reset; run on; echo 3 > "$T/heat"; tick
ok "열어 두면 조금 뜨거워도 켜져 있다" on_now
echo 2 > "$T/heat"; echo Yes > "$T/lid"; tick
ok "덮어도 미지근하면 켜져 있다" on_now
echo 3 > "$T/heat"; tick
ok "덮은 맥이 뜨거우면 끄고 재운다" '! on_now && [ "$(last)" = hot ] && grep -q sleepnow "$T/log" && [ ! -f "$STATE/active" ] && [ ! -f "$T/loaded" ]'
reset; run on; echo 4 > "$T/heat"; tick; run status
ok "많이 뜨거우면 열려 있어도 끈다" '! on_now && [[ "$out" == *"맥이 뜨거워 꺼짐"* ]]'
run on
ok "뜨거우면 켜지 않는다" '[ $code != 0 ] && ! on_now && [[ "$out" == "맥이 뜨거워서"* ]]'
reset; run when-hot off; run on; echo Yes > "$T/lid"; echo 3 > "$T/heat"; tick; run status
ok "뜨거우면 끄기를 끄면 덮은 맥이 뜨거워도 켜져 있다" 'on_now && [[ "$out" == 켜짐:*"뜨거우면 끄기: 꺼 두었습니다"* ]]'
echo 4 > "$T/heat"; tick
ok "그래도 아주 뜨거우면 끈다" '! on_now && [ "$(last)" = hot ]'
echo 0 > "$T/heat"; run on; run off
ok "다시 켜고 꺼도 고른 값이 남는다" '[ -f "$STATE/hot-ok" ]'
run when-hot on; run on; echo 3 > "$T/heat"; tick
ok "뜨거우면 끄기를 다시 켜면 덮은 맥이 뜨거울 때 끈다" '! on_now'
run when-hot maybe
ok "잘못 적으면 바꾸지 않는다" '[ $code != 0 ] && [ ! -f "$STATE/hot-ok" ]'
reset; run on; echo > "$T/heat"; tick
ok "열을 읽지 못하면 켜진 채로 둔다" on_now
echo Yes > "$T/lid"; echo 3 > "$T/heat"; printf '#!/bin/bash\necho 0 > "$T/heat"\n' > "$T/bin/sleep"; tick; printf '#!/bin/bash\n' > "$T/bin/sleep"
ok "끄는 사이에 식어도 재우고 정리한다" '! on_now && grep -q sleepnow "$T/log" && [ ! -f "$T/loaded" ]'
reset; run on; run off
ok "직접 끄면 그렇게 적는다" '[ "$(last)" = manual ] && [[ "$out" == *"직접 끔"* ]]'
run off
ok "이미 꺼져 있으면 이유를 바꾸지 않는다" '[ "$(last)" = manual ]'
echo Battery > "$T/power"; run on; echo 0 > "$T/flag"; run status; echo 1 > "$T/flag"
ok "다시 켠 뒤 밖에서 껐으면 지난 이유를 보여 주지 않는다" '[[ "$out" == 꺼짐:* && "$out" != *"마지막으로"* ]]'
echo 20 > "$T/charge"; tick; run status
ok "배터리 때문에 꺼지면 그렇게 적는다" '[ "$(last)" = "battery 20" ] && [[ "$out" == *"배터리 20% 이하로 꺼짐"* ]]'
echo 80 > "$T/charge"; run on 30m; echo $(( $(date +%s) - 1801 )) > "$STATE/unplugged"; tick; run status
ok "시간 때문에 꺼지면 그렇게 적는다" '[ "$(last)" = "time 1800" ] && [[ "$out" == *"0시간 30분 지나"* ]]'
run on; echo 0 > "$T/flag"; echo 10 > "$T/charge"; tick; run status
ok "밖에서 껐으면 이유를 지어내지 않는다" '[ -z "$(last)" ] && [[ "$out" != *"마지막으로"* ]]'
reset; run on; echo broken > "$STATE/active"; tick
ok "상태 파일이 깨져 꺼지면 이유를 모른다고 적는다" '! on_now && [ "$(last)" = unknown ]'

# 기록
now=$(date +%s)
reset; run on; run on; run off; run off; run on
ok "켜고 끈 것을 한 번씩만 적는다" '[ "$(events)" = "on off on " ]'
reset; run on; tick; run status
ok "켜기 전에 잠든 것은 적지 않는다" '[ "$(events)" = "on " ]'
echo "$((now - 100)) on" > "$STATE/history"; echo "$((now - 90)) $((now - 80))" > "$T/slept"; tick; tick; run status
ok "켜진 동안 잠들면 한 번 적는다" '[ "$(events)" = "on slept " ] && grep -q "^$((now - 90)) slept $((now - 80))$" "$STATE/history"'
echo "$((now - 70)) $((now - 60))" > "$T/slept"; run off
ok "끄기 직전에 잠든 것도 적는다" '[ "$(events)" = "on slept slept off " ]'
echo "$((now + 50)) $((now + 60))" > "$T/slept"; run status
echo "$((now + 70)) $((now + 80))" > "$T/slept"; run status
ok "꺼진 뒤에는 처음 잠든 것만 적고 이유는 남는다" '[ "$(events)" = "on slept slept off slept " ] && [[ "$out" == *"직접 끔"* ]]'
for i in $(seq 250); do echo "$i on"; done > "$STATE/history"; run on
ok "기록은 200줄까지만 남긴다" '[ $(wc -l < "$STATE/history") -eq 200 ]'
reset; run status
ok "켠 적이 없으면 기록을 만들지 않는다" '[ ! -e "$STATE/history" ]'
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

# 작업이 끝나면 끄기
claude() { mkdir -p "$HOME/.claude/sessions"; echo "{\"pid\":$1,\"status\":\"$2\"}" > "$HOME/.claude/sessions/$1.json"; echo /x/claude > "$T/procs/$1"; }
codex() { mkdir -p "$HOME/.codex/sessions"; echo "{\"type\":\"event_msg\",\"payload\":{\"type\":\"$1\"" >> "$HOME/.codex/sessions/a.jsonl"; printf 'p1\nn%s\n' "$HOME/.codex/sessions/a.jsonl" > "$T/open"; }
rest() { echo $(( $(date +%s) - 181 )) > "$STATE/until-done"; }    # 작업을 본 지 3분이 지난 것처럼 만든다.

reset; claude 1 idle; run on --until-done; tick
ok "작업을 아직 못 봤으면 꺼지지 않는다" 'on_now && [ ! -s "$STATE/until-done" ] && [[ "$out" == *"기다립니다"* ]]'
claude 1 busy; tick; claude 1 idle; tick
ok "작업이 끝나도 3분은 기다린다" 'on_now && [ -s "$STATE/until-done" ]'
rest; tick
ok "충전 중이어도 작업이 끝나고 3분이 지나면 꺼진다" '! on_now && [ ! -f "$STATE/until-done" ] && [ ! -f "$T/loaded" ]'
ok "작업이 끝나 꺼지면 그렇게 적는다" '[ "$(last)" = done ]'
reset; run on 2h 30 --until-done; claude 1 waiting; rest; tick
ok "Claude가 답을 기다리면 켜 둔다" 'on_now && grep -q "^7200 30 " "$STATE/active"'
rm "$T/procs/1"; rest; tick
ok "Claude가 종료되면 남은 세션 파일은 무시한다" '! on_now'
reset; run on --until-done; claude 12 idle; echo "   12 /bin/zsh -c source /x/.claude/shell-snapshots/snapshot-zsh-a.sh && make" > "$T/children"; rest; tick
ok "Claude가 백그라운드로 돌리는 명령이 있으면 켜 둔다" on_now
printf '   12 npm exec some-mcp\n  112 /bin/zsh -c source /x/.claude/shell-snapshots/snapshot-zsh-a.sh && make\n' > "$T/children"; rest; tick
ok "MCP 서버나 다른 프로그램의 명령은 작업으로 보지 않는다" '! on_now'
reset; run on --until-done; codex task_started; rest; tick
ok "Codex가 작업 중이면 켜 둔다" on_now
codex task_complete; rest; tick
ok "Codex 작업이 끝나면 꺼진다" '! on_now'
reset; run on --until-done; codex new_event; rest; tick
ok "Codex 기록을 알아볼 수 없으면 켜 둔다" on_now
ok "작업이 끝나면 끄기를 켜면 끌 때까지라고 하지 않는다" '[[ "$out" == *"작업이 끝날 때까지"* && "$out" != *"끌 때까지"* ]]'
touch -t "$(date -v-61M +%Y%m%d%H%M)" "$HOME/.codex/sessions/a.jsonl"; rest; tick
ok "알아볼 수 없는 기록이 1시간 동안 그대로면 꺼진다" '! on_now'
reset; run on --until-done; codex task_started; rm "$T/open"; rest; tick
ok "강제 종료된 Codex는 끝난 것으로 본다" '! on_now'
reset; run on; claude 1 idle; run until-done; was=$([ -f "$STATE/until-done" ] && echo y); run until-done off; tick
ok "켜진 채로 고르고 취소할 수 있다" '[ "$was" = y ] && on_now'
run until-done; run on
ok "다시 켜면 작업이 끝나면 끄기는 풀린다" '[ ! -f "$STATE/until-done" ]'
reset; run until-done
ok "꺼져 있으면 until-done을 거부한다" '[ $code = 1 ] && [ ! -f "$STATE/until-done" ]'
reset; run on; echo "<string>/old/keep-awake.sh</string>" > "$T/loaded"; run on
ok "옛 위치에서 돌던 자동 꺼짐을 새 사본으로 바꾼다" 'grep -qF "$STATE/keep-awake.sh" "$T/loaded"'

export KEEP_AWAKE_LANG=en
english() { ! printf %s "$out" | LC_ALL=en_US.UTF-8 grep -q '[가-힣]'; }
reset; run on --until-done
ok "영어로 켜짐을 알린다" '[[ "$out" == On:*"Off when work ends: "* ]] && english'
echo Battery > "$T/power"; run status
ok "영어로 배터리 상태를 알린다" '[[ "$out" == "On: Running on battery."* ]] && english'
run off
ok "영어로 꺼짐을 알린다" '[[ "$out" == Off:* ]] && english'
echo 1 > "$T/flag"; run status
ok "영어로 주의를 알린다" '[[ "$out" == Warning:* ]] && english'
echo 0 > "$T/flag"; rm "$T/allowed"; run on
ok "영어로 켜지 못한 까닭을 알린다" '[ $code = 3 ] && [[ "$out" == "Could not turn on."* ]] && english'

export KEEP_AWAKE_LANG=ja; run on
ok "일본어 앱에는 알림창에 보이는 글을 일본어로 준다" '[ $code = 3 ] && [ "$out" = "オンにできませんでした。" ]'
export KEEP_AWAKE_LANG=zh; run status
ok "중국어 앱에도 상태는 영어로 준다" '[[ "$out" == Off:* ]] && english'

[ $fails = 0 ] && echo "모두 통과" || { echo "$fails개 실패"; exit 1; }
