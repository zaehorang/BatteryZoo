// 메뉴 막대에 잠자기 방지 상태를 보여 주고 켜고 끈다. 실제 동작은 모두 keep-awake.sh가 한다.
import AppKit
import SwiftUI
import ServiceManagement

nonisolated let script = Bundle.main.path(forResource: "keep-awake", ofType: "sh")!
let stateFolder = NSHomeDirectory() + "/.local/state/keep-awake/"

nonisolated func run(_ arguments: [String]) -> (code: Int32, output: String) {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: "/bin/bash")
    process.arguments = [script] + arguments
    process.environment = ProcessInfo.processInfo.environment.merging(["KEEP_AWAKE_LANG": String(language.rawValue.prefix(2))]) { $1 }
    process.standardOutput = pipe
    process.standardError = pipe
    do { try process.run() } catch { return (-1, error.localizedDescription) }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(decoding: data, as: UTF8.self))
}

func numbers(_ file: String) -> [Double] {
    let text = (try? String(contentsOfFile: stateFolder + file, encoding: .utf8)) ?? ""
    return text.split(whereSeparator: \.isWhitespace).compactMap { Double($0) }
}

func history(isOn: Bool) -> [Session] {
    Session.read((try? String(contentsOfFile: stateFolder + "history", encoding: .utf8)) ?? "", isOn: isOn)
}

/// 동물의 남은 힘(0...1). 충전 중이면 1이고, 배터리로는 남은 시간과 배터리 중 먼저 바닥날 쪽을 따른다.
func keepAwakeEnergy(status: String) -> Double {
    let active = numbers("active")  // 초, 배터리 하한, 켠 시각(epoch)
    guard status.contains("Battery Power"), active.count == 3, let since = numbers("unplugged").first else { return 1 }
    let timeLeft = 1 - (Date().timeIntervalSince1970 - since) / active[0]
    let charge = status.firstMatch(of: /(\d+)%;/).flatMap { Double($0.1) } ?? 100
    return min(1, max(0, min(timeLeft * 1.5, (charge - active[1]) / 30)))
}

final class App: NSObject, NSApplicationDelegate {
    enum State { case on, off, unknown }
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let model = PanelModel()
    lazy var panel = Panel(PanelView(app: self, model: model))
    var busy: Bool { get { model.busy } set { model.busy = newValue } }
    var state: State? { get { model.state } set { model.state = newValue } }
    var energy: Double { get { model.energy } set { model.energy = newValue } }
    var status: String?    // 마지막으로 읽은 상태. 패널은 이것으로 바로 연다.
    var reading: Task<Void, Never>?
    var asking = false    // 종료할지 묻는 중
    var animation: Timer?
    var lastMotion = Date()
    var appearanceObserver: NSKeyValueObservation?

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])    // 손을 떼기 전에 연다.
        appearanceObserver = item.button?.observe(\.effectiveAppearance) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.redraw() }
        }
        panel.onClose = { [model] in model.isOpen = false }
        render()
        refresh()
        let timer = Timer(timeInterval: 10, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
    }

    // 상태를 읽는 동안 늦게 뜨지 않도록 아는 상태로 먼저 열고, 바뀐 것이 있으면 열린 채로 고친다.
    @objc func togglePanel() {
        guard !panel.isVisible, let button = item.button else { return panel.close() }
        model.page = .main
        render()
        model.isOpen = true
        panel.open(under: button)
        model.isOpen = panel.isVisible
        refresh()
    }

    func openSettings() {
        readWhenHot()
        model.openAtLogin = SMAppService.mainApp.status == .enabled
        model.page = .settings
    }

    var animal: Animal {
        let id = UserDefaults.standard.string(forKey: "animal")
        return Animal.all.first { $0.id == (id == "pomeranian" ? "dog" : id) } ?? Animal.all[0]    // 포메라니안은 강아지로 바뀌었다
    }

    func pick(_ animal: Animal) {
        UserDefaults.standard.set(animal.id, forKey: "animal")
        render()
        if state == .on { play(.turningOn) } else { showStill() }
    }

    /// 앱을 다시 열지 않아도 바로 바뀐다. 전에 읽은 상태는 앞 언어로 적혀 있어서 새로 읽는다.
    func pick(_ language: Language?) {
        guard !busy else { return }
        UserDefaults.standard.set(language?.rawValue, forKey: "language")
        reading?.cancel()
        reading = nil
        status = nil
        model.language = language
        refresh()
    }

    /// 상태를 뒤에서 읽고, 달라졌으면 화면에 반영한다.
    func refresh() {
        guard !busy, reading == nil else { return }
        reading = Task {
            let new = await Task.detached { run(["status"]).output }.value
            guard !Task.isCancelled else { return }    // 읽는 사이에 켜거나 껐으면 옛 상태다.
            reading = nil
            if new != status { status = new; render() }
        }
    }

    func render() {
        model.animal = animal
        model.motionOff = motionOff
        model.reduceMotion = reduceMotion
        guard !busy, let status else { return }
        let lines = status.split(separator: "\n").map(String.init)
        let line = lines.first ?? Text.unreadable
        let on = line.hasPrefix(Text.onPrefix), off = line.hasPrefix(Text.offPrefix)
        let active = numbers("active")    // 초, 배터리 하한, 켠 시각(epoch)
        let now = Date().timeIntervalSince1970
        model.autoOffBroken = line.hasPrefix(Text.warningPrefix)
        model.problem = model.autoOffBroken ? Text.noAutoOff : line
        model.minutesOn = active.count == 3 ? max(0, Int(now - active[2]) / 60) : nil
        model.rule = .charging
        if status.contains("Battery Power"), active.count == 3 {
            model.rule = .battery(secondsLeft: (numbers("unplugged").first ?? now) + active[0] - now, floor: Int(active[1]))
        }
        // 켜져 있으면 실제 상태를, 꺼져 있으면 다음에 켤 때 쓸 선택을 보여 준다.
        model.untilDone = on ? lines.contains { $0.hasPrefix(Text.untilDonePrefix) } : UserDefaults.standard.bool(forKey: "untilDone")
        model.sessions = history(isOn: on || model.autoOffBroken)
        model.sawWork = !numbers("until-done").isEmpty
        energy = keepAwakeEnergy(status: status)
        let title = on ? "\(Text.on), \(Text.on(minutes: model.minutesOn))" : off ? Text.off : model.autoOffBroken ? Text.onWithoutAutoOff : Text.attention
        let label = "\(Text.keepAwake): \(title)"
        item.button?.toolTip = label
        item.button?.setAccessibilityLabel(label)
        show(on ? .on : off ? .off : .unknown)
    }

    func symbol(_ name: String) -> NSImage? { NSImage(systemSymbolName: name, accessibilityDescription: nil) }

    // MARK: 움직임. 상태가 바뀔 때 크게 움직이고, 켜져 있는 동안에는 가끔만 움직인다.

    var motionOff: Bool { UserDefaults.standard.bool(forKey: "motionOff") }
    var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    func toggleMotion() {
        UserDefaults.standard.set(!motionOff, forKey: "motionOff")
        model.motionOff = motionOff
        if motionOff { showStill() } else if state == .on { play(.awake(energy: energy)) }
    }

    @objc func tick() {
        refresh()
        render()    // 상태가 그대로여도 켠 지 얼마나 됐는지와 남은 힘은 바뀐다.
        // 졸릴 때는 조는 모습이 보이도록 더 자주 움직인다.
        if state == .on, animation == nil, Date().timeIntervalSince(lastMotion) >= (energy < 0.72 ? 30 : 60) {
            play(.awake(energy: energy))
        }
    }

    func show(_ new: State) {
        let old = state
        state = new
        if old == .off, new == .on { play(.turningOn) }
        else if old == .on, new == .off { play(.turningOff) }
        else if old != new || animation == nil { showStill() }
    }

    func play(_ motion: Motion) {
        lastMotion = Date()
        if case .awake = motion {} else { model.scene = (motion, Date()) }
        guard !motionOff, !reduceMotion, CGDisplayIsAsleep(CGMainDisplayID()) == 0 else { return showStill() }
        animation?.invalidate()
        let start = Date()
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let seconds = Date().timeIntervalSince(start)
                if seconds >= motion.duration { self.showStill() }
                else { self.item.button?.image = self.animal.frame(motion, at: seconds, dark: self.menuBarIsDark) }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        animation = timer
        timer.fire()
    }

    func showStill() {
        animation?.invalidate()
        animation = nil
        switch state {
        case .on: item.button?.image = animal.frame(.awake(energy: energy), at: 0, dark: menuBarIsDark)
        case .off: item.button?.image = animal.asleep()
        default: item.button?.image = symbol("exclamationmark.triangle.fill")
        }
    }

    var menuBarIsDark: Bool {
        let match = item.button?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua, .vibrantLight, .vibrantDark])
        return match == .darkAqua || match == .vibrantDark
    }

    // 켜짐 그림은 template이 아니라서 메뉴 막대의 밝기가 바뀌면 다시 그린다. 움직이는 중에는 다음 장이 알아서 맞춘다.
    func redraw() { if state == .on, animation == nil, !busy { showStill() } }

    func turnOn() { change(["on"] + (model.untilDone ? ["--until-done"] : [])) }
    func turnOff() { change(["off"]) }
    func setUntilDone(_ wanted: Bool) {
        UserDefaults.standard.set(wanted, forKey: "untilDone")
        if state == .on { change(wanted ? ["until-done"] : ["until-done", "off"]) } else { model.untilDone = wanted }
    }

    // 채팅용 스킬과 함께 쓰는 값이라 파일에서 읽는다.
    func readWhenHot() { model.whenHot = !FileManager.default.fileExists(atPath: stateFolder + "hot-ok") }
    func setWhenHot(_ wanted: Bool) {
        _ = run(["when-hot", wanted ? "on" : "off"])
        readWhenHot()    // 바꾸지 못했으면 스위치가 그대로다.
    }

    /// 앱을 종료해도 잠자기 방지는 그대로 켜져 있으므로 먼저 묻는다. 로그아웃이나 맥 종료 때는 거치지 않는다.
    func quit() {
        guard !asking else { return }
        asking = true
        Task {
            defer { asking = false }
            while busy { try? await Task.sleep(for: .milliseconds(50)) }
            status = await Task.detached { run(["status"]).output }.value    // 채팅이나 터미널에서 방금 켰을 수도 있다.
            render()
            if state != .off {
                switch ask(model.awake ? Text.quitTitle : Text.quitUnsureTitle,
                           Text.quitDetail + (model.autoOffBroken ? "" : "\n\n\(model.rules.joined(separator: "\n"))"),
                           [Text.quitTurnOff, Text.quitKeepOn, Text.cancel]) {
                case .alertFirstButtonReturn:
                    let result = await perform(["off"])
                    guard result.code == 0, state == .off else { alert(Text.turnOffFailed, result.output); return }
                case .alertSecondButtonReturn: break
                default: return
                }
            }
            terminate()
        }
    }
    var terminate: () -> Void = { NSApp.terminate(nil) }    // 시험에서 바꿔 끼운다.

    func toggleLogin() {
        let login = SMAppService.mainApp
        do { if login.status == .enabled { try login.unregister() } else { try login.register() } }
        catch { alert(Text.openAtLoginFailed, error.localizedDescription) }
        model.openAtLogin = login.status == .enabled
    }

    // 앱만 지우면 켜 둔 상태와 암호 없이 켜는 허용이 맥에 남는다.
    func uninstall() {
        guard !busy, alert(Text.uninstallTitle,
                           Text.uninstallDetail,
                           confirm: Text.uninstallConfirm) else { return }
        Task {
            let result = await perform(["uninstall"])
            guard result.code == 0 else { alert(result.code == 4 ? Text.uninstallCanceled : Text.uninstallFailed, result.output); return }
            if SMAppService.mainApp.status == .enabled { try? await SMAppService.mainApp.unregister() }
            NSApp.terminate(nil)
        }
    }

    func change(_ command: [String]) {
        guard !busy else { return }
        Task {
            var result = await perform(command)
            if result.code == 3 {  // 암호 없이 켜는 허용이 아직 없다.
                guard alert(Text.setupTitle,
                            Text.setupDetail,
                            confirm: Text.setupConfirm) else { return }
                result = await perform(["setup"])
                if result.code == 4 { return }    // 암호 창에서 스스로 취소했다.
                if result.code == 0 { result = await perform(command) }
            }
            if result.code != 0 {
                let title = ["on": Text.turnOnFailed, "off": Text.turnOffFailed][command[0]]
                alert(title ?? Text.untilDoneFailed, result.output)
            }
        }
    }

    func perform(_ command: [String]) async -> (code: Int32, output: String) {
        busy = true
        reading?.cancel()
        reading = nil
        animation?.invalidate()
        animation = nil
        item.button?.image = symbol("hourglass")
        item.button?.toolTip = Text.working
        let (result, new) = await Task.detached { (run(command), run(["status"]).output) }.value
        busy = false
        status = new
        render()
        return result
    }

    /// confirm을 주면 취소 단추도 보여 주고, 확인을 눌렀는지 돌려준다.
    @discardableResult
    func alert(_ title: String, _ text: String, confirm: String? = nil) -> Bool {
        ask(title, text, confirm.map { [$0, Text.cancel] } ?? []) == .alertFirstButtonReturn
    }

    /// 첫 단추가 기본이고, 단추가 여럿이면 마지막이 Esc로 누르는 취소다.
    func ask(_ title: String, _ text: String, _ buttons: [String]) -> NSApplication.ModalResponse {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        for button in buttons { alert.addButton(withTitle: button) }
        if buttons.count > 1 { alert.buttons.last?.keyEquivalent = "\u{1b}" }
        alert.window.preventsApplicationTerminationWhenModal = false    // 묻는 중이어도 로그아웃과 맥 종료를 막지 않는다.
        panel.close()
        NSApp.activate()
        return alert.runModal()
    }
}
