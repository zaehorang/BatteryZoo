#!/bin/bash
# 맥북을 덮어도 잠들지 않게 켜고 끈다.
# 충전 중에는 끌 때까지 켜 두고, 충전기를 빼면 정한 시간 뒤나 배터리 하한에서 끈다.
# 원하면 Claude Code와 Codex의 작업이 모두 끝났을 때도 끈다.
# 켜 둔 동안에는 macOS가 뜨거워진 맥을 재우지 못하므로, 뜨거워지면 직접 끈다.
# 사용법: keep-awake.sh on [4h|30m] [배터리 하한%] [--until-done] | until-done [off] | when-hot on|off | off | status | setup | uninstall
set -u
LABEL=local.keep-awake
STATE="$HOME/.local/state/keep-awake"
ACTIVE="$STATE/active"    # "배터리로 버틸 시간(초) 배터리하한 켠시각(epoch)"
UNPLUGGED="$STATE/unplugged"    # 충전기를 뺀 시각(epoch). 충전 중에는 없다.
UNTIL_DONE="$STATE/until-done"    # 있으면 작업이 끝날 때 끈다. 작업을 마지막으로 본 시각(epoch), 아직 못 봤으면 빈 파일.
HOT_OK="$STATE/hot-ok"    # 있으면 "뜨거우면 끄기"를 꺼 둔 것이다. 아주 뜨거울 때만 끈다.
# 한 줄에 하나씩 "시각(epoch) on", "시각 off 이유 값", "잠든시각 slept 깬시각"을 적는다.
# 이유는 done, battery(하한%), time(초), manual, hot, unknown. 밖에서 끄면 off 줄이 없다.
HISTORY="$STATE/history"
UNSURE=60    # 알아볼 수 없는 Codex 기록은 마지막으로 바뀐 뒤 이만큼(분) 작업 중으로 본다. 영영 켜져 있지 않게 한다.
GRACE=180    # 작업이 이만큼(초) 계속 안 보이면 끝난 것으로 본다. 이어지는 작업 사이에 꺼지지 않게 한다.
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
RULE=/etc/sudoers.d/keep-awake
SELF="$(cd "$(dirname "$0")" && pwd -P)/$(basename "$0")"
RUNNER="$STATE/keep-awake.sh"    # 자동 꺼짐이 실행하는 사본. 앱이나 스킬을 옮기거나 지워도 자동 꺼짐은 남는다.

# 안내는 맥의 첫 번째 언어가 한국어면 한국어로, 아니면 영어로 한다. KEEP_AWAKE_LANG=ko나 en으로 정할 수 있다.
# 앱은 ja와 zh도 준다. 그때는 앱의 알림창에 그대로 보이는 글만 그 언어로 하고, 나머지는 영어로 한다.
L=en
if [ "${1:-}" != tick ]; then
  case "${KEEP_AWAKE_LANG:-$(/usr/bin/defaults read -g AppleLanguages 2>/dev/null | sed -n '2s/[^a-z]*\([a-z]*\).*/\1/p')}" in ko) L=ko ;; ja|zh) L=${KEEP_AWAKE_LANG:-en} ;; esac
fi
say() { case $L in ko) echo "$1" ;; ja) echo "${3:-$2}" ;; zh) echo "${4:-$2}" ;; *) echo "$2" ;; esac; }    # 한국어 영어 [일본어 중국어]
die() { echo "$*" >&2; exit 1; }
flag() { /usr/bin/pmset -g | awk '$1=="SleepDisabled"{v=$2} END{print v+0}'; }
set_flag() { /usr/bin/sudo -n /usr/bin/pmset -a disablesleep "$1" >/dev/null 2>&1 && [ "$(flag)" = "$1" ]; }
loaded() { /bin/launchctl print "gui/$(id -u)/$LABEL" >/dev/null 2>&1; }
# 암호 창에서 취소하면 4를 돌려준다. 그때는 osascript의 오류 원문을 보여 주지 않는다.
as_admin() {
  local error
  error=$(/usr/bin/osascript -e 'on run argv' \
    -e 'do shell script (item 1 of argv) with prompt (item 2 of argv) with administrator privileges' \
    -e 'end run' "$1" "$2" 2>&1 >/dev/null) && return 0
  [[ "$error" == *"(-128)"* ]] && return 4
  echo "$error" >&2
  return 1
}

# 30초마다 tick을 실행한다. 재부팅해도 로그인하면 다시 돌아서 끄는 것을 놓치지 않는다.
load_agent() {
  mkdir -p "$(dirname "$PLIST")"
  if [ "$SELF" != "$RUNNER" ]; then
    cp "$SELF" "$RUNNER.tmp" && mv "$RUNNER.tmp" "$RUNNER" || return 1
  fi
  cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$RUNNER</string><string>tick</string></array>
<key>RunAtLoad</key><true/>
<key>StartInterval</key><integer>30</integer>
</dict></plist>
EOF
  # 다른 위치의 스크립트가 돌고 있으면 사본으로 바꾼다. 내려가는 데 잠깐 걸려서 몇 번 시도한다.
  local try
  for try in 1 2 3 4 5; do
    /bin/launchctl print "gui/$(id -u)/$LABEL" 2>/dev/null | grep -qF "$RUNNER" && return 0
    loaded && /bin/launchctl bootout "gui/$(id -u)/$LABEL" >/dev/null 2>&1
    /bin/launchctl bootstrap "gui/$(id -u)" "$PLIST" >/dev/null 2>&1 || /bin/sleep 1
  done
  return 1
}
unload_agent() { rm -f "$PLIST"; /bin/launchctl bootout "gui/$(id -u)/$LABEL" >/dev/null 2>&1; }

# 잠자기 방지를 끈 뒤에도 덮인 맥은 저절로 잠들지 않을 수 있어서 직접 재운다.
lid_closed() {
  local lid
  lid=$(/usr/sbin/ioreg -r -k AppleClamshellState -d 1)
  [[ "$lid" == *'"AppleClamshellState" = Yes'* && "$lid" == *'"AppleClamshellCausesSleep" = Yes'* ]]
}
# macOS가 알리는 열 단계(libkern/OSThermalNotification.h). 3은 ProcessInfo의 serious, 4는 critical이다.
# 열어 두고 쓸 때는 일이 많아도 3이 될 수 있어 덮었을 때만 3에서 끈다. 4에서는 늘 끈다.
too_hot() {
  local level
  level=$(/usr/bin/notifyutil -g com.apple.system.thermalpressurelevel 2>/dev/null)
  level=${level##* }
  [[ "$level" =~ ^[0-9]+$ ]] || return 1
  [ "$level" -ge 4 ] || { [ "$level" = 3 ] && [ ! -f "$HOT_OK" ] && [[ "$(/usr/sbin/ioreg -r -k AppleClamshellState -d 1)" == *'"AppleClamshellState" = Yes'* ]]; }
}
sleep_if_closed() {
  lid_closed || return 0
  /bin/sleep 3
  expired && [ "$(flag)" = 0 ] || return 0    # 그사이 다시 켰으면 재우지 않는다.
  if lid_closed; then /usr/bin/pmset sleepnow >/dev/null; fi
}

record() {
  mkdir -p "$STATE"
  { tail -n 199 "$HISTORY" 2>/dev/null; echo "$*"; } > "$HISTORY.$$" && mv "$HISTORY.$$" "$HISTORY"
}

# 마지막으로 켜거나 끈 뒤에 맥이 잠들었으면 적는다. 끈 뒤에는 처음 본 것 하나만 적는다.
note_sleep() {
  local last at kind rest slept woke
  last=$(tail -n 1 "$HISTORY" 2>/dev/null)
  read -r at kind rest <<< "$last"
  [ -n "$kind" ] || return 0
  slept=$(/usr/sbin/sysctl -n kern.sleeptime) woke=$(/usr/sbin/sysctl -n kern.waketime)
  [[ "$slept" =~ sec\ =\ ([0-9]+) ]] && slept=${BASH_REMATCH[1]} || return 0
  [[ "$woke" =~ sec\ =\ ([0-9]+) ]] && woke=${BASH_REMATCH[1]} || return 0
  if [ "$kind" = slept ]; then
    [ "$slept" -gt "$at" ] && [[ "$(grep -v ' slept ' "$HISTORY" | tail -n 1)" == *" on" ]] || return 0
  fi
  [ "$slept" -ge "$at" ] && [ "$woke" -ge "$slept" ] && record "$slept slept $woke"
}

on_battery() { [[ "$(/usr/bin/pmset -g batt)" == *"Battery Power"* ]]; }
track_power() {
  if on_battery; then [ -s "$UNPLUGGED" ] || date +%s > "$UNPLUGGED"; else rm -f "$UNPLUGGED"; fi
}

# Claude Code는 세션마다 ~/.claude/sessions/<pid>.json에 busy, waiting, idle을 적는다.
# 사용자의 답을 기다리는 waiting과 상태를 적지 않는 옛 버전은 작업 중으로 본다.
# 백그라운드 명령만 도는 동안에는 idle이라고 적는다. Claude가 돌린 명령은 shell-snapshots를 읽으며 시작하므로
# 그것으로 찾는다. 세션 내내 떠 있는 MCP 서버는 그렇지 않아서 작업으로 보지 않는다.
claude_working() {
  local file pid running
  running=" $(/bin/ps -axo ppid=,command= | awk '/\/shell-snapshots\//{printf "%s ", $1}')"
  for file in "$HOME"/.claude/sessions/*.json; do
    pid=$(basename "$file" .json)
    [[ "$pid" =~ ^[0-9]+$ && "$(/bin/ps -o comm= -p "$pid")" == *claude* ]] || continue
    [ "$(/usr/bin/plutil -extract status raw -o - "$file" 2>/dev/null)" = idle ] && [[ "$running" != *" $pid "* ]] || return 0
  done
  return 1
}

# Codex는 작업하는 동안 기록 파일을 열어 두고, 시작과 끝을 적는다. 강제 종료되면 끝은 없지만 파일은 닫힌다.
# 시작도 끝도 찾을 수 없으면 형식이 바뀐 것일 수 있어서, 기록이 바뀌는 동안은 작업 중으로 본다.
codex_working() {
  local file last
  while IFS= read -r file; do
    last=$(LC_ALL=C /usr/bin/grep -aoE '"type":"event_msg","payload":[{]"type":"(task_started|task_complete|turn_aborted)"' "$file" | tail -1)
    [[ "$last" == *task_started* ]] && return 0
    [ -z "$last" ] && [ -n "$(find "$file" -mmin "-$UNSURE" 2>/dev/null)" ] && return 0
  done < <(/usr/sbin/lsof -nP -c codex -Fn 2>/dev/null | sed -n 's/^n\(.*\/sessions\/.*\.jsonl\)$/\1/p' | sort -u)
  return 1
}

track_work() {
  [ -f "$UNTIL_DONE" ] || return 0
  if claude_working || codex_working; then
    [ -f "$UNTIL_DONE" ] && date +%s > "$UNTIL_DONE"
  fi
}

# 켠 뒤에 작업을 한 번이라도 봤을 때만 끝났다고 한다. 켜고 나서 일을 시키는 사이에 꺼지지 않는다.
work_done() {
  local seen
  read -r seen 2>/dev/null < "$UNTIL_DONE" && [[ "$seen" =~ ^[0-9]+$ ]] && [ "$(date +%s)" -ge $(( seen + GRACE )) ]
}

# 끌 때가 됐는지 보고, 그 이유를 REASON에 둔다.
expired() {
  local span floor started since
  REASON=
  read -r span floor started 2>/dev/null < "$ACTIVE" || return 0
  [[ "$span" =~ ^[0-9]+$ && "$floor" =~ ^[0-9]+$ && "$started" =~ ^[0-9]+$ ]] || return 0
  too_hot && { REASON=hot; return 0; }
  work_done && { REASON=done; return 0; }
  on_battery || return 1
  [[ "$(/usr/bin/pmset -g batt)" =~ ([0-9]+)% ]] && [ "${BASH_REMATCH[1]}" -le "$floor" ] && { REASON="battery $floor"; return 0; }
  read -r since 2>/dev/null < "$UNPLUGGED" || return 1
  [ "$(date +%s)" -ge $(( since + span )) ] && REASON="time $span"
}

last_off() {
  local at reason value
  read -r at reason value < <(grep -v ' slept ' "$HISTORY" 2>/dev/null | tail -n 1 | sed -n 's/ off / /p')
  [ -n "$at" ] || return 0
  at=$(date -r "$at" '+%m/%d %H:%M')
  case "$reason" in
    done) say "마지막으로 꺼진 이유: ${at}에 작업이 끝나 꺼짐" "Last turned off: ${at}, because work was done." ;;
    battery) say "마지막으로 꺼진 이유: ${at}에 배터리 ${value}% 이하로 꺼짐" "Last turned off: ${at}, because the battery reached ${value}%." ;;
    time) value=$(say "$(( value / 3600 ))시간 $(( value % 3600 / 60 ))분" "$(( value / 3600 ))h $(( value % 3600 / 60 ))m")
      say "마지막으로 꺼진 이유: ${at}에 충전기를 뺀 지 ${value} 지나 꺼짐" "Last turned off: ${at}, ${value} after unplugging." ;;
    hot) say "마지막으로 꺼진 이유: ${at}에 맥이 뜨거워 꺼짐" "Last turned off: ${at}, because your Mac got hot." ;;
    manual) say "마지막으로 꺼진 이유: ${at}에 직접 끔" "Last turned off: ${at}, by you." ;;
  esac
}

tick() {
  [ -f "$ACTIVE" ] && { note_sleep; track_power; track_work; }
  expired || return 0
  if [ "$(flag)" = 1 ]; then
    local reason=$REASON
    set_flag 0 || return 1    # 실패하면 30초 뒤 다시 시도한다.
    rm -f "$ACTIVE"           # 식거나 충전기를 꽂아도 이미 끈 것을 켜져 있다고 보지 않게 한다. 다시 켜면 새로 생긴다.
    record "$(date +%s) off ${reason:-unknown}"
    sleep_if_closed
  fi
  expired || return 0         # 그사이 다시 켰으면 그대로 둔다.
  rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"
  unload_agent                # 자신을 끝내므로 마지막에 한다.
}

status() {
  local span floor started since limit
  note_sleep
  if [ "$(flag)" = 1 ] && loaded && read -r span floor started 2>/dev/null < "$ACTIVE"; then
    limit=$(say "$(( span / 3600 ))시간 $(( span % 3600 / 60 ))분" "$(( span / 3600 ))h $(( span % 3600 / 60 ))m")
    if on_battery; then
      since=$(cat "$UNPLUGGED" 2>/dev/null || date +%s)
      since=$(date -r "$(( since + span ))" '+%m/%d %H:%M')
      say "켜짐: 배터리로 작동 중입니다. ${since}에 꺼지고, 배터리가 ${floor}% 이하면 먼저 꺼집니다." \
        "On: Running on battery. Turns off at ${since}, or sooner if the battery reaches ${floor}%."
    elif [ -f "$UNTIL_DONE" ]; then
      say "켜짐: 충전 중이라 작업이 끝날 때까지 계속 작동합니다. 충전기를 빼면 ${limit} 뒤에 꺼지고, 배터리가 ${floor}% 이하면 먼저 꺼집니다." \
        "On: Plugged in, so it stays on until work ends. After unplugging, it turns off in ${limit}, or sooner if the battery reaches ${floor}%."
    else
      say "켜짐: 충전 중이라 직접 끌 때까지 계속 작동합니다. 충전기를 빼면 ${limit} 뒤에 꺼지고, 배터리가 ${floor}% 이하면 먼저 꺼집니다." \
        "On: Plugged in, so it stays on until you turn it off. After unplugging, it turns off in ${limit}, or sooner if the battery reaches ${floor}%."
    fi
    if [ -s "$UNTIL_DONE" ]; then
      say "작업이 끝나면 끄기: Claude와 Codex가 모두 $(( GRACE / 60 ))분 동안 쉬면 꺼집니다." \
        "Off when work ends: Turns off once Claude and Codex have both been idle for $(( GRACE / 60 )) minutes."
    elif [ -f "$UNTIL_DONE" ]; then
      say "작업이 끝나면 끄기: 작업이 시작되기를 기다립니다." "Off when work ends: Waiting for work to start."
    fi
    [ -f "$HOT_OK" ] && when_hot_line
    limit=$(( ($(date +%s) - started) / 3600 )) since=$(date -r "$started" '+%m/%d %H:%M')
    say "켠 지 ${limit}시간 (${since}부터)" "On for ${limit}h (since ${since})"
  elif [ "$(flag)" = 1 ]; then
    say "주의: 잠자기 방지가 켜져 있지만 자동 꺼짐이 작동하지 않습니다. off로 끄세요." \
      "Warning: Keep-awake is on, but automatic turn-off is not working. Turn it off with off."
  else
    say "꺼짐: 외장 모니터 없이 덮으면 잠듭니다." "Off: The Mac sleeps when you close the lid without an external display."
    last_off
  fi
  /usr/bin/pmset -g batt | sed -n '1p;2p'
}

when_hot_line() {
  if [ -f "$HOT_OK" ]; then say "뜨거우면 끄기: 꺼 두었습니다. 아주 뜨거울 때만 꺼집니다." "Turn off when hot: Off. Turns off only if the Mac gets very hot."
  else say "뜨거우면 끄기: 켜 두었습니다. 덮은 맥이 뜨거워지면 꺼집니다." "Turn off when hot: On. Turns off if the Mac gets hot with the lid closed."; fi
}

when_hot() {
  case "${1:-}" in
    on) rm -f "$HOT_OK" ;;
    off) mkdir -p "$STATE" && : > "$HOT_OK" ;;
    *) die "$(say "when-hot on 또는 when-hot off로 적으세요." "Use when-hot on or when-hot off.")" ;;
  esac || die "$(say "바꾸지 못했습니다." "Could not change it.")"
  when_hot_line
}

until_done() {
  case "${1:-}" in
    "") [ -f "$ACTIVE" ] || die "$(say "먼저 on으로 켜세요." "Turn it on first with on.")"; load_agent || die "$(say "자동 꺼짐을 준비하지 못했습니다." "Could not set up automatic turn-off." "自動オフを準備できませんでした。" "无法设置自动关闭。")"
        : > "$UNTIL_DONE"; track_work ;;
    off) rm -f "$UNTIL_DONE" ;;
    *) die "$(say "until-done 또는 until-done off로 적으세요." "Use until-done or until-done off.")" ;;
  esac
  status
}

on() {
  local span floor secs was until_done= arg args=()
  for arg in "$@"; do
    if [ "$arg" = --until-done ]; then until_done=1; else args+=("$arg"); fi
  done
  span=${args[0]:-4h} floor=${args[1]:-20}
  [[ "$span" =~ ^([1-9][0-9]{0,3})([hm])$ ]] || die "$(say "시간은 4h 또는 30m처럼 적으세요." "Write the time like 4h or 30m.")"
  secs=$(( BASH_REMATCH[1] * 60 )); [ "${BASH_REMATCH[2]}" = h ] && secs=$(( secs * 60 ))
  [ "$secs" -le 86400 ] || die "$(say "배터리로는 24시간까지만 정할 수 있습니다." "The battery time limit can be at most 24 hours.")"
  floor=${floor%\%}
  [[ "$floor" =~ ^[1-9][0-9]$ ]] || die "$(say "배터리 하한은 10에서 99 사이로 적으세요." "The battery floor must be between 10 and 99.")"
  mkdir -p "$STATE"
  rm -f "$UNPLUGGED" "$UNTIL_DONE"
  echo "$secs $floor $(date +%s)" > "$ACTIVE.tmp" && mv "$ACTIVE.tmp" "$ACTIVE" || die "$(say "상태 파일을 쓰지 못했습니다." "Could not write the state file." "状態ファイルを書き込めませんでした。" "无法写入状态文件。")"
  track_power
  if expired; then
    rm -f "$ACTIVE"
    [ "$REASON" = hot ] && die "$(say "맥이 뜨거워서 켜지 않았습니다. 식은 뒤 다시 켜세요." "Not turned on. Your Mac is too hot. Try again once it cools down." "Macが熱いため、オンにしませんでした。冷めてからもう一度お試しください。" "Mac 过热，因此未开启。请等它冷却后再试。")"
    die "$(say "배터리가 이미 ${floor}% 이하라서 켜지 않았습니다." "Not turned on. The battery is already at or below ${floor}%." "バッテリーがすでに${floor}%以下のため、オンにしませんでした。" "电量已经不高于 ${floor}%，因此没有开启。")"
  fi
  # 자동 꺼짐이 준비된 뒤에만 켠다.
  was=$(flag)
  load_agent || { rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"; unload_agent; die "$(say "자동 꺼짐을 준비하지 못해 켜지 않았습니다." "Not turned on. Could not set up automatic turn-off." "自動オフを準備できないため、オンにしませんでした。" "无法设置自动关闭，因此没有开启。")"; }
  set_flag 1 || {
    rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"; unload_agent
    say "켜지 못했습니다. 처음이라면 setup을 먼저 실행하세요." "Could not turn on. If this is the first time, run setup first." "オンにできませんでした。" "无法开启。" >&2
    exit 3    # 앱은 3을 받으면 setup을 권한다.
  }
  # 켜진 채로 다시 켜면 새로 켠 것으로 적지 않는다.
  [ "$was" = 1 ] && [[ "$(grep -v ' slept ' "$HISTORY" 2>/dev/null | tail -n 1)" == *" on" ]] || record "$(date +%s) on"
  if [ -n "$until_done" ]; then : > "$UNTIL_DONE"; track_work; fi
  status
}

off() {
  if [ "$(flag)" = 1 ]; then
    set_flag 0 || die "$(say "끄지 못했습니다. 터미널에서 sudo pmset -a disablesleep 0 을 실행하세요." "Could not turn off. Run sudo pmset -a disablesleep 0 in Terminal." "オフにできませんでした。ターミナルで sudo pmset -a disablesleep 0 を実行してください。" "无法关闭。请在终端中运行 sudo pmset -a disablesleep 0。")"
    rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"; unload_agent
    note_sleep
    record "$(date +%s) off manual"
    status
    sleep_if_closed
  else
    rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"; unload_agent
    status
  fi
}

# 아래 두 명령만 암호 없이 실행하도록 허용한다. 맥 화면에서 관리자 암호를 한 번 입력해야 한다.
setup() {
  local line tmp=/etc/sudoers.d/.keep-awake.new
  # 이름에 점이나 한글이 있어도 되도록 사용자 번호로 적는다.
  line="#$(id -u) ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
  as_admin "umask 337; rm -f $tmp; echo '$line' > $tmp && /usr/sbin/visudo -cf $tmp && mv -f $tmp $RULE || { rm -f $tmp; exit 1; }" \
    "$(say "맥북을 덮어도 깨어 있게 하는 설정을 앞으로 암호 없이 켜고 끄도록 허용합니다." "This allows turning the stay-awake-with-lid-closed setting on and off without a password from now on." "Macを閉じてもスリープさせない設定を、今後パスワードなしで切り替えられるようにします。" "允许以后免密码开关“合上 Mac 后仍保持唤醒”的设置。")" || {
    local code=$?
    say "승인되지 않아 설정하지 않았습니다." "Not approved, so nothing was set up." "承認されなかったため、設定していません。" "未获批准，因此没有进行设置。" >&2
    exit $code    # 앱은 4(취소)를 받으면 오류로 알리지 않는다.
  }
  say "설정했습니다. 이제 암호 없이 켜고 끌 수 있습니다." "Done. You can now turn it on and off without a password."
}

uninstall() {
  off >/dev/null
  as_admin "rm -f $RULE" "$(say "암호 없이 켜고 끄는 권한을 지웁니다." "This removes the permission to turn it on and off without a password." "パスワードなしで切り替える許可を消去します。" "移除免密码开关的权限。")" || {
    local code=$?
    say "잠자기 방지는 껐지만, 승인되지 않아 암호 없이 켜고 끄는 권한은 남아 있습니다." "Keep-awake is off, but the permission is still in place because it was not approved." "スリープ防止はオフにしましたが、承認されなかったため、パスワードなしで切り替える許可は残っています。" "“防止睡眠”已关闭，但未获批准，免密码开关的权限仍然保留。" >&2
    exit $code
  }
  rm -rf "$STATE"
  say "잠자기 방지를 끄고 암호 없이 켜고 끄는 권한을 지웠습니다." "Keep-awake is off and the permission is removed."
}

[ "$(uname)" = Darwin ] || die "$(say "맥에서만 쓸 수 있습니다." "This only works on a Mac.")"
case "${1:-status}" in
  on) shift; on "$@" ;;
  until-done) shift; until_done "$@" ;;
  when-hot) shift; when_hot "$@" ;;
  off|status|setup|uninstall|tick) "$1" ;;
  *) die "$(say "사용법:" "Usage:") keep-awake.sh on [4h|30m] [$(say "배터리 하한" "battery floor")%] [--until-done] | until-done [off] | when-hot on|off | off | status | setup | uninstall" ;;
esac
