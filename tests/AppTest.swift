// 가짜 keep-awake.sh를 넣은 앱을 실제로 띄워 패널과 움직임을 시험한다. app-test.sh가 실행한다.
import AppKit

_ = NSApplication.shared    // main.swift와 같은 순서
let app = App()
NSApplication.shared.delegate = app
NSApplication.shared.setActivationPolicy(.accessory)
var fails = 0
var alerts: [String] = []
var answer = NSApplication.ModalResponse.alertFirstButtonReturn

func ok(_ name: String, _ passed: Bool) {
    print(passed ? "ok  " : "FAIL", name)
    if !passed { fails += 1 }
}
/// 패널 왼쪽 위 해가 있는 곳의 그림
func sunPixels() -> Data {
    let view = app.panel.contentView!
    let area = NSRect(x: 23, y: view.isFlipped ? 19 : view.bounds.height - 79, width: 60, height: 60)
    let rep = view.bitmapImageRepForCachingDisplay(in: area)!
    view.cacheDisplay(in: area, to: rep)
    return rep.tiffRepresentation!
}
/// 패널 위쪽에서 y만큼 내려온 곳을 실제로 누른다.
func click(x: CGFloat = 160, y: CGFloat) {
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        let point = NSPoint(x: x, y: app.panel.frame.height - y)
        app.panel.sendEvent(NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                               windowNumber: app.panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
    }
}
func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
func asked() async { await wait(0.1); while app.asking { await wait(0.05) } }
func settle() async { await wait(0.2); while app.busy { await wait(0.05) } }
func fake(_ name: String, _ text: String) { try! text.write(toFile: stateFolder + name, atomically: true, encoding: .utf8) }
func pixels() -> Data? { app.item.button?.image?.tiffRepresentation }

func texts() -> String {
    [app.model.subtitle, app.model.ruleText, app.item.button?.toolTip ?? "", Animal.all.map(\.name).joined()].joined(separator: " ")
}

// 알림창이 뜨면 기록하고 answer로 닫는다.
var closed: NSWindow?    // 맥이 바쁘면 닫히기 전에 또 불리므로, 같은 창은 한 번만 센다.
let closer = Timer(timeInterval: 0.1, repeats: true) { _ in
    MainActor.assumeIsolated {
        guard let window = NSApp.modalWindow, window !== closed else { return }
        closed = window
        let texts = window.contentView?.subviews.compactMap { ($0 as? NSTextField)?.stringValue } ?? []
        alerts.append(texts.joined(separator: " "))
        NSApp.stopModal(withCode: answer)
    }
}
RunLoop.main.add(closer, forMode: .common)

Task {
    await wait(0.5)
    if language == .ja || language == .zh {    // 다른 언어로는 스크립트와 이어지는 것과 섞인 글만 본다.
        fake("allowed", "")
        var all = texts()
        ok("\(language): 꺼졌을 때 상태를 읽는다", app.state == .off)
        app.setUntilDone(true); app.turnOn(); await settle()
        all += texts()
        ok("\(language): 켜졌을 때 상태를 읽는다", app.state == .on && app.model.untilDone)
        for reason in ["manual", "done", "battery 20", "time 14400", "hot", "unknown"] {
            fake("history", "100 on\n200 slept 260\n400 off \(reason)\n410 slept 500\n"); app.render()
            let session = app.model.sessions[0]
            all += app.model.ruleText + Text.reason(session) + Text.period(session) + Text.sleeps(session).map(\.text).joined() + Text.day(session.start)
        }
        ok("\(language): 한글이 섞이지 않는다", !all.contains { ("가"..."힣").contains($0) })
        app.turnOff(); await settle()
        ok("\(language): 끌 수 있다", app.state == .off)
        UserDefaults.standard.removeObject(forKey: "untilDone")
        exit(fails == 0 ? 0 : 1)
    }
    if language == .en {    // 영어로 띄웠을 때는 글만 본다.
        fake("allowed", "")
        var all = texts()
        ok("꺼졌을 때 영어로 보인다", app.state == .off && app.model.subtitle == "Off")
        app.setUntilDone(true); app.turnOn(); await settle()
        all += texts()
        ok("켜졌을 때 영어로 보인다", app.state == .on && app.model.subtitle == "Just turned on")
        ok("한글이 섞이지 않는다", !all.contains { ("가"..."힣").contains($0) })
        var quits = 0; app.terminate = { quits += 1 }
        answer = .alertThirdButtonReturn; app.quit(); await asked()
        ok("종료할 때 영어로 묻는다", alerts.count == 1 && alerts[0].contains(Text.quitTitle) && !alerts[0].contains { ("가"..."힣").contains($0) } && quits == 0)
        app.turnOff(); await settle()
        ok("영어로도 끌 수 있다", app.state == .off)
        for reason in ["manual", "done", "battery 20", "time 14400", "hot"] {
            fake("history", "1 on\n\(Date().timeIntervalSince1970) off \(reason)\n"); app.render()
            ok("영어로 꺼진 이유를 보여 준다: \(app.model.lastOff ?? "없음")", app.model.lastOff != nil && !app.model.ruleText.contains { ("가"..."힣").contains($0) })
        }
        UserDefaults.standard.removeObject(forKey: "untilDone")
        exit(fails == 0 ? 0 : 1)
    }
    ok("꺼짐으로 시작한다", app.state == .off && app.model.subtitle == "꺼짐")
    ok("동물 11마리를 고를 수 있다", Animal.all.count == 11)

    app.togglePanel()
    ok("아이콘을 누르면 패널이 열린다", app.panel.isVisible && app.model.isOpen)
    await wait(0.3)
    let height = app.panel.frame.height
    click(x: 60, y: height - 28); await wait(0.3)
    ok("설정 단추를 누르면 설정 화면으로 바뀐다", app.model.page == .settings && app.panel.frame.height < height)
    ok("뜨거우면 끄기는 켜진 채로 시작한다", app.model.whenHot)
    click(x: 285, y: 12 + 32 + 8 + 40 + 20); await wait(0.3)
    ok("누르면 꺼지고 파일에 남는다", !app.model.whenHot && FileManager.default.fileExists(atPath: stateFolder + "hot-ok"))
    try! FileManager.default.removeItem(atPath: stateFolder + "hot-ok"); app.openSettings()
    ok("채팅에서 바꾼 값을 설정을 열 때 읽는다", app.model.whenHot)
    click(y: 52 + 40 * 3 + 20); await wait(0.3)
    ok("언어를 누르면 언어 화면으로 바뀌고, 처음에는 맥의 언어를 따른다", app.model.page == .language && app.model.language == nil)
    for (row, choice, off) in [(2, Language.en, "Off"), (3, .ja, "オフ"), (4, .zh, "已关闭")] {
        click(y: 52 + 40 * CGFloat(row) + 20); await app.reading?.value; await wait(0.2)
        ok("\(choice.name): 누르면 바로 바뀌고 상태도 읽는다", language == choice && app.model.language == choice && app.state == .off && app.model.subtitle == off
            && !texts().contains { ("가"..."힣").contains($0) } && app.model.page == .language)
    }
    ok("고른 언어가 남는다", UserDefaults.standard.string(forKey: "language") == "zh-Hans")
    fake("slow", ""); app.refresh(); await wait(0.2); app.pick(.ko); try! FileManager.default.removeItem(atPath: stateFolder + "slow"); await wait(1.5)
    ok("상태를 읽는 중에 바꿔도 앞 언어의 상태를 쓰지 않는다", app.state == .off && app.model.subtitle == "꺼짐" && app.item.button?.toolTip == "잠자기 방지: 꺼짐")
    click(y: 52 + 20); await app.reading?.value; await wait(0.2)
    ok("맥 설정 따르기로 돌아온다", app.model.language == nil && language == .ko && UserDefaults.standard.string(forKey: "language") == nil)
    click(x: 22, y: 28); await wait(0.3)
    ok("언어 화면에서 뒤로 가면 설정이다", app.model.page == .settings)
    click(x: 22, y: 28); await wait(0.3)
    ok("뒤로 돌아온다", app.model.page == .main && app.panel.frame.height == height)
    app.panel.cancelOperation(nil)
    ok("Esc로 닫힌다", !app.panel.isVisible && !app.model.isOpen)
    await wait(0.3); app.togglePanel(); await wait(0.3)

    answer = .alertSecondButtonReturn
    click(x: 268, y: 12 + 12 + 124 - 13 + 15 + 14 + 20); await settle()
    ok("허용이 없으면 묻고, 취소하면 켜지 않는다", alerts.count == 1 && app.state == .off)
    answer = .alertFirstButtonReturn; fake("refuse", "")
    app.turnOn(); await settle()
    ok("암호를 취소하면 오류로 알리지 않는다", alerts.count == 2 && app.state == .off)
    try! FileManager.default.removeItem(atPath: stateFolder + "refuse")
    app.turnOn(); await settle()
    ok("계속을 누르면 설정하고 켠다", alerts.count == 3 && app.state == .on)
    ok("켤 때 움직인다", app.animation != nil)
    let first = pixels(); await wait(1)
    ok("움직이는 동안 그림이 바뀐다", first != pixels())
    await wait(2.2)
    ok("움직임이 끝나면 멈춘다", app.animation == nil)

    // 시험하는 동안 다른 곳을 누르면 패널이 닫히므로 다시 연다.
    if !app.panel.isVisible { app.togglePanel(); await wait(0.3) }
    var sun = sunPixels(); await wait(0.3)
    ok("켜져 있으면 해가 이글거린다", app.panel.isVisible && sun != sunPixels())
    app.toggleMotion(); await wait(0.3); sun = sunPixels(); await wait(0.3)
    ok("움직이기를 끄면 해도 멈춘다", app.panel.isVisible && sun == sunPixels())
    app.toggleMotion(); await wait(0.1)

    ok("작업이 끝나면 끄기는 처음에 꺼져 있다", !app.model.untilDone)
    app.setUntilDone(true); await settle()
    ok("켜진 채로 고르면 바로 적용된다", app.model.untilDone && app.status!.contains(Text.untilDonePrefix))
    ok("작업을 기다린다고 안내한다", app.model.ruleText.hasPrefix(Text.ruleWaiting))
    fake("until-done", "1"); app.render()
    ok("작업을 보면 끝날 때 꺼진다고 안내한다", app.model.ruleText.hasPrefix(Text.ruleWork))
    app.setUntilDone(false); await settle()
    ok("다시 누르면 풀린다", !app.model.untilDone && !app.status!.contains(Text.untilDonePrefix))

    let now = Date().timeIntervalSince1970
    let battery = "Now drawing from 'Battery Power'\n 50%; discharging"
    ok("충전 중이면 힘이 가득하다", keepAwakeEnergy(status: "Now drawing from 'AC Power'\n 50%; charging") == 1)
    fake("unplugged", "\(now)")
    ok("방금 뽑았으면 힘이 가득하다", keepAwakeEnergy(status: battery) == 1)
    fake("unplugged", "\(now - 14000)")
    ok("시간이 줄면 졸리다", keepAwakeEnergy(status: battery) < 0.1)
    fake("unplugged", "\(now)")
    ok("배터리가 하한에 가까우면 졸리다", keepAwakeEnergy(status: battery.replacingOccurrences(of: "50%", with: "23%")) == 0.1)

    app.lastMotion = .distantPast
    app.tick()
    ok("켜져 있는 동안 가끔 움직인다", app.animation != nil)
    let cpu = clock(); await wait(8.3)
    print("     움직이는 8초 동안 CPU \(Int(Double(clock() - cpu) / Double(CLOCKS_PER_SEC) / 8 * 1000) / 10)%")
    app.tick()
    ok("방금 움직였으면 쉰다", app.animation == nil)

    app.pick(Animal.all[1]); await wait(0.1)
    ok("동물을 바꾸면 바로 움직여 보여 준다", app.animal.id == "dragon" && app.animation != nil)
    UserDefaults.standard.set("pomeranian", forKey: "animal")
    ok("포메라니안을 골라 둔 사람은 강아지를 본다", app.animal.id == "dog")
    app.pick(Animal.all[1]); await wait(0.1)
    app.toggleMotion(); await wait(0.1)
    ok("움직이기를 끄면 멈춘다", app.animation == nil && app.model.motionOff)
    app.toggleMotion()

    app.turnOff(); await settle()
    ok("끄면 하품하며 잠든다", app.state == .off && app.animation != nil)
    for (reason, words) in [("manual", "직접"), ("done", "작업이 끝나"), ("battery 20", "20%"), ("time 14400", "4시간"), ("hot", "뜨거워")] {
        fake("history", "1 on\n\(Date().timeIntervalSince1970) off \(reason)\n"); app.render()
        ok("꺼진 이유를 보여 준다: \(app.model.lastOff ?? "없음")", app.model.ruleText.contains(words) && app.model.ruleText.hasSuffix(Text.ruleOff))
    }
    fake("history", "1 on\n\(Date().timeIntervalSince1970) off other\n"); app.render()
    ok("모르는 이유는 보여 주지 않는다", app.model.ruleText == Text.ruleOff)

    let log = "100 on\n200 slept 260\n200 slept 260\n깨진 줄\n400 off done\n410 slept 500\n600 slept 700\n1000 on\n2000 on\n"
    let read = Session.read(log, isOn: true)
    ok("기록을 최근 것부터 묶는다", read.map(\.start.timeIntervalSince1970) == [2000, 1000, 100])
    ok("켜져 있는 것과 밖에서 꺼진 것을 가린다", read[0].end == .stillOn && read[1].end == .unseen)
    ok("켜진 동안 잠든 것과 꺼진 뒤 처음 잠든 것을 가린다", read[2].sleptWhileOn.count == 1 && read[2].sleptAfter?.timeIntervalSince1970 == 410)
    ok("켜진 동안 잠들었으면 눈에 띄게 알린다", Text.sleeps(read[2]).map(\.isProblem) == [true, false])
    ok("밖에서 꺼졌으면 잠들지 않았다고 하지 않는다", Text.sleeps(read[1]).isEmpty)
    fake("history", log); app.render()
    if !app.panel.isVisible { app.togglePanel(); await wait(0.3) }
    click(x: 280, y: app.panel.frame.height - 28); await wait(0.3)
    ok("기록 단추를 누르면 기록 화면으로 바뀐다", app.panel.isVisible && app.model.page == .history)
    click(x: 22, y: 28); await wait(0.3)
    ok("기록에서 뒤로 돌아온다", app.model.page == .main)
    await wait(4.4)
    ok("잠든 그림은 메뉴 막대 색을 따른다", app.animation == nil && app.item.button?.image?.isTemplate == true)
    app.setUntilDone(true); app.turnOn(); await settle()
    ok("꺼진 채로 고르면 켤 때 함께 적용된다", app.state == .on && app.status!.contains(Text.untilDonePrefix))

    // 상태 확인이 1초 걸려도 메뉴는 바로 열린다.
    fake("slow", ""); try! FileManager.default.removeItem(atPath: stateFolder + "active")
    await app.reading?.value
    app.panel.close(); await wait(0.3)
    let start = Date()
    app.togglePanel()
    let took = Date().timeIntervalSince(start)
    print("     패널을 여는 데 \(Int(took * 1000))ms")
    ok("상태 확인이 느려도 패널을 바로 연다", took < 0.3 && app.panel.isVisible && app.state == .on)
    await app.reading?.value
    ok("밖에서 꺼지면 열린 패널도 바뀐다", app.panel.isVisible && app.state == .off && app.model.subtitle == "꺼짐")
    app.refresh(); await wait(0.1)
    app.turnOn(); await settle(); await wait(1.5)
    ok("읽던 옛 상태가 새 상태를 덮지 않는다", app.state == .on)

    fake("broken", ""); app.refresh(); await app.reading?.value
    ok("자동 꺼짐이 고장 나면 깨어 있는 모습으로 알린다", app.state == .unknown && app.model.awake && app.model.subtitle == Text.onWithoutAutoOff && app.model.ruleText == Text.noAutoOff)
    try! FileManager.default.removeItem(atPath: stateFolder + "broken"); app.refresh(); await app.reading?.value
    ok("다시 정상이면 오류 안내가 사라진다", app.state == .on && !app.model.autoOffBroken)
    app.status = "?"; app.render()
    ok("상태를 읽지 못하면 켜짐이라고 하지 않는다", !app.model.awake && app.model.subtitle == Text.attention)

    // 켜 둔 채 종료하기
    try? FileManager.default.removeItem(atPath: stateFolder + "slow")
    var quits = 0; app.terminate = { quits += 1 }
    alerts = []; answer = .alertThirdButtonReturn
    app.quit(); app.quit(); await asked()
    ok("켜져 있으면 한 번만 묻고, 취소하면 켜진 채 남는다", alerts.count == 1 && alerts[0].contains(Text.quitTitle) && quits == 0 && app.state == .on)
    answer = .alertSecondButtonReturn; app.quit(); await asked()
    ok("켠 채 종료하면 끄지 않는다", quits == 1 && numbers("active").count == 3)
    answer = .alertFirstButtonReturn; fake("stuck", ""); app.quit(); await asked()
    ok("끄지 못하면 알리고 종료하지 않는다", quits == 1 && alerts.last!.contains(Text.turnOffFailed))
    try! FileManager.default.removeItem(atPath: stateFolder + "stuck")
    app.quit(); await asked()
    ok("끄고 종료하면 끈 뒤에 종료한다", quits == 2 && numbers("active").isEmpty && app.state == .off)
    alerts = []; app.quit(); await asked()
    ok("꺼져 있으면 묻지 않고 종료한다", quits == 3 && alerts.isEmpty)
    fake("active", "14400 20 \(Date().timeIntervalSince1970)"); answer = .alertThirdButtonReturn
    app.quit(); await asked()
    ok("밖에서 방금 켰어도 묻는다", quits == 3 && alerts.count == 1)

    print(fails == 0 ? "모두 통과" : "\(fails)개 실패")
    exit(fails == 0 ? 0 : 1)
}
NSApplication.shared.run()
