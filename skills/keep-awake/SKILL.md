---
name: keep-awake
description: 맥북을 덮어도 에이전트 작업이 멈추지 않게 켜고 끕니다. "turn on", "turn off", "덮어도 계속 돌게", "잠자기 방지 켜/꺼", "지금 켜져 있어?", "keep my Mac awake", "turn it off when the work is done"처럼 말할 때 사용합니다.
---

# keep-awake

맥이 잠들면 돌던 작업도 멈춘다. 이 스킬은 덮개를 닫아도 맥이 잠들지 않게 한다. 메뉴 막대 앱과 상태를 함께 쓰므로 어느 쪽에서 켜고 꺼도 된다.

맥에서 이 스킬 폴더의 스크립트를 실행한다.

| 사용자의 말 | 실행 |
| --- | --- |
| turn on, 켜 줘 | `scripts/keep-awake.sh on` (충전 중이면 계속, 충전기를 빼면 4시간 또는 배터리 20%까지) |
| 배터리로도 8시간, 30%까지 켜 줘 | `scripts/keep-awake.sh on 8h 30` |
| 작업이 끝나면 꺼 줘 | 꺼져 있으면 `scripts/keep-awake.sh on --until-done`, 이미 켜져 있으면 `scripts/keep-awake.sh until-done` (취소는 `until-done off`) |
| 뜨거워도 끄지 마 | `scripts/keep-awake.sh when-hot off` (되돌리기는 `when-hot on`) |
| turn off, 꺼 줘 | `scripts/keep-awake.sh off` |
| 켜져 있어? | `scripts/keep-awake.sh status` |
| 암호 없이 켜는 허용을 없애 줘 | `scripts/keep-awake.sh uninstall` |

## 지킬 것

- 사용자가 켜 달라고 했을 때만 켠다. 다른 작업을 하다가 스스로 켜지 않는다.
- 켜고 끌 때 암호는 필요 없다. "setup을 먼저 실행하세요"(영어로는 "run setup first")가 나오면 사용자에게 맥 화면에 관리자 암호 창이 뜬다고 알리고 `scripts/keep-awake.sh setup`을 한 번 실행한다. 암호를 대화로 받지 않는다.
- 시간은 충전기를 뺀 뒤부터 센다. 충전 중에는 시간이 지나도 꺼지지 않으니, "2시간만 켜 줘"라고 하면 이 점을 알린다. 다시 충전하면 시간은 처음부터 센다.
- 이미 켜져 있을 때 `on`을 다시 실행하면 시간, 배터리 하한, 켠 시각이 새로 정해진다.
- "작업이 끝나면"은 이 맥의 Claude Code와 Codex가 모두 3분 동안 쉬는 것을 말한다. Claude Code가 백그라운드로 돌리는 명령도 작업으로 보므로, 켜 둔 개발 서버가 있으면 꺼지지 않는다. 켠 뒤에 작업을 한 번이라도 봐야 꺼진다. 다른 도구의 작업은 보지 않는다. 사용자가 말했을 때만 쓴다.
- `status`에서 켠 지 12시간이 넘었으면 꺼도 되는지 사용자에게 묻는다. 답을 받기 전에는 끄지 않는다. 계속 켜 두겠다고 하면 `on`을 다시 실행해 켠 시각을 새로 잡는다.
- 스크립트는 맥의 언어에 따라 한국어나 영어로 출력한다. 사용자가 쓰는 언어로 상태를 그대로 전한다. "주의"나 "Warning"이 나오면 `off`를 실행한다.
- 외장 모니터 없이 덮은 상태에서 끄면 맥이 바로 잠든다. 원격으로 끌 때는 연결이 끊긴다고 먼저 알린다.
- 켠 채로 가방에 넣지 말라고 알린다. 덮은 맥이 뜨거워지면 저절로 꺼지지만, 뜨거워진 뒤에 꺼지는 것이라 가방에 넣어도 된다는 뜻은 아니다. `when-hot off`로 바꿔도 아주 뜨거우면 꺼진다고 알린다. "맥이 뜨거워서 켜지 않았습니다"(영어로는 "Your Mac is too hot")가 나오면 그대로 전하고 다시 켜지 않는다.

## 비상시

스크립트가 안 되면 터미널에서 `sudo pmset -a disablesleep 0`을 실행한다. 상태는 `pmset -g | grep SleepDisabled`로 확인한다(0이거나 줄이 없으면 정상).
