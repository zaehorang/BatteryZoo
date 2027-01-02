<div align="center">

<img src="images/icon.png" width="128" alt="">

# BatteryZoo

**Lid down. Eyes open.**

A menu bar app that keeps your Mac awake with the lid closed.<br>Use it when you leave a long build or a coding agent running and want to close the lid.

**[Download for Mac](https://github.com/zaehorang/BatteryZoo/releases/latest/download/BatteryZoo.zip)**
<!-- App Store link goes here -->

**English** · [한국어](README.ko.md) · [Website](https://zaehorang.github.io/BatteryZoo/) · [Support](https://zaehorang.github.io/BatteryZoo/support.html#en)

<img src="images/lid-en.jpg" alt="Stay awake with the lid closed: the menu with Keep awake switched on">

</div>

macOS 14 or later. Free and open source. [How to open it the first time](#install-the-app)

## What it does

| ![Turns off when the work is done: the menu after it turned itself off](images/done-en.jpg) | ![See when it was on: the History screen with reasons and times](images/history-en.jpg) |
|---|---|

- While plugged in, it stays on until you turn it off. The exception is **Turn off when work is done**, which turns it off after work ends even while plugged in.
- After you unplug, it turns itself off after 4 hours, or sooner if the battery reaches 20%.
- If macOS reports that your Mac is hot, it turns off and lets the Mac sleep. With the lid open, it waits until the heat is critical. It checks every 30 seconds, even if the app has quit. If heavy work makes your Mac hot, you can switch off **Turn off when hot** in Settings. It then turns off only when the heat is critical.
- Switch on **Turn off when work is done** and it turns off once Claude Code and Codex on this Mac have both been idle for 3 minutes. Commands that Claude Code runs in the background count as work, including a dev server left running. If the lid is closed, the Mac then goes to sleep. It does not change the settings of either tool.
- **History** shows when it was on, why it turned off (work was done, the battery or time limit was reached, your Mac got hot, or you turned it off), and when your Mac slept. If the reason is unknown, it says so.
- If you quit the app while it is on, it asks whether to turn it off first. If you choose **Quit and Leave On**, your Mac keeps staying awake without the app. Logging out or shutting down does not ask.

> **Do not put your Mac in a bag while this is on.** It keeps running with the lid closed and can get hot. It turns off if it gets hot, but only after it is already hot.

## The animals

<img src="images/animals-en.jpg" alt="Pick your animal: the menu with a rabbit, an owl and a frog">

- When it is on, your animal's eyes light up with flames. When you turn it off, it yawns and falls asleep. Pick from 11 animals, each with its own way of waking up.
- As the battery or the battery time limit runs down, the flames shrink and the animal starts to nod off.
- It normally moves only about once a minute. You can turn this off with **Animate** in Settings, and it stays still when Reduce Motion is on in macOS.

![Eleven animals wake up with flames in their eyes, doze off as energy runs low, then yawn and fall asleep](app/animals.gif)

## Install the app

**[Download BatteryZoo](https://github.com/zaehorang/BatteryZoo/releases/latest/download/BatteryZoo.zip)** (macOS 14 or later)

> This is an early version. Opening the app, setting it up, and turning it on and off were tested on clean virtual Macs with macOS 15 and 26, on Apple silicon and Intel. Not tested yet: closing the lid on an Intel MacBook, and macOS 14. If something goes wrong, please open an [issue](https://github.com/zaehorang/BatteryZoo/issues).

1. Unzip the download, move `BatteryZoo.app` to your Applications folder, and open it.
2. The first time, macOS asks whether to open an app downloaded from the internet. Click **Open**. The app is notarized by Apple.
3. Click the animal in the menu bar and switch on **Keep awake**. It asks for an administrator password the first time only.

The app is in English, Korean, Japanese, and Simplified Chinese. It follows your Mac's language and uses English for any other language. You can pick a different one under **Language** in Settings.

If you would rather not trust the download, read the code and build it yourself with `app/build.sh`. You need Xcode 26 or later.

## Install the skill

A skill is included too, so you can turn it on and off by asking your coding agent. It works with agents that read `SKILL.md`, such as Claude Code and Codex. Say things like "turn on" or "keep my Mac awake". It works without the app, and shares its state with the app if you use both.

```bash
npx skills add zaehorang/BatteryZoo
```

## What changes on your Mac

| Location | What it is |
|---|---|
| `pmset disablesleep` | 1 when on, 0 when off. The macOS setting that prevents sleep |
| `/etc/sudoers.d/keep-awake` | Allows only the two commands that switch this setting to run without a password |
| `~/Library/LaunchAgents/local.keep-awake.plist` | Checks every 30 seconds, while on, whether it is time to turn off |
| `~/.local/state/keep-awake/` | When it was on and off, and the script that turns it off |

The app never sees or stores your administrator password, and it does not use the network.

### How it knows the work is done

While it is on, it reads Claude Code's session status (`~/.claude/sessions`) and the logs Codex has open (`~/.codex/sessions`) every 30 seconds, on this Mac only. Neither format is officially documented, so an update to either tool may break this. If a status is unclear, it counts as still working. A Codex log it can't read counts as working until an hour after its last change, so it doesn't stay on forever.

- Claude waiting for your answer or permission does not count as done.
- It only turns off after it has seen some work since you turned it on.
- If you are connected remotely and that session is idle, the Mac goes to sleep and you are disconnected.

## Uninstall

Click the animal, open **Settings**, and choose **Remove settings before uninstalling…**, then move the app to the Trash. If you only use the skill, run `scripts/keep-awake.sh uninstall`. Deleting just the app leaves the settings above in place.

If something goes wrong, run `sudo pmset -a disablesleep 0` in Terminal to restore normal sleep.

## Development

You need Xcode 26 or later.

```bash
tests/test.sh         # test the script with fake system commands
tests/app-test.sh     # test the app's panel and motion with a fake script
app/build.sh          # build/BatteryZoo.app
app/build.sh images   # rebuild the icon and redraw the animation above
```

Visible text lives in `app/Text.swift`, and animal names in `app/Animal.swift`, with all four languages side by side.

### Release

Change `VERSION` in `app/build.sh` and run it to create `build/BatteryZoo.zip`, then upload that file to Releases. Keep the file name and do not mark it as a pre-release, so the download link always points to the latest version. No Apple certificate is needed.

## License

MIT
