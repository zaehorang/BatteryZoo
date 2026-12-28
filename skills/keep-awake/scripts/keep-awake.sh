#!/bin/bash
# 맥북을 덮어도 잠들지 않게 켜고 끈다.
# 충전 중에는 끌 때까지 켜 두고, 충전기를 빼면 정한 시간 뒤나 배터리 하한에서 끈다.
# 원하면 Claude Code와 Codex의 작업이 모두 끝났을 때도 끈다.
# 사용법: keep-awake.sh on [4h|30m] [배터리 하한%] [--until-done] | until-done [off] | off | status | setup | uninstall
set -u
LABEL=local.keep-awake
STATE="$HOME/.local/state/keep-awake"
ACTIVE="$STATE/active"    # "배터리로 버틸 시간(초) 배터리하한 켠시각(epoch)"
UNPLUGGED="$STATE/unplugged"    # 충전기를 뺀 시각(epoch). 충전 중에는 없다.
UNTIL_DONE="$STATE/until-done"    # 있으면 작업이 끝날 때 끈다. 작업을 마지막으로 본 시각(epoch), 아직 못 봤으면 빈 파일.
GRACE=180    # 작업이 이만큼(초) 계속 안 보이면 끝난 것으로 본다. 이어지는 작업 사이에 꺼지지 않게 한다.
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
RULE=/etc/sudoers.d/keep-awake
SELF="$(cd "$(dirname "$0")" && pwd -P)/$(basename "$0")"
RUNNER="$STATE/keep-awake.sh"    # 자동 꺼짐이 실행하는 사본. 앱이나 스킬을 옮기거나 지워도 자동 꺼짐은 남는다.

die() { echo "$*" >&2; exit 1; }
flag() { /usr/bin/pmset -g | awk '$1=="SleepDisabled"{v=$2} END{print v+0}'; }
set_flag() { /usr/bin/sudo -n /usr/bin/pmset -a disablesleep "$1" >/dev/null 2>&1 && [ "$(flag)" = "$1" ]; }
loaded() { /bin/launchctl print "gui/$(id -u)/$LABEL" >/dev/null 2>&1; }
as_admin() {
  /usr/bin/osascript -e 'on run argv' \
    -e 'do shell script (item 1 of argv) with prompt (item 2 of argv) with administrator privileges' \
    -e 'end run' "$1" "$2" >/dev/null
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
sleep_if_closed() {
  lid_closed || return 0
  /bin/sleep 3
  expired && [ "$(flag)" = 0 ] || return 0    # 그사이 다시 켰으면 재우지 않는다.
  if lid_closed; then /usr/bin/pmset sleepnow >/dev/null; fi
}

on_battery() { [[ "$(/usr/bin/pmset -g batt)" == *"Battery Power"* ]]; }
track_power() {
  if on_battery; then [ -s "$UNPLUGGED" ] || date +%s > "$UNPLUGGED"; else rm -f "$UNPLUGGED"; fi
}

# Claude Code는 세션마다 ~/.claude/sessions/<pid>.json에 busy, waiting, idle을 적는다.
# 사용자의 답을 기다리는 waiting과 상태를 적지 않는 옛 버전은 작업 중으로 본다.
claude_working() {
  local file pid
  for file in "$HOME"/.claude/sessions/*.json; do
    pid=$(basename "$file" .json)
    [[ "$pid" =~ ^[0-9]+$ && "$(/bin/ps -o comm= -p "$pid")" == *claude* ]] || continue
    [ "$(/usr/bin/plutil -extract status raw -o - "$file" 2>/dev/null)" = idle ] || return 0
  done
  return 1
}

# Codex는 작업하는 동안 기록 파일을 열어 두고, 시작과 끝을 적는다. 강제 종료되면 끝은 없지만 파일은 닫힌다.
codex_working() {
  local file last
  while IFS= read -r file; do
    last=$(LC_ALL=C /usr/bin/grep -aoE '"type":"event_msg","payload":[{]"type":"(task_started|task_complete|turn_aborted)"' "$file" | tail -1)
    [[ "$last" == *task_started* ]] && return 0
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

expired() {
  local span floor started since
  read -r span floor started 2>/dev/null < "$ACTIVE" || return 0
  [[ "$span" =~ ^[0-9]+$ && "$floor" =~ ^[0-9]+$ && "$started" =~ ^[0-9]+$ ]] || return 0
  work_done && return 0
  on_battery || return 1
  [[ "$(/usr/bin/pmset -g batt)" =~ ([0-9]+)% ]] && [ "${BASH_REMATCH[1]}" -le "$floor" ] && return 0
  read -r since 2>/dev/null < "$UNPLUGGED" || return 1
  [ "$(date +%s)" -ge $(( since + span )) ]
}

tick() {
  [ -f "$ACTIVE" ] && { track_power; track_work; }
  expired || return 0
  if [ "$(flag)" = 1 ]; then
    set_flag 0 || return 1    # 실패하면 30초 뒤 다시 시도한다.
    sleep_if_closed
  fi
  expired || return 0         # 그사이 다시 켰으면 그대로 둔다.
  rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"
  unload_agent                # 자신을 끝내므로 마지막에 한다.
}

status() {
  local span floor started since limit
  if [ "$(flag)" = 1 ] && loaded && read -r span floor started 2>/dev/null < "$ACTIVE"; then
    limit="$(( span / 3600 ))시간 $(( span % 3600 / 60 ))분"
    if on_battery; then
      since=$(cat "$UNPLUGGED" 2>/dev/null || date +%s)
      echo "켜짐: 배터리로 작동 중입니다. $(date -r "$(( since + span ))" '+%m/%d %H:%M')에 꺼지고, 배터리가 ${floor}% 이하면 먼저 꺼집니다."
    else
      echo "켜짐: 충전 중이라 끌 때까지 계속 작동합니다. 충전기를 빼면 ${limit} 뒤에 꺼지고, 배터리가 ${floor}% 이하면 먼저 꺼집니다."
    fi
    if [ -s "$UNTIL_DONE" ]; then
      echo "작업이 끝나면 끄기: Claude와 Codex가 모두 $(( GRACE / 60 ))분 동안 쉬면 꺼집니다."
    elif [ -f "$UNTIL_DONE" ]; then
      echo "작업이 끝나면 끄기: 작업이 시작되기를 기다립니다."
    fi
    echo "켠 지 $(( ($(date +%s) - started) / 3600 ))시간 ($(date -r "$started" '+%m/%d %H:%M')부터)"
  elif [ "$(flag)" = 1 ]; then
    echo "주의: 잠자기 방지가 켜져 있지만 자동 꺼짐이 작동하지 않습니다. off로 끄세요."
  else
    echo "꺼짐: 외장 모니터 없이 덮으면 잠듭니다."
  fi
  /usr/bin/pmset -g batt | sed -n '1p;2p'
}

until_done() {
  case "${1:-}" in
    "") [ -f "$ACTIVE" ] || die "먼저 on으로 켜세요."; load_agent || die "자동 꺼짐을 준비하지 못했습니다."
        : > "$UNTIL_DONE"; track_work ;;
    off) rm -f "$UNTIL_DONE" ;;
    *) die "until-done 또는 until-done off로 적으세요." ;;
  esac
  status
}

on() {
  local span floor secs until_done= arg args=()
  for arg in "$@"; do
    if [ "$arg" = --until-done ]; then until_done=1; else args+=("$arg"); fi
  done
  span=${args[0]:-4h} floor=${args[1]:-20}
  [[ "$span" =~ ^([1-9][0-9]{0,3})([hm])$ ]] || die "시간은 4h 또는 30m처럼 적으세요."
  secs=$(( BASH_REMATCH[1] * 60 )); [ "${BASH_REMATCH[2]}" = h ] && secs=$(( secs * 60 ))
  [ "$secs" -le 86400 ] || die "배터리로는 24시간까지만 정할 수 있습니다."
  floor=${floor%\%}
  [[ "$floor" =~ ^[1-9][0-9]$ ]] || die "배터리 하한은 10에서 99 사이로 적으세요."
  mkdir -p "$STATE"
  rm -f "$UNPLUGGED" "$UNTIL_DONE"
  echo "$secs $floor $(date +%s)" > "$ACTIVE.tmp" && mv "$ACTIVE.tmp" "$ACTIVE" || die "상태 파일을 쓰지 못했습니다."
  track_power
  if expired; then rm -f "$ACTIVE"; die "배터리가 이미 ${floor}% 이하라서 켜지 않았습니다."; fi
  # 자동 꺼짐이 준비된 뒤에만 켠다.
  load_agent || { rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"; unload_agent; die "자동 꺼짐을 준비하지 못해 켜지 않았습니다."; }
  set_flag 1 || {
    rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"; unload_agent
    echo "켜지 못했습니다. 처음이라면 setup을 먼저 실행하세요." >&2
    exit 3    # 앱은 3을 받으면 setup을 권한다.
  }
  if [ -n "$until_done" ]; then : > "$UNTIL_DONE"; track_work; fi
  status
}

off() {
  if [ "$(flag)" = 1 ]; then
    set_flag 0 || die "끄지 못했습니다. 터미널에서 sudo pmset -a disablesleep 0 을 실행하세요."
    rm -f "$ACTIVE" "$UNPLUGGED" "$UNTIL_DONE"; unload_agent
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
    "맥북을 덮어도 깨어 있게 하는 설정을 앞으로 암호 없이 켜고 끄도록 허용합니다." || die "승인되지 않아 설정하지 않았습니다."
  echo "설정했습니다. 이제 암호 없이 켜고 끌 수 있습니다."
}

uninstall() {
  off
  as_admin "rm -f $RULE" "암호 없이 켜고 끄는 허용을 없앱니다." || die "승인되지 않아 허용이 남아 있습니다."
  rm -rf "$STATE"
  echo "허용을 없앴습니다."
}

[ "$(uname)" = Darwin ] || die "맥에서만 쓸 수 있습니다."
case "${1:-status}" in
  on) shift; on "$@" ;;
  until-done) shift; until_done "$@" ;;
  off|status|setup|uninstall|tick) "$1" ;;
  *) die "사용법: keep-awake.sh on [4h|30m] [배터리 하한%] [--until-done] | until-done [off] | off | status | setup | uninstall" ;;
esac
