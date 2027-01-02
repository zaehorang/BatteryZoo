<div align="center">

<img src="images/icon.png" width="128" alt="">

# BatteryZoo

**덮어도 안 자쥬~ 배터리쥬!**

맥을 덮어도 잠들지 않게 해 주는 메뉴 막대 앱입니다.<br>긴 빌드나 코딩 작업을 돌려 두고 덮개를 닫을 때 씁니다.

**[맥용 앱 내려받기](https://github.com/zaehorang/BatteryZoo/releases/latest/download/BatteryZoo.zip)**
<!-- 앱스토어 링크를 넣을 자리 -->

[English](README.md) · **한국어** · [홈페이지](https://zaehorang.github.io/BatteryZoo/) · [지원](https://zaehorang.github.io/BatteryZoo/support.html#ko)

<img src="images/lid-ko.jpg" alt="맥을 덮어도 깨어 있게: 잠자기 방지를 켠 메뉴">

</div>

macOS 14 이상에서 쓸 수 있습니다. 무료이고 코드를 공개합니다. [처음 여는 방법](#앱-설치)

## 하는 일

| ![작업이 끝나면 알아서 꺼집니다: 저절로 꺼진 뒤의 메뉴](images/done-ko.jpg) | ![언제 켜고 꺼졌는지 한눈에: 이유와 시각이 보이는 기록 화면](images/history-ko.jpg) |
|---|---|

- 충전 중에는 직접 끌 때까지 켜져 있습니다. 다만 **작업이 끝나면 끄기**를 켜 두면 충전 중에도 작업이 끝난 뒤 꺼집니다.
- 충전기를 빼면 4시간 뒤, 또는 배터리가 20% 이하가 되면 저절로 꺼집니다.
- macOS가 맥이 뜨겁다고 알리면 저절로 꺼지고 맥이 잠들 수 있게 합니다. 덮개를 열어 두었을 때는 아주 뜨거울 때만 꺼집니다. 앱이 종료되어도 30초마다 확인합니다.
- **작업이 끝나면 끄기**를 켜 두면, 이 맥의 Claude Code와 Codex가 모두 3분 동안 쉴 때 꺼집니다. Claude Code가 백그라운드로 돌리는 명령도 작업으로 보므로, 개발 서버를 켜 두면 꺼지지 않습니다. 덮어 둔 맥은 그때 잠듭니다. 두 도구의 설정은 바꾸지 않습니다.
- **기록**에서 언제 켜고 꺼졌는지, 왜 꺼졌는지(작업 끝, 배터리, 시간, 뜨거워짐, 직접 끔), 맥이 언제 잠들었는지 볼 수 있습니다. 이유를 알 수 없으면 모른다고 보여 줍니다.
- 켜 둔 채 앱을 종료하면 끄고 종료할지 먼저 묻습니다. **켠 채 종료**를 고르면 앱을 종료한 뒤에도 맥이 계속 깨어 있습니다. 로그아웃하거나 맥을 끌 때는 묻지 않습니다.

> **잠자기 방지를 켠 채 가방에 넣지 마세요.** 덮어도 맥이 계속 돌아 뜨거워질 수 있습니다. 뜨거워지면 꺼지지만, 이미 뜨거워진 뒤입니다.

## 동물

<img src="images/animals-ko.jpg" alt="마음에 드는 동물을 고르세요: 토끼, 부엉이, 개구리를 고른 메뉴">

- 켜면 눈에 불꽃이 붙고, 끄면 하품하고 잠듭니다. 동물 11마리 중에서 고를 수 있고 깨어나는 동작이 저마다 다릅니다.
- 꺼질 때까지 남은 시간이나 배터리가 줄면 불꽃이 작아지고 꾸벅꾸벅 좁니다.
- 평소에는 1분에 한 번쯤만 움직입니다. 설정에서 **동물 움직임**을 끌 수 있고, macOS의 **동작 줄이기**를 켜 두면 움직이지 않습니다.

![동물 11마리가 깨어나 눈에 불꽃이 붙고, 힘이 빠지면 졸다가, 하품하고 잠든다](app/animals.gif)

## 앱 설치

**[BatteryZoo 내려받기](https://github.com/zaehorang/BatteryZoo/releases/latest/download/BatteryZoo.zip)** (macOS 14 이상)

> 초기 버전입니다. 앱을 열고 처음 설정하고 켜고 끄는 것은 macOS 15와 26의 깨끗한 가상 맥(Apple 칩, Intel)에서 시험했습니다. Intel 맥북을 덮는 것과 macOS 14는 아직 시험하지 못했습니다. 문제가 있으면 [Issues](https://github.com/zaehorang/BatteryZoo/issues)에 알려 주세요.

1. 내려받은 zip을 풀고, `BatteryZoo.app`을 응용 프로그램 폴더로 옮긴 뒤 엽니다.
2. Apple의 확인(공증)을 받지 않은 앱이라 처음에는 macOS가 막습니다. 경고를 닫고 **시스템 설정 > 개인정보 보호 및 보안**에서 **그래도 열기**를 누릅니다. 이 단추는 앱을 열어 본 뒤 약 1시간 동안 보입니다. ([Apple 안내](https://support.apple.com/ko-kr/guide/mac-help/mh40616/mac))
3. 메뉴 막대의 동물을 누르고 **잠자기 방지** 스위치를 켭니다. 처음 한 번만 관리자 암호를 묻습니다.

앱은 한국어, 영어, 일본어, 중국어(간체)로 나옵니다. 맥의 언어를 따르고, 그 밖의 언어에서는 영어로 보입니다.

내려받은 파일을 믿기 어렵다면 코드를 보고 `app/build.sh`로 직접 만들어 쓸 수 있습니다. Xcode가 필요합니다.

## 스킬 설치

채팅으로 켜고 끄는 스킬도 함께 들어 있습니다. Claude Code, Codex처럼 `SKILL.md`를 읽는 에이전트에서 “turn on”, “잠자기 방지 꺼 줘”처럼 입력해 쓸 수 있습니다. 앱 없이도 작동하고, 앱과 함께 쓰면 상태를 공유합니다.

```bash
npx skills add zaehorang/BatteryZoo
```

## 맥에서 바뀌는 것

| 위치 | 내용 |
|---|---|
| `pmset disablesleep` | 켜면 1, 끄면 0. 잠자기를 막는 macOS 설정 |
| `/etc/sudoers.d/keep-awake` | 위 설정을 켜고 끄는 두 명령만 암호 없이 실행하도록 허용 |
| `~/Library/LaunchAgents/local.keep-awake.plist` | 켜져 있는 동안 30초마다 자동 꺼짐을 확인 |
| `~/.local/state/keep-awake/` | 켜고 끈 기록과 자동 꺼짐 스크립트 |

앱은 관리자 암호를 보거나 저장하지 않으며 네트워크를 쓰지 않습니다.

### 작업이 끝났는지 아는 방법

켜 둔 동안 30초마다 Claude Code의 세션 상태(`~/.claude/sessions`)와 Codex가 열어 둔 작업 기록(`~/.codex/sessions`)을 이 맥에서만 읽습니다. 두 형식 모두 공식 문서에 없어서 도구가 업데이트되면 맞지 않을 수 있습니다. 확실하지 않은 상태는 작업 중으로 봅니다. 다만 영영 켜져 있지 않도록, 알아볼 수 없는 Codex 기록은 마지막으로 바뀐 지 1시간이 지나면 끝난 것으로 봅니다.

- Claude Code가 답이나 허락을 기다리는 동안은 작업 중으로 봅니다.
- 켠 뒤에 작업을 한 번이라도 봐야 꺼집니다.
- 원격으로 접속해 쓰던 세션이 쉬고 있으면 맥이 잠들어 연결이 끊깁니다.

## 제거

메뉴 막대의 동물을 누르고 **설정**에서 **앱 제거하기 전 설정 지우기…** 항목을 누른 뒤 앱을 휴지통에 버립니다. 스킬만 쓴다면 `scripts/keep-awake.sh uninstall`을 실행합니다. 앱만 지우면 위 설정이 남습니다.

문제가 생기면 터미널에서 `sudo pmset -a disablesleep 0`을 실행하면 원래대로 돌아갑니다.

## 개발

Xcode 26 이상이 필요합니다.

```bash
tests/test.sh         # 가짜 시스템 명령으로 스크립트 시험
tests/app-test.sh     # 가짜 스크립트로 앱의 패널과 움직임 시험
app/build.sh          # build/BatteryZoo.app
app/build.sh images   # 아이콘과 위 움직이는 그림 다시 만들기
```

앱에 보이는 글은 `app/Text.swift`에, 동물 이름은 `app/Animal.swift`에 네 언어를 나란히 적습니다.

### 배포

`app/build.sh`의 `VERSION`을 바꾸고 실행하면 `build/BatteryZoo.zip`이 만들어집니다. 이 파일을 Releases에 올립니다. 내려받기 링크가 늘 최신 파일을 가리키도록 파일 이름은 바꾸지 않고, 시험판(pre-release)으로 표시하지 않습니다. Apple 인증서는 필요하지 않습니다.

## 라이선스

MIT
