// 앱에 보이는 글. 화면 코드에는 글을 직접 적지 않는다. 동물 이름은 Animal.swift에 있다.
import Foundation

enum Language: String, CaseIterable {
    case ko, en, ja, zh = "zh-Hans"
    var name: String { switch self { case .ko: "한국어"; case .en: "English"; case .ja: "日本語"; case .zh: "简体中文" } }
}

/// 설정에서 고른 언어. 고르지 않았으면 맥의 언어를 따르고, 지원하지 않는 언어면 영어로 보여 준다.
nonisolated var chosenLanguage: Language? { UserDefaults.standard.string(forKey: "language").flatMap(Language.init) }
nonisolated let macLanguage = Language(rawValue: Bundle.main.preferredLocalizations.first ?? "") ?? .en
nonisolated var language: Language { chosenLanguage ?? macLanguage }
nonisolated var wideLetters: Bool { language != .en }    // 한글, 가나, 한자는 줄 사이를 더 띄운다.
nonisolated func t(_ ko: String, _ en: String, _ ja: String, _ zh: String) -> String {
    switch language { case .ko: ko; case .en: en; case .ja: ja; case .zh: zh }
}

enum Text {
    static var ruleCharging: String { t("충전 중에는 직접 끌 때까지 켜져 있습니다", "Plugged in, so it stays on\nuntil you turn it off",
                                "充電中は手動でオフにするまでオンのままです", "充电时会保持开启，直到手动关闭") }
    static var ruleWork: String { t("작업이 끝나면 꺼집니다", "Turns off when work is done", "作業が終わるとオフになります", "任务完成后会关闭") }
    static var ruleWaiting: [String] {
        [t("아직 작업이 없습니다", "No work yet", "まだ作業がありません", "目前没有任务"),
         t("작업이 시작됐다가 끝나면 꺼집니다", "Turns off after work starts and ends", "作業が始まり、終わるとオフになります", "任务开始并完成后会关闭")]
    }
    static var heat: String { t("뜨거워질 수 있으니 가방에 넣기 전에 꺼 주세요", "Can get hot. Turn off before putting it in a bag",
                        "熱くなるので、\nバッグに入れる前にオフにしてください", "可能会发热，放进包里之前请先关闭") }
    static var ruleOff: String { t("맥을 덮으면 바로 잠듭니다", "Your Mac sleeps when you close it", "Macを閉じるとすぐにスリープします", "合上 Mac 后会立即睡眠") }
    static var animal: String { t("동물", "Animal", "動物", "动物") }
    static var untilDone: String { t("작업이 끝나면 끄기", "Turn off when work is done", "作業が終わったらオフ", "任务完成后关闭") }
    static var untilDoneDetail: String { t("Claude Code와 Codex가 모두 3분 쉴 때", "When Claude Code and Codex are both idle for 3 minutes",
                                   "Claude CodeとCodexが3分間アイドルなら", "Claude Code 和 Codex 均空闲 3 分钟时") }
    static var settings: String { t("설정", "Settings", "設定", "设置") }
    static var history: String { t("기록", "History", "履歴", "记录") }
    static var noHistory: String { t("아직 기록이 없습니다", "No history yet", "まだ履歴がありません", "还没有记录") }
    static var back: String { t("뒤로", "Back", "戻る", "返回") }
    static var reduceMotionNote: String { t("macOS의 동작 줄이기가 켜져 있습니다", "Reduce Motion is on in macOS", "macOSの「視差効果を減らす」がオンです", "macOS 的“减弱动态效果”已打开") }
    static var whenHot: String { t("뜨거우면 끄기", "Turn off when hot", "熱くなったらオフ", "过热时关闭") }
    static func whenHotDetail(_ on: Bool) -> String {
        on ? t("덮은 맥이 뜨거워지면 꺼집니다", "Turns off if it gets hot with the lid closed", "閉じたMacが熱くなるとオフになります", "合上的 Mac 变热时关闭")
            : t("아주 뜨거울 때만 꺼집니다", "Turns off only if it gets very hot", "とても熱くなったときだけオフになります", "仅在非常热时关闭")
    }
    static var openAtLogin: String { t("로그인할 때 열기", "Open at login", "ログイン時に開く", "登录时打开") }
    static var languageTitle: String { t("언어", "Language", "言語", "语言") }
    static var sameAsMac: String { t("맥 설정 따르기", "Same as Mac", "Macの設定に合わせる", "跟随 Mac 设置") }
    static var uninstall: String { t("앱 제거하기 전 설정 지우기…", "Remove settings before uninstalling…", "アプリを削除する前に設定を消去…", "卸载前移除设置…") }
    static var quit: String { t("BatteryZoo 종료", "Quit BatteryZoo", "BatteryZooを終了", "退出 BatteryZoo") }
    static var quitTitle: String { t("잠자기 방지를 끄고 종료할까요?", "Keep awake is on. Turn it off and quit?", "スリープ防止をオフにして終了しますか？", "要关闭“防止睡眠”并退出吗？") }
    static var quitUnsureTitle: String { t("잠자기 방지가 켜져 있을 수 있습니다. 끄고 종료할까요?", "Keep awake may be on. Turn it off and quit?",
                                   "スリープ防止がオンかもしれません。オフにして終了しますか？", "“防止睡眠”可能仍在开启。要关闭并退出吗？") }
    static var quitDetail: String { t("켠 채 종료하면 맥을 덮어도 계속 깨어 있습니다. 가방에 넣으면 뜨거워질 수 있습니다.",
                              "If you leave it on, your Mac stays awake with the lid closed even after BatteryZoo quits. It can get hot in a bag.",
                              "オンのまま終了すると、Macを閉じてもスリープしません。バッグに入れると熱くなることがあります。",
                              "如果保持开启并退出，合上 Mac 后它仍不会睡眠。放进包里可能会发热。") }
    static var quitTurnOff: String { t("끄고 종료", "Turn Off and Quit", "オフにして終了", "关闭并退出") }
    static var quitKeepOn: String { t("켠 채 종료", "Quit and Leave On", "オンのまま終了", "保持开启并退出") }
    static var checking: String { t("상태 확인 중", "Checking status", "状態を確認中", "正在检查状态") }
    static var unreadable: String { t("상태를 읽지 못했습니다.", "Could not read the status.", "状態を読み取れませんでした。", "无法读取状态。") }
    static var on: String { t("켜짐", "On", "オン", "已开启") }
    static var off: String { t("꺼짐", "Off", "オフ", "已关闭") }
    static var onWithoutAutoOff: String { t("켜짐 · 자동 꺼짐 오류", "On · Automatic turn‑off failed", "オン · 自動オフのエラー", "已开启 · 自动关闭出错") }
    static var noAutoOff: String { t("자동으로 꺼지지 않으니 위 스위치로 꺼 주세요", "It won't turn off by itself.\nUse the switch above",
                             "自動ではオフになりません。\n上のスイッチでオフにしてください", "不会自动关闭，请用上面的开关关闭") }
    static var attention: String { t("확인 필요", "Needs attention", "確認が必要です", "需要检查") }
    static var keepAwake: String { t("잠자기 방지", "Keep awake", "スリープ防止", "防止睡眠") }
    static var behavior: String { t("동작", "Behavior", "動作", "行为") }
    static var display: String { t("화면", "Display", "表示", "显示") }
    static var animate: String { t("동물 움직임", "Animate", "動物の動き", "动物动画") }
    static var openAtLoginFailed: String { t("로그인할 때 열기를 바꾸지 못했습니다", "Could not change Open at login", "「ログイン時に開く」を変更できませんでした", "无法更改“登录时打开”") }
    static var uninstallTitle: String { t("맥에 남긴 설정을 지울까요?", "Remove the settings left on this Mac?", "Macに残した設定を消去しますか？", "要移除留在这台 Mac 上的设置吗？") }
    static var uninstallDetail: String { t("잠자기 방지를 끄고, 암호 없이 켜고 끄는 권한과 자동 실행을 지웁니다. 관리자 암호가 필요합니다. 끝나면 앱을 휴지통에 버리세요.",
                                   "This turns off keep awake and removes the password-free permission and Open at login. An administrator password is required. Afterwards, move the app to the Trash.",
                                   "スリープ防止をオフにし、パスワードなしで切り替える許可と自動起動を消去します。管理者のパスワードが必要です。終わったら、アプリをゴミ箱に入れてください。",
                                   "这会关闭“防止睡眠”，并移除免密码开关的权限和登录时打开。需要管理员密码。完成后，请将 App 移到废纸篓。") }
    static var uninstallConfirm: String { t("지우고 종료", "Remove and Quit", "消去して終了", "移除并退出") }
    static var uninstallCanceled: String { t("설정을 지우지 않았습니다", "The settings were not removed", "設定は消去されていません", "设置未移除") }
    static var uninstallFailed: String { t("설정을 지우지 못했습니다", "Could not remove the settings", "設定を消去できませんでした", "无法移除设置") }
    static var setupTitle: String { t("처음 한 번 관리자 암호가 필요합니다", "An administrator password is needed once", "最初に一度だけ管理者のパスワードが必要です", "首次使用需要输入一次管理员密码") }
    static var setupDetail: String { t("맥을 덮어도 깨어 있게 하는 설정만 앞으로 암호 없이 켜고 끄도록 허용합니다.\n(pmset disablesleep)\n\n이 앱은 암호를 보거나 저장하지 않습니다.",
                               "This lets BatteryZoo turn one setting on and off without a password: the one that keeps your Mac awake with the lid closed (pmset disablesleep). The app never sees or stores your password.",
                               "Macを閉じてもスリープさせない設定だけを、今後パスワードなしで切り替えられるようにします。\n(pmset disablesleep)\n\nこのアプリがパスワードを見たり保存したりすることはありません。",
                               "这将允许以后免密码开关一项设置，即合上 Mac 后仍保持唤醒。\n(pmset disablesleep)\n\n本 App 不会看到或保存你的密码。") }
    static var setupConfirm: String { t("계속", "Continue", "続ける", "继续") }
    static var turnOnFailed: String { t("잠자기 방지를 켜지 못했습니다", "Could not turn on keep awake", "スリープ防止をオンにできませんでした", "无法开启“防止睡眠”") }
    static var turnOffFailed: String { t("잠자기 방지를 끄지 못했습니다", "Could not turn off keep awake", "スリープ防止をオフにできませんでした", "无法关闭“防止睡眠”") }
    static var untilDoneFailed: String { t("작업이 끝나면 끄기를 바꾸지 못했습니다", "Could not change turning off when work ends", "「作業が終わったらオフ」を変更できませんでした", "无法更改“任务完成后关闭”") }
    static var working: String { t("변경 중", "Working", "変更中", "正在更改") }
    static var cancel: String { t("취소", "Cancel", "キャンセル", "取消") }

    // keep-awake.sh의 status가 출력하는 줄의 앞부분. 스크립트와 같아야 한다. status는 한국어와 영어로만 나온다.
    static var untilDonePrefix: String { language == .ko ? "작업이 끝나면 끄기: " : "Off when work ends: " }
    static var onPrefix: String { language == .ko ? "켜짐:" : "On:" }
    static var warningPrefix: String { language == .ko ? "주의:" : "Warning:" }
    static var offPrefix: String { language == .ko ? "꺼짐:" : "Off:" }

    static func on(minutes: Int?) -> String {
        guard let minutes else { return " " }
        if minutes < 1 { return t("방금 켬", "Just turned on", "オンにしたところ", "刚刚开启") }
        let time = duration(minutes)
        return t("켠 지 \(time)", "On for \(time)", "オンにして\(time)", "已开启 \(time)")
    }

    /// 남은 시간의 자릿수에 따라 줄 수가 바뀌면 패널 높이가 흔들리므로, 넘칠 수 있는 글은 줄바꿈 자리를 정해 둔다.
    static func ruleBattery(minutes: Int, floor: Int, untilDone: Bool) -> [String] {
        let time = duration(minutes)
        if untilDone {
            return [ruleWork, t("늦어도 \(time) 뒤나\n배터리 \(floor)% 이하에서 꺼집니다", "At the latest, in \(time) or at \(floor)% battery",
                                "遅くとも\(time)後か\nバッテリー\(floor)%以下でオフ", "最迟 \(time)后或电量降至 \(floor)% 时关闭")]
        }
        return [t("\(time) 뒤 또는\n배터리 \(floor)% 이하에서 꺼집니다", "Turns off in \(time) or at \(floor)% battery",
                  "\(time)後か\nバッテリー\(floor)%以下でオフになります", "\(time)后\n或电量降至 \(floor)% 及以下时关闭")]
    }

    static func lastOff(_ date: Date, reason: String, value: Int) -> String? {
        let at = time(date, withDay: !Calendar.current.isDateInToday(date)), span = duration(value / 60)
        switch reason {
        case "done": return t("\(at)에 작업이 끝나 꺼짐", "Turned off because work was done (\(at))", "\(at)に作業が終わりオフ", "\(at) 任务完成后关闭")
        case "battery": return t("\(at)에 배터리 \(value)% 이하로 꺼짐", "Turned off at \(value)% battery (\(at))", "\(at)にバッテリー\(value)%でオフ", "\(at) 电量降至 \(value)% 时关闭")
        case "time": return t("\(at)에 충전기를 뺀 지 \(span) 지나 꺼짐", "Turned off \(span) after unplugging (\(at))", "\(at)に電源を外して\(span)たちオフ", "\(at) 拔掉电源 \(span)后关闭")
        case "hot": return t("\(at)에 맥이 뜨거워 꺼짐", "Turned off because your Mac got hot (\(at))", "\(at)にMacが熱くなりオフ", "\(at) Mac 过热而关闭")
        case "manual": return t("\(at)에 직접 끔", "You turned it off (\(at))", "\(at)に手動でオフ", "\(at) 手动关闭")
        default: return nil
        }
    }

    // MARK: 기록 화면

    static func day(_ day: Date) -> String {
        if Calendar.current.isDateInToday(day) { return t("오늘", "Today", "今日", "今天") }
        if Calendar.current.isDateInYesterday(day) { return t("어제", "Yesterday", "昨日", "昨天") }
        return format(day, "MMMdEEE")
    }

    /// 그날 켠 것이 둘 이상일 때만 합계를 보여 준다.
    static func total(_ sessions: [Session]) -> String? {
        let all = sessions.compactMap(\.length)
        guard all.count > 1 else { return nil }
        let sum = duration(Int(all.reduce(0, +)) / 60)
        return t("모두 \(sum)", "\(sum) in total", "合計\(sum)", "共 \(sum)")
    }

    static func length(_ session: Session) -> String? { session.length.map { duration(Int($0) / 60) } }

    static func reason(_ session: Session) -> String {
        guard case .off(_, let reason, let value) = session.end else {
            return session.end == .stillOn ? t("켜져 있음", "On now", "オンになっています", "已开启")
                : t("언제 꺼졌는지 모름", "Not sure when it turned off", "いつオフになったか不明", "不清楚何时关闭")
        }
        let span = duration(value / 60)
        return switch reason {
        case "done": t("작업이 끝나 꺼짐", "Work was done", "作業が終わりオフ", "任务完成后关闭")
        case "battery": t("배터리 \(value)%에서 꺼짐", "Battery reached \(value)%", "バッテリー\(value)%でオフ", "电量降至 \(value)% 时关闭")
        case "time": t("충전기 뺀 지 \(span) 지나 꺼짐", "\(span) after unplugging", "電源を外して\(span)でオフ", "拔掉电源 \(span)后关闭")
        case "hot": t("맥이 뜨거워 꺼짐", "Your Mac got hot", "Macが熱くなりオフ", "Mac 过热而关闭")
        case "manual": t("직접 끔", "You turned it off", "手動でオフ", "手动关闭")
        default: t("꺼진 이유 모름", "Unknown reason", "オフの理由は不明", "关闭原因不明")
        }
    }

    static func period(_ session: Session) -> String {
        let start = time(session.start, withDay: false)
        return switch session.end {
        case .off(let end, _, _): "\(start) – \(time(end, after: session.start))"
        case .stillOn: t("\(start)부터", "Since \(start)", "\(start)から", "从 \(start) 开始")
        case .unseen: t("\(start)에 켬", "Turned on at \(start)", "\(start)にオン", "\(start) 开启")
        }
    }

    static func sleeps(_ session: Session) -> [(text: String, isProblem: Bool)] {
        var lines = session.sleptWhileOn.map { sleep in
            let at = time(sleep.from, after: session.start), length = duration(max(1, Int(sleep.to.timeIntervalSince(sleep.from)) / 60))
            return (t("켜져 있는데 \(at)부터 \(length) 잠듦", "Slept \(length) while on, from \(at)", "オンなのに\(at)から\(length)スリープ", "开启期间从 \(at) 起睡眠了 \(length)"), true)
        }
        if let slept = session.sleptAfter, case .off(let end, _, _) = session.end {
            let at = time(slept, after: end)
            lines.append((t("꺼진 뒤 \(at)에 잠듦", "Slept after that, at \(at)", "オフの後、\(at)にスリープ", "关闭后于 \(at) 睡眠"), false))
        }
        return lines
    }

    // MARK: 시각과 길이

    private static func format(_ date: Date, _ template: String) -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: t("ko_KR", "en_US", "ja_JP", "zh_Hans_CN"))
        format.setLocalizedDateFormatFromTemplate(template)
        return format.string(from: date)
    }

    static func time(_ date: Date, withDay: Bool) -> String { format(date, withDay ? "MMMdjmm" : "jmm") }

    /// 앞선 시각과 날이 다를 때만 날을 함께 적는다.
    private static func time(_ date: Date, after earlier: Date) -> String {
        let calendar = Calendar.current, at = time(date, withDay: false)
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: earlier), to: calendar.startOfDay(for: date)).day
        if days == 0 { return at }
        return days == 1 ? t("다음 날 \(at)", "\(at) next day", "翌日\(at)", "次日 \(at)") : time(date, withDay: true)
    }

    static func duration(_ minutes: Int) -> String {
        let hours = minutes / 60, rest = minutes % 60
        if hours == 0 { return t("\(rest)분", "\(rest) min", "\(rest)分", "\(rest) 分钟") }
        let hour = t("\(hours)시간", "\(hours) hr", "\(hours)時間", "\(hours) 小时")
        return rest == 0 ? hour : hour + t(" \(rest)분", " \(rest) min", "\(rest)分", " \(rest) 分钟")
    }
}
