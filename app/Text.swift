// 앱에 보이는 글. 화면 코드에는 글을 직접 적지 않는다. 동물 이름은 Animal.swift에 있다.
import Foundation

/// 맥이나 이 앱에 정한 언어가 한국어면 한국어로, 아니면 영어로 보여 준다.
nonisolated let korean = Bundle.main.preferredLocalizations.first == "ko"
nonisolated func t(_ ko: String, _ en: String) -> String { korean ? ko : en }

enum Text {
    static let ruleCharging = t("충전 중에는 직접 끌 때까지 켜져 있습니다", "Plugged in, so it stays on until you turn it off")
    static let ruleWork = t("작업이 끝나면 꺼집니다", "Turns off when work is done")
    static let ruleWaiting = t("아직 작업이 없습니다. 작업이 시작됐다가 끝나면 꺼집니다", "No work yet. Turns off after work starts and ends")
    static let ruleOff = t("맥을 덮으면 바로 잠듭니다", "Your Mac sleeps when you close it")
    static let animal = t("동물", "Animal")
    static let untilDone = t("작업이 끝나면 끄기", "Turn off when work is done")
    static let untilDoneDetail = t("Claude Code와 Codex가 모두 3분 쉴 때", "When Claude Code and Codex are both idle for 3 minutes")
    static let settings = t("설정", "Settings")
    static let history = t("기록", "History")
    static let noHistory = t("아직 기록이 없습니다", "No history yet")
    static let back = t("뒤로", "Back")
    static let reduceMotionNote = t("macOS의 동작 줄이기가 켜져 있습니다", "Reduce Motion is on in macOS")
    static let openAtLogin = t("로그인할 때 열기", "Open at login")
    static let uninstall = t("앱 제거하기 전 설정 지우기…", "Remove settings before uninstalling…")
    static let quit = t("BatteryZoo 종료", "Quit BatteryZoo")
    static let quitTitle = t("잠자기 방지를 끄고 종료할까요?", "Keep awake is on. Turn it off and quit?")
    static let quitUnsureTitle = t("잠자기 방지가 켜져 있을 수 있습니다. 끄고 종료할까요?", "Keep awake may be on. Turn it off and quit?")
    static let quitDetail = t("켠 채 종료하면 맥을 덮어도 계속 깨어 있습니다. 가방에 넣으면 뜨거워질 수 있습니다.", "If you leave it on, your Mac stays awake with the lid closed even after BatteryZoo quits. It can get hot in a bag.")
    static let quitTurnOff = t("끄고 종료", "Turn Off and Quit")
    static let quitKeepOn = t("켠 채 종료", "Quit and Leave On")
    static let checking = t("상태 확인 중", "Checking status")
    static let unreadable = t("상태를 읽지 못했습니다.", "Could not read the status.")
    static let on = t("켜짐", "On")
    static let off = t("꺼짐", "Off")
    static let onWithoutAutoOff = t("켜짐 · 자동 꺼짐 오류", "On · Automatic turn-off failed")
    static let noAutoOff = t("자동으로 꺼지지 않으니 위 스위치로 꺼 주세요", "It won't turn off by itself. Use the switch above")
    static let attention = t("확인 필요", "Needs attention")
    static let keepAwake = t("잠자기 방지", "Keep awake")
    static let animate = t("동물 움직임", "Animate")
    static let openAtLoginFailed = t("로그인할 때 열기를 바꾸지 못했습니다", "Could not change Open at login")
    static let uninstallTitle = t("맥에 남긴 설정을 지울까요?", "Remove the settings left on this Mac?")
    static let uninstallDetail = t("잠자기 방지를 끄고, 암호 없이 켜고 끄는 권한과 자동 실행을 지웁니다. 관리자 암호가 필요합니다. 끝나면 앱을 휴지통에 버리세요.", "This turns off keep awake and removes the password-free permission and Open at login. An administrator password is required. Afterwards, move the app to the Trash.")
    static let uninstallConfirm = t("지우고 종료", "Remove and Quit")
    static let uninstallCanceled = t("설정을 지우지 않았습니다", "The settings were not removed")
    static let uninstallFailed = t("설정을 지우지 못했습니다", "Could not remove the settings")
    static let setupTitle = t("처음 한 번 관리자 암호가 필요합니다", "An administrator password is needed once")
    static let setupDetail = t("맥을 덮어도 깨어 있게 하는 설정만 앞으로 암호 없이 켜고 끄도록 허용합니다.\n(pmset disablesleep)\n\n이 앱은 암호를 보거나 저장하지 않습니다.", "This lets BatteryZoo turn one setting on and off without a password: the one that keeps your Mac awake with the lid closed (pmset disablesleep). The app never sees or stores your password.")
    static let setupConfirm = t("계속", "Continue")
    static let turnOnFailed = t("잠자기 방지를 켜지 못했습니다", "Could not turn on keep awake")
    static let turnOffFailed = t("잠자기 방지를 끄지 못했습니다", "Could not turn off keep awake")
    static let untilDoneFailed = t("작업이 끝나면 끄기를 바꾸지 못했습니다", "Could not change turning off when work ends")
    static let working = t("변경 중", "Working")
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
        if untilDone { return t("작업이 끝나면 꺼집니다.\n늦어도 \(duration(minutes)) 뒤나 배터리 \(floor)% 이하에서 꺼집니다.", "Turns off when work is done.\nAt the latest, in \(duration(minutes)) or at \(floor)% battery.") }
        return t("\(duration(minutes)) 뒤 또는 배터리 \(floor)% 이하에서 꺼집니다", "Turns off in \(duration(minutes)) or at \(floor)% battery")
    }

    static func lastOff(_ date: Date, reason: String, value: Int) -> String? {
        let at = time(date, withDay: !Calendar.current.isDateInToday(date))
        switch reason {
        case "done": return t("\(at)에 작업이 끝나 꺼짐", "Turned off because work was done (\(at))")
        case "battery": return t("\(at)에 배터리 \(value)% 이하로 꺼짐", "Turned off at \(value)% battery (\(at))")
        case "time": return t("\(at)에 충전기를 뺀 지 \(duration(value / 60)) 지나 꺼짐", "Turned off \(duration(value / 60)) after unplugging (\(at))")
        case "manual": return t("\(at)에 직접 끔", "You turned it off (\(at))")
        default: return nil
        }
    }

    static func time(_ date: Date, withDay: Bool) -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: korean ? "ko_KR" : "en_US")
        format.setLocalizedDateFormatFromTemplate(withDay ? "MMMdjmm" : "jmm")
        return format.string(from: date)
    }

    // 기록 화면의 한 칸. 날짜는 켠 날과 다를 때만 다시 적는다.
    static func period(_ session: Session) -> String {
        let start = time(session.start, withDay: true)
        guard case .off(let end, _, _) = session.end else { return start }
        return "\(start) – \(time(end, after: session.start))"
    }

    static func reason(_ session: Session) -> String {
        guard case .off(let end, let reason, let value) = session.end else {
            return session.end == .stillOn ? t("켜져 있음", "Still on") : t("꺼진 시각과 이유를 모름", "Unknown when or why it turned off")
        }
        let why = switch reason {
        case "done": t("작업이 끝나 꺼짐", "Work was done")
        case "battery": t("배터리 \(value)% 이하로 꺼짐", "Battery reached \(value)%")
        case "time": t("충전기를 뺀 지 \(duration(value / 60)) 지나 꺼짐", "\(duration(value / 60)) after unplugging")
        case "manual": t("직접 끔", "You turned it off")
        default: t("꺼진 이유를 모름", "Unknown reason")
        }
        return "\(why) · \(t("\(duration(max(0, Int(end.timeIntervalSince(session.start)) / 60))) 동안 켜짐", "on for \(duration(max(0, Int(end.timeIntervalSince(session.start)) / 60)))"))"
    }

    static func sleeps(_ session: Session) -> [(text: String, isProblem: Bool)] {
        var lines = session.sleptWhileOn.map { sleep in
            let at = time(sleep.from, after: session.start), length = duration(max(1, Int(sleep.to.timeIntervalSince(sleep.from)) / 60))
            return (t("켜져 있는데 \(length) 잠듦 (\(at))", "Slept \(length) while on (\(at))"), true)
        }
        if lines.isEmpty, session.end != .unseen { lines.append((t("켜져 있는 동안 잠들지 않음", "Did not sleep while on"), false)) }
        if let slept = session.sleptAfter, case .off(let end, _, _) = session.end {
            let at = time(slept, after: end)
            lines.append((t("꺼진 뒤 \(at)에 잠듦", "Slept after turning off (\(at))"), false))
        }
        return lines
    }

    private static func time(_ date: Date, after earlier: Date) -> String {
        time(date, withDay: !Calendar.current.isDate(date, inSameDayAs: earlier))
    }

    static func duration(_ minutes: Int) -> String {
        let hours = minutes / 60, rest = minutes % 60
        if hours == 0 { return t("\(rest)분", "\(rest) min") }
        return t("\(hours)시간", "\(hours) hr") + (rest == 0 ? "" : t(" \(rest)분", " \(rest) min"))
    }
}
