// 앱에 보이는 글. 화면 코드에는 글을 직접 적지 않는다. 동물 이름은 Animal.swift에 있다.
import Foundation

/// 맥이나 이 앱에 정한 언어가 한국어면 한국어로, 아니면 영어로 보여 준다.
nonisolated let korean = Bundle.main.preferredLocalizations.first == "ko"
nonisolated func t(_ ko: String, _ en: String) -> String { korean ? ko : en }

enum Text {
    static let ruleCharging = t("충전 중에는 끌 때까지 켜져 있습니다", "Plugged in, so it stays on until you turn it off")
    static let ruleWork = t("작업이 끝나면 꺼집니다", "Turns off when work is done")
    static let ruleWaiting = t("작업을 기다리는 중이고, 작업이 끝나면 꺼집니다", "Waiting for work. Turns off when it is done")
    static let ruleOff = t("맥을 덮으면 바로 잠듭니다", "Your Mac sleeps when you close it")
    static let animal = t("동물", "Animal")
    static let untilDone = t("작업이 끝나면 끄기", "Turn off when work is done")
    static let untilDoneDetail = t("Claude와 Codex가 모두 쉴 때", "After Claude and Codex both go idle")
    static let settings = t("설정", "Settings")
    static let back = t("뒤로", "Back")
    static let reduceMotionNote = t("macOS의 동작 줄이기가 켜져 있습니다", "Reduce Motion is on in macOS")
    static let openAtLogin = t("로그인할 때 열기", "Open at login")
    static let uninstall = t("앱 제거하기 전 설정 지우기…", "Remove settings before uninstalling…")
    static let quit = t("BatteryZoo 종료", "Quit BatteryZoo")
    static let quitTitle = t("잠자기 방지가 켜져 있습니다. 끄고 종료할까요?", "Keep awake is on. Turn it off and quit?")
    static let quitUnsureTitle = t("잠자기 방지가 켜져 있을 수 있습니다. 끄고 종료할까요?", "Keep awake may be on. Turn it off and quit?")
    static let quitDetail = t("켠 채 종료하면 앱이 없어도 맥을 덮었을 때 계속 깨어 있습니다. 가방에 넣으면 뜨거워질 수 있습니다.", "If you leave it on, your Mac stays awake with the lid closed even after BatteryZoo quits. It can get hot in a bag.")
    static let quitTurnOff = t("끄고 종료", "Turn Off and Quit")
    static let quitKeepOn = t("켠 채 종료", "Quit and Leave On")
    static let checking = t("상태를 확인하는 중", "Checking status")
    static let unreadable = t("상태를 읽지 못했습니다.", "Could not read the status.")
    static let on = t("켜짐", "On")
    static let off = t("꺼짐", "Off")
    static let noAutoOff = t("켜져 있지만 자동 꺼짐이 작동하지 않습니다. 스위치를 눌러 꺼 주세요.", "It is on, but automatic turn-off is not working. Please turn it off.")
    static let attention = t("확인 필요", "Needs attention")
    static let keepAwake = t("잠자기 방지", "Keep awake")
    static let animate = t("움직이기", "Animate")
    static let openAtLoginFailed = t("로그인할 때 열기를 바꾸지 못했습니다", "Could not change Open at login")
    static let uninstallTitle = t("맥에 남긴 설정을 지울까요?", "Remove the settings left on this Mac?")
    static let uninstallDetail = t("잠자기 방지를 끄고, 암호 없이 켜고 끄는 허용과 자동 실행을 없앱니다. 관리자 암호가 필요합니다. 끝나면 앱을 휴지통에 버리면 됩니다.", "This turns off keep awake and removes the password-free permission and Open at login. An administrator password is required. Afterwards, move the app to the Trash.")
    static let uninstallConfirm = t("지우고 종료", "Remove and Quit")
    static let uninstallCanceled = t("설정을 지우지 않았습니다", "The settings were not removed")
    static let uninstallFailed = t("설정을 지우지 못했습니다", "Could not remove the settings")
    static let setupTitle = t("처음 한 번 관리자 암호가 필요합니다", "An administrator password is needed once")
    static let setupDetail = t("맥을 덮어도 깨어 있게 하는 설정(pmset disablesleep)만 앞으로 암호 없이 켜고 끄도록 허용합니다. 이 앱은 암호를 보거나 저장하지 않습니다.", "This lets BatteryZoo turn one setting on and off without a password: the one that keeps your Mac awake with the lid closed (pmset disablesleep). The app never sees or stores your password.")
    static let setupConfirm = t("계속", "Continue")
    static let turnOnFailed = t("잠자기 방지를 켜지 못했습니다", "Could not turn on keep awake")
    static let turnOffFailed = t("잠자기 방지를 끄지 못했습니다", "Could not turn off keep awake")
    static let untilDoneFailed = t("작업이 끝나면 끄기를 바꾸지 못했습니다", "Could not change turning off when work ends")
    static let working = t("바꾸는 중", "Working")
    static let cancel = t("취소", "Cancel")

    // keep-awake.sh의 status가 출력하는 줄의 앞부분. 스크립트와 같아야 한다.
    static let untilDonePrefix = t("작업이 끝나면 끄기: ", "Off when work ends: ")
    static let onPrefix = t("켜짐:", "On:")
    static let warningPrefix = t("주의:", "Warning:")
    static let offPrefix = t("꺼짐:", "Off:")

    static func on(minutes: Int?) -> String {
        guard let minutes else { return " " }
        return minutes < 1 ? t("방금 켬", "Just turned on") : t("켠 지 \(duration(minutes))", "On for \(duration(minutes))")
    }

    static func ruleBattery(minutes: Int, floor: Int, untilDone: Bool) -> String {
        if untilDone { return t("작업이 끝나거나 \(duration(minutes)) 뒤, 배터리 \(floor)%에서 꺼집니다", "Turns off when work is done, in \(duration(minutes)), or at \(floor)%") }
        return t("\(duration(minutes)) 뒤 또는 배터리 \(floor)%에서 꺼집니다", "Turns off in \(duration(minutes)) or at \(floor)% battery")
    }

    static func lastOff(_ date: Date, reason: String, value: Int) -> String? {
        let format = DateFormatter()
        format.locale = Locale(identifier: korean ? "ko_KR" : "en_US")
        format.setLocalizedDateFormatFromTemplate(Calendar.current.isDateInToday(date) ? "jmm" : "MMMdjmm")
        let at = format.string(from: date)
        switch reason {
        case "done": return t("\(at)에 작업이 끝나서 꺼졌습니다", "Turned off because work was done (\(at))")
        case "battery": return t("\(at)에 배터리가 \(value)% 이하가 되어 꺼졌습니다", "Turned off at \(value)% battery (\(at))")
        case "time": return t("\(at)에 충전기를 뺀 지 \(duration(value / 60))이 지나 꺼졌습니다", "Turned off \(duration(value / 60)) after unplugging (\(at))")
        case "manual": return t("\(at)에 직접 껐습니다", "You turned it off (\(at))")
        default: return nil
        }
    }

    static func duration(_ minutes: Int) -> String {
        let hours = minutes / 60, rest = minutes % 60
        if hours == 0 { return t("\(rest)분", "\(rest) min") }
        return t("\(hours)시간", "\(hours) hr") + (rest == 0 ? "" : t(" \(rest)분", " \(rest) min"))
    }
}
