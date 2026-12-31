// 앱에 보이는 글. 화면 코드에는 글을 직접 적지 않는다. 동물 이름은 Animal.swift에 있다.
import Foundation

/// 맥이나 이 앱에 정한 언어가 한국어면 한국어로, 아니면 영어로 보여 준다.
nonisolated let korean = Bundle.main.preferredLocalizations.first == "ko"
nonisolated func t(_ ko: String, _ en: String) -> String { korean ? ko : en }

enum Text {
    static let animal = t("동물", "Animal")
    static let checking = t("상태를 확인하는 중", "Checking status")
    static let quit = t("아이콘 종료", "Quit BatteryZoo")
    static let unreadable = t("상태를 읽지 못했습니다.", "Could not read the status.")
    static let off = t("꺼짐", "Off")
    static let attention = t("확인 필요", "Needs attention")
    static let keepAwake = t("잠자기 방지", "Keep Awake")
    static let turnOn = t("켜기", "Turn On")
    static let turnOnUntilDone = t("Claude·Codex 작업이 끝날 때까지 켜기", "Turn On Until Claude and Codex Finish")
    static let turnOff = t("끄기", "Turn Off")
    static let turnOffWhenDone = t("Claude·Codex 작업이 끝나면 끄기", "Turn Off When Claude and Codex Finish")
    static let animateReduced = t("움직이기 (macOS 동작 줄이기가 켜져 있음)", "Animate (Reduce Motion is on in macOS)")
    static let animate = t("움직이기", "Animate")
    static let openAtLogin = t("로그인할 때 열기", "Open at Login")
    static let uninstall = t("앱 제거하기 전 설정 지우기…", "Remove Settings Before Uninstalling…")
    static let openAtLoginFailed = t("로그인할 때 열기를 바꾸지 못했습니다", "Could not change Open at Login")
    static let uninstallTitle = t("맥에 남긴 설정을 지울까요?", "Remove the settings left on this Mac?")
    static let uninstallDetail = t("잠자기 방지를 끄고, 암호 없이 켜고 끄는 허용과 자동 실행을 없앱니다. 관리자 암호가 필요합니다. 끝나면 앱을 휴지통에 버리면 됩니다.", "This turns off Keep Awake and removes the password-free permission and Open at Login. An administrator password is required. Afterwards, move the app to the Trash.")
    static let uninstallConfirm = t("지우고 종료", "Remove and Quit")
    static let uninstallFailed = t("설정을 지우지 못했습니다", "Could not remove the settings")
    static let setupTitle = t("처음 한 번 관리자 암호가 필요합니다", "An administrator password is needed once")
    static let setupDetail = t("맥을 덮어도 깨어 있게 하는 설정(pmset disablesleep)만 앞으로 암호 없이 켜고 끄도록 허용합니다. 이 앱은 암호를 보거나 저장하지 않습니다.", "This lets BatteryZoo turn one setting on and off without a password: the one that keeps your Mac awake with the lid closed (pmset disablesleep). The app never sees or stores your password.")
    static let setupConfirm = t("계속", "Continue")
    static let turnOnFailed = t("잠자기 방지를 켜지 못했습니다", "Could not turn on Keep Awake")
    static let turnOffFailed = t("잠자기 방지를 끄지 못했습니다", "Could not turn off Keep Awake")
    static let untilDoneFailed = t("작업이 끝나면 끄기를 바꾸지 못했습니다", "Could not change turning off when work ends")
    static let working = t("바꾸는 중", "Working")
    static let cancel = t("취소", "Cancel")

    // keep-awake.sh의 status가 출력하는 줄의 앞부분. 스크립트와 같아야 한다.
    static let untilDonePrefix = t("작업이 끝나면 끄기: ", "Off when work ends: ")
    static let onPrefix = t("켜짐:", "On:")
    static let offPrefix = t("꺼짐:", "Off:")

    static func on(for duration: String?) -> String {
        guard let duration else { return t("켜짐", "On") }
        return t("켜짐 · 켠 지 \(duration)", "On for \(duration)")
    }

    static func duration(minutes: Int) -> String {
        minutes < 60 ? t("\(minutes)분", "\(minutes)m")
            : t("\(minutes / 60)시간 \(minutes % 60)분", "\(minutes / 60)h \(minutes % 60)m")
    }
}
