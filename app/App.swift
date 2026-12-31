// 메뉴 막대에 잠자기 방지 상태를 보여 주고 켜고 끈다. 실제 동작은 모두 keep-awake.sh가 한다.
import AppKit
import ServiceManagement

nonisolated let script = Bundle.main.path(forResource: "keep-awake", ofType: "sh")!
let stateFolder = NSHomeDirectory() + "/.local/state/keep-awake/"

nonisolated func run(_ arguments: [String]) -> (code: Int32, output: String) {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: "/bin/bash")
    process.arguments = [script] + arguments
    process.environment = ProcessInfo.processInfo.environment.merging(["KEEP_AWAKE_LANG": korean ? "ko" : "en"]) { $1 }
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

/// 동물의 남은 힘(0...1). 충전 중이면 1이고, 배터리로는 남은 시간과 배터리 중 먼저 바닥날 쪽을 따른다.
func keepAwakeEnergy(status: String) -> Double {
    let active = numbers("active")  // 초, 배터리 하한, 켠 시각(epoch)
    guard status.contains("Battery Power"), active.count == 3, let since = numbers("unplugged").first else { return 1 }
    let timeLeft = 1 - (Date().timeIntervalSince1970 - since) / active[0]
    let charge = status.firstMatch(of: /(\d+)%;/).flatMap { Double($0.1) } ?? 100
    return min(1, max(0, min(timeLeft * 1.5, (charge - active[1]) / 30)))
}

func elapsed() -> String? {
    let active = numbers("active")
    guard active.count == 3 else { return nil }
    let minutes = max(0, Int(Date().timeIntervalSince1970 - active[2]) / 60)
    return Text.duration(minutes: minutes)
}

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var busy = false
    enum State { case on, off, unknown }
    var state: State?
    var status: String?    // 마지막으로 읽은 상태. 메뉴는 이것으로 바로 연다.
    var reading: Task<Void, Never>?
    var energy = 1.0
    var animation: Timer?
    var lastMotion = Date()
    let animalMenu = NSMenu()
    let animalItem = NSMenuItem(title: Text.animal, action: nil, keyEquivalent: "")
    var animalMenuOpen = false
    var appearanceObserver: NSKeyValueObservation?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        item.menu = menu
        animalMenu.autoenablesItems = false
        animalMenu.delegate = self
        for animal in Animal.all {
            let entry = NSMenuItem(title: animal.name, action: #selector(pickAnimal), keyEquivalent: "")
            entry.target = self
            entry.image = animal.asleep()
            entry.representedObject = animal.id
            animalMenu.addItem(entry)
        }
        animalItem.submenu = animalMenu
        appearanceObserver = item.button?.observe(\.effectiveAppearance) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.redraw() }
        }
        render()
        refresh()
        let timer = Timer(timeInterval: 10, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
    }

    // 상태를 읽는 동안 메뉴가 늦게 뜨지 않도록 아는 상태로 먼저 열고, 바뀐 것이 있으면 열린 채로 고친다.
    func menuNeedsUpdate(_ menu: NSMenu) { if menu === item.menu { render(); refresh() } }
    func menuWillOpen(_ menu: NSMenu) { if menu === animalMenu { animalMenuOpen = true } }
    func menuDidClose(_ menu: NSMenu) { if menu === animalMenu { animalMenuOpen = false } }

    var animal: Animal {
        let id = UserDefaults.standard.string(forKey: "animal")
        return Animal.all.first { $0.id == id } ?? Animal.all[0]
    }

    @objc func pickAnimal(_ entry: NSMenuItem) {
        UserDefaults.standard.set(entry.representedObject, forKey: "animal")
        render()
        if state == .on { play(.turningOn) } else { showStill() }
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
        guard !busy, let menu = item.menu else { return }
        guard let status else {
            menu.removeAllItems()
            add(Text.checking, nil)
            menu.addItem(.separator())
            add(Text.quit, #selector(quit))
            return
        }
        let lines = status.split(separator: "\n").map(String.init)
        let line = lines.first ?? Text.unreadable
        let untilDone = lines.first { $0.hasPrefix(Text.untilDonePrefix) }
        let on = line.hasPrefix(Text.onPrefix), off = line.hasPrefix(Text.offPrefix)
        let title = on ? Text.on(for: elapsed()) : off ? Text.off : Text.attention
        energy = keepAwakeEnergy(status: status)
        let label = "\(Text.keepAwake): \(title)"
        item.button?.toolTip = label
        item.button?.setAccessibilityLabel(label)
        show(on ? .on : off ? .off : .unknown)
        let selected = animal.id
        for entry in animalMenu.items { entry.state = entry.representedObject as? String == selected ? .on : .off }

        guard !animalMenuOpen else { return }  // 다시 만들면 고르던 하위 메뉴가 닫힌다.
        menu.removeAllItems()
        menu.addItem(.sectionHeader(title: Text.keepAwake))
        add(title, nil)
        let detail = on || off ? String(line.drop { $0 != ":" }.dropFirst(2)) : line
        for sentence in detail.components(separatedBy: ". ") { add(sentence, nil) }
        if let untilDone { add(String(untilDone.drop { $0 != ":" }.dropFirst(2)), nil) }
        menu.addItem(.separator())
        if !on {
            add(Text.turnOn, #selector(turnOn))
            add(Text.turnOnUntilDone, #selector(turnOnUntilDone))
        }
        if !off { add(Text.turnOff, #selector(turnOff)) }
        if on {
            let entry = add(Text.turnOffWhenDone, #selector(toggleUntilDone))
            entry.state = untilDone == nil ? .off : .on
        }
        menu.addItem(.separator())
        animalItem.isEnabled = true
        menu.addItem(animalItem)
        let motion = add(reduceMotion ? Text.animateReduced : Text.animate, reduceMotion ? nil : #selector(toggleMotion))
        motion.state = motionOff || reduceMotion ? .off : .on
        add(Text.openAtLogin, #selector(toggleLogin)).state = SMAppService.mainApp.status == .enabled ? .on : .off
        add(Text.uninstall, #selector(uninstall))
        add(Text.quit, #selector(quit))
    }

    @discardableResult
    func add(_ title: String, _ action: Selector?) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        entry.isEnabled = action != nil
        item.menu?.addItem(entry)
        return entry
    }

    func symbol(_ name: String) -> NSImage? { NSImage(systemSymbolName: name, accessibilityDescription: nil) }

    // MARK: 움직임. 상태가 바뀔 때 크게 움직이고, 켜져 있는 동안에는 가끔만 움직인다.

    var motionOff: Bool { UserDefaults.standard.bool(forKey: "motionOff") }
    var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    @objc func toggleMotion() {
        UserDefaults.standard.set(!motionOff, forKey: "motionOff")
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

    @objc func turnOn() { change(["on"]) }
    @objc func turnOnUntilDone() { change(["on", "--until-done"]) }
    @objc func turnOff() { change(["off"]) }
    @objc func toggleUntilDone(_ entry: NSMenuItem) { change(entry.state == .on ? ["until-done", "off"] : ["until-done"]) }
    @objc func quit() { NSApp.terminate(nil) }

    @objc func toggleLogin() {
        let login = SMAppService.mainApp
        do { if login.status == .enabled { try login.unregister() } else { try login.register() } }
        catch { alert(Text.openAtLoginFailed, error.localizedDescription) }
    }

    // 앱만 지우면 켜 둔 상태와 암호 없이 켜는 허용이 맥에 남는다.
    @objc func uninstall() {
        guard !busy, alert(Text.uninstallTitle,
                           Text.uninstallDetail,
                           confirm: Text.uninstallConfirm) else { return }
        Task {
            let result = await perform(["uninstall"])
            guard result.code == 0 else { alert(Text.uninstallFailed, result.output); return }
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
        item.menu?.items.forEach { $0.isEnabled = false }
        let (result, new) = await Task.detached { (run(command), run(["status"]).output) }.value
        busy = false
        status = new
        render()
        return result
    }

    /// confirm을 주면 취소 단추도 보여 주고, 확인을 눌렀는지 돌려준다.
    @discardableResult
    func alert(_ title: String, _ text: String, confirm: String? = nil) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        if let confirm {
            alert.addButton(withTitle: confirm)
            alert.addButton(withTitle: Text.cancel)
        }
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }
}
