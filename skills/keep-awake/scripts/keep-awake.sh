#!/bin/bash
# 맥북을 덮어도 잠들지 않게 켜고 끈다.
# 충전 중에는 끌 때까지 켜 두고, 충전기를 빼면 정한 시간 뒤나 배터리 하한에서 끈다.
# 사용법: keep-awake.sh on [4h|30m] [배터리 하한%] | off | status | setup | uninstall
set -u
LABEL=local.keep-awake
STATE="$HOME/.local/state/keep-awake"
ACTIVE="$STATE/active"    # "배터리로 버틸 시간(초) 배터리하한 켠시각(epoch)"
UNPLUGGED="$STATE/unplugged"    # 충전기를 뺀 시각(epoch). 충전 중에는 없다.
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
  loaded || /bin/launchctl bootstrap "gui/$(id -u)" "$PLIST" >/dev/null 2>&1
  loaded
}
unload_agent() { rm -f "$PLIST"; /bin/launchctl bootout "gui/$(id -u)/$LABEL" >/dev/null 2>&1; }

# 잠자기 방지를 끈 뒤에도 덮인 맥은 저절로 잠들지 않을 수 있어서 직접 재운다.
sleep_if_closed() {
  local lid
  /bin/sleep 3
  expired && [ "$(flag)" = 0 ] || return 0    # 그사이 다시 켰으면 재우지 않는다.
  lid=$(/usr/sbin/ioreg -r -k AppleClamshellState -d 1)
  if [[ "$lid" == *'"AppleClamshellState" = Yes'* && "$lid" == *'"AppleClamshellCausesSleep" = Yes'* ]]; then
    /usr/bin/pmset sleepnow >/dev/null
  fi
}

on_battery() { [[ "$(/usr/bin/pmset -g batt)" == *"Battery Power"* ]]; }
track_power() {
  if on_battery; then [ -s "$UNPLUGGED" ] || date +%s > "$UNPLUGGED"; else rm -f "$UNPLUGGED"; fi
}

expired() {
  local span floor started since
  read -r span floor started 2>/dev/null < "$ACTIVE" || return 0
  [[ "$span" =~ ^[0-9]+$ && "$floor" =~ ^[0-9]+$ && "$started" =~ ^[0-9]+$ ]] || return 0
  on_battery || return 1
  [[ "$(/usr/bin/pmset -g batt)" =~ ([0-9]+)% ]] && [ "${BASH_REMATCH[1]}" -le "$floor" ] && return 0
  read -r since 2>/dev/null < "$UNPLUGGED" || return 1
  [ "$(date +%s)" -ge $(( since + span )) ]
}

tick() {
  [ -f "$ACTIVE" ] && track_power
  expired || return 0
  if [ "$(flag)" = 1 ]; then
    set_flag 0 || return 1    # 실패하면 30초 뒤 다시 시도한다.
    sleep_if_closed
  fi
  expired || return 0         # 그사이 다시 켰으면 그대로 둔다.
  rm -f "$ACTIVE" "$UNPLUGGED"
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
    echo "켠 지 $(( ($(date +%s) - started) / 3600 ))시간 ($(date -r "$started" '+%m/%d %H:%M')부터)"
  elif [ "$(flag)" = 1 ]; then
    echo "주의: 잠자기 방지가 켜져 있지만 자동 꺼짐이 작동하지 않습니다. off로 끄세요."
  else
    echo "꺼짐: 외장 모니터 없이 덮으면 잠듭니다."
  fi
  /usr/bin/pmset -g batt | sed -n '1p;2p'
}

on() {
  local span=${1:-4h} floor=${2:-20} secs
  [[ "$span" =~ ^([1-9][0-9]{0,3})([hm])$ ]] || die "시간은 4h 또는 30m처럼 적으세요."
  secs=$(( BASH_REMATCH[1] * 60 )); [ "${BASH_REMATCH[2]}" = h ] && secs=$(( secs * 60 ))
  [ "$secs" -le 86400 ] || die "배터리로는 24시간까지만 정할 수 있습니다."
  floor=${floor%\%}
  [[ "$floor" =~ ^[1-9][0-9]$ ]] || die "배터리 하한은 10에서 99 사이로 적으세요."
  mkdir -p "$STATE"
  rm -f "$UNPLUGGED"
  echo "$secs $floor $(date +%s)" > "$ACTIVE.tmp" && mv "$ACTIVE.tmp" "$ACTIVE" || die "상태 파일을 쓰지 못했습니다."
  track_power
  if expired; then rm -f "$ACTIVE"; die "배터리가 이미 ${floor}% 이하라서 켜지 않았습니다."; fi
  # 자동 꺼짐이 준비된 뒤에만 켠다.
  load_agent || { rm -f "$ACTIVE" "$UNPLUGGED"; unload_agent; die "자동 꺼짐을 준비하지 못해 켜지 않았습니다."; }
  set_flag 1 || {
    rm -f "$ACTIVE" "$UNPLUGGED"; unload_agent
    echo "켜지 못했습니다. 처음이라면 setup을 먼저 실행하세요." >&2
    exit 3    # 앱은 3을 받으면 setup을 권한다.
  }
  status
}

off() {
  if [ "$(flag)" = 1 ]; then
    set_flag 0 || die "끄지 못했습니다. 터미널에서 sudo pmset -a disablesleep 0 을 실행하세요."
    rm -f "$ACTIVE" "$UNPLUGGED"; unload_agent
    status
    sleep_if_closed
  else
    rm -f "$ACTIVE" "$UNPLUGGED"; unload_agent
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
  off|status|setup|uninstall|tick) "$1" ;;
  *) die "사용법: keep-awake.sh on [4h|30m] [배터리 하한%] | off | status | setup | uninstall" ;;
esac
