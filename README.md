# KeepAwake

맥북을 덮어도 잠들지 않게 켜고 끄는 메뉴 막대 앱과 에이전트용 스킬입니다. 긴 빌드나 코딩 에이전트를 돌려 두고 덮개를 닫을 때 씁니다.

![동물 11마리. 켜져 있으면 눈에 불꽃이 있고, 꺼져 있으면 잠든 얼굴이다](app/animals.png)

- 켜져 있으면 눈에 불꽃이 붙고, 꺼져 있으면 잠든 얼굴이 됩니다. 동물은 메뉴에서 고릅니다.
- 충전 중에는 끌 때까지 켜져 있습니다.
- 충전기를 빼면 4시간 뒤, 또는 배터리가 20% 이하가 되면 저절로 꺼집니다.

> **켠 채로 가방에 넣지 마세요.** 덮어도 맥이 계속 돌아 뜨거워질 수 있고, 온도를 보고 꺼지는 기능은 없습니다.

## 앱 설치

macOS 14 이상이 필요합니다.

1. [Releases](https://github.com/zaehorang/keep-awake/releases)에서 zip을 내려받아 풀고, `KeepAwake.app`을 응용 프로그램 폴더로 옮겨 엽니다.
2. 메뉴 막대의 동물을 누르고 **켜기**를 고릅니다. 처음 한 번만 관리자 암호를 묻습니다.

## 스킬 설치

Claude Code, Codex처럼 `SKILL.md`를 읽는 에이전트에서 "turn on", "잠자기 방지 꺼 줘"처럼 말해 쓸 수 있습니다. 앱 없이도 작동하고, 앱과 함께 쓰면 상태를 공유합니다.

```bash
npx skills add zaehorang/keep-awake
```

## 맥에서 바뀌는 것

| 위치 | 내용 |
|---|---|
| `pmset disablesleep` | 켜면 1, 끄면 0. 잠자기를 막는 macOS 설정 |
| `/etc/sudoers.d/keep-awake` | 위 설정을 켜고 끄는 두 명령만 암호 없이 실행하도록 허용 |
| `~/Library/LaunchAgents/local.keep-awake.plist` | 켜져 있는 동안 30초마다 자동 꺼짐을 확인 |
| `~/.local/state/keep-awake/` | 켠 시각과 자동 꺼짐 스크립트 |

앱은 관리자 암호를 보거나 저장하지 않으며 네트워크를 쓰지 않습니다.

## 제거

앱 메뉴에서 **제거 준비…** 를 누른 뒤 앱을 휴지통에 버립니다. 스킬만 쓴다면 `scripts/keep-awake.sh uninstall`을 실행합니다. 앱만 지우면 위 설정이 남습니다.

문제가 생기면 터미널에서 `sudo pmset -a disablesleep 0`을 실행하면 원래대로 돌아갑니다.

## 개발

Xcode가 필요합니다.

```bash
tests/test.sh      # 가짜 시스템 명령으로 스크립트 시험
app/build.sh       # build/KeepAwake.app
```

### 배포

Developer ID Application 인증서가 키체인에 있어야 하고, `xcrun notarytool store-credentials keep-awake`로 Apple 인증 정보를 한 번 저장해야 합니다. 버전은 `app/build.sh`의 `VERSION`에서 바꿉니다.

```bash
app/build.sh release   # 서명, Apple 인증, zip 만들기
```

## 라이선스

MIT
