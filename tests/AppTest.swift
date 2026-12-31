// 가짜 keep-awake.sh를 넣은 앱을 실제로 띄워 메뉴와 움직임을 시험한다. app-test.sh가 실행한다.
import AppKit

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
func entry(_ title: String) -> NSMenuItem? { app.item.menu?.items.first { $0.title.hasPrefix(title) } }
func click(_ title: String) {
    guard let entry = entry(title), entry.isEnabled, let action = entry.action else { return ok("메뉴에 \(title)", false) }
    NSApp.sendAction(action, to: entry.target, from: entry)
}
func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
func settle() async { await wait(0.2); while app.busy { await wait(0.05) } }
func fake(_ name: String, _ text: String) { try! text.write(toFile: stateFolder + name, atomically: true, encoding: .utf8) }
func pixels() -> Data? { app.item.button?.image?.tiffRepresentation }

func texts() -> String { (app.item.menu!.items + app.animalMenu.items).map(\.title).joined() + (app.item.button?.toolTip ?? "") }
func english() -> Bool { !texts().contains { ("가"..."힣").contains($0) } }

// 알림창이 뜨면 기록하고 answer로 닫는다.
let closer = Timer(timeInterval: 0.1, repeats: true) { _ in
    MainActor.assumeIsolated {
        guard let window = NSApp.modalWindow else { return }
        let texts = window.contentView?.subviews.compactMap { ($0 as? NSTextField)?.stringValue } ?? []
        alerts.append(texts.joined(separator: " "))
        NSApp.stopModal(withCode: answer)
    }
}
RunLoop.main.add(closer, forMode: .common)

Task {
    await wait(0.5)
    if !korean {    // 영어로 띄웠을 때는 글만 본다.
        fake("allowed", "")
        ok("꺼졌을 때 메뉴가 영어다", app.state == .off && entry("Turn On") != nil && english())
        click("Turn On Until Claude and Codex Finish"); await settle()
        ok("켜졌을 때 메뉴가 영어다", app.state == .on && entry("On for 0m") != nil && entry("Waiting for work") != nil && english())
        click("Turn Off"); await settle()
        ok("영어로도 끌 수 있다", app.state == .off)
        exit(fails == 0 ? 0 : 1)
    }
    ok("꺼짐으로 시작한다", app.state == .off && entry("켜기") != nil && entry("끄기") == nil)
    ok("동물 11마리를 고를 수 있다", app.animalMenu.items.count == 11)

    answer = .alertSecondButtonReturn
    click("켜기"); await settle()
    ok("허용이 없으면 묻고, 취소하면 켜지 않는다", alerts.count == 1 && app.state == .off)
    answer = .alertFirstButtonReturn
    click("켜기"); await settle()
    ok("계속을 누르면 설정하고 켠다", alerts.count == 2 && app.state == .on)
    ok("켤 때 움직인다", app.animation != nil)
    let first = pixels(); await wait(1)
    ok("움직이는 동안 그림이 바뀐다", first != pixels())
    await wait(2.2)
    ok("움직임이 끝나면 멈춘다", app.animation == nil)

    ok("작업이 끝나면 끄기는 처음에 꺼져 있다", entry("Claude·Codex 작업이 끝나면 끄기")?.state == .off)
    click("Claude·Codex 작업이 끝나면 끄기"); await settle()
    ok("고르면 체크되고 안내가 나온다", entry("Claude·Codex 작업이 끝나면 끄기")?.state == .on && entry("작업이 시작되기를") != nil)
    click("Claude·Codex 작업이 끝나면 끄기"); await settle()
    ok("다시 누르면 풀린다", entry("Claude·Codex 작업이 끝나면 끄기")?.state == .off)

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

    app.pickAnimal(app.animalMenu.items[1]); await wait(0.1)
    ok("동물을 바꾸면 바로 움직여 보여 준다", app.animal.id == "dragon" && app.animation != nil)
    click("움직이기"); await wait(0.1)
    ok("움직이기를 끄면 멈춘다", app.animation == nil && entry("동물") != nil)
    app.render()
    ok("움직이기 체크가 풀린다", entry("움직이기")?.state == .off)
    click("움직이기"); app.render()

    click("끄기"); await settle()
    ok("끄면 하품하며 잠든다", app.state == .off && app.animation != nil)
    await wait(4.4)
    ok("잠든 그림은 메뉴 막대 색을 따른다", app.animation == nil && app.item.button?.image?.isTemplate == true)
    click("Claude·Codex 작업이 끝날 때까지 켜기"); await settle()
    ok("작업이 끝날 때까지 켤 수 있다", app.state == .on && entry("Claude·Codex 작업이 끝나면 끄기")?.state == .on)

    // 상태 확인이 1초 걸려도 메뉴는 바로 열린다.
    fake("slow", ""); try! FileManager.default.removeItem(atPath: stateFolder + "active")
    await app.reading?.value
    let start = Date()
    app.menuNeedsUpdate(app.item.menu!)
    ok("상태 확인이 느려도 메뉴를 바로 연다", Date().timeIntervalSince(start) < 0.1 && entry("끄기") != nil)
    await app.reading?.value
    ok("밖에서 꺼지면 열린 메뉴도 바뀐다", app.state == .off && entry("켜기") != nil)
    app.refresh(); await wait(0.1)
    click("켜기"); await settle(); await wait(1.5)
    ok("읽던 옛 상태가 새 상태를 덮지 않는다", app.state == .on && entry("끄기") != nil)

    print(fails == 0 ? "모두 통과" : "\(fails)개 실패")
    exit(fails == 0 ? 0 : 1)
}
NSApplication.shared.run()
