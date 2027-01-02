// 패널의 화면. 맨 위 카드는 StageCard.swift에 있다. 값은 PanelModel에서 읽고, 누른 일은 App이 한다.
import SwiftUI

@Observable final class PanelModel {
    enum Page { case main, settings, language, history }
    enum Rule { case charging, battery(secondsLeft: Double, floor: Int) }

    var isOpen = false
    var page = Page.main
    var state: App.State?       // nil이면 아직 읽지 못했다.
    var busy = false
    var problem = ""            // state가 unknown일 때 보여 줄 안내
    var minutesOn: Int?
    var autoOffBroken = false   // 켜져 있지만 자동 꺼짐이 작동하지 않는다. state는 unknown이다.
    var rule = Rule.charging
    var energy = 1.0
    var animal = Animal.all[0]
    var scene: (motion: Motion, start: Date)?    // 켜고 끌 때의 큰 움직임
    var untilDone = false
    var sawWork = false         // 켠 뒤에 작업을 봤다. 그래야 작업이 끝날 때 꺼진다.
    var sessions: [Session] = []    // 켜고 끈 기록. 최근 것이 먼저다.
    var motionOff = false
    var reduceMotion = false
    var whenHot = true          // 덮은 맥이 뜨거우면 끈다. 아주 뜨거우면 이 값과 상관없이 끈다.
    var openAtLogin = false
    var language = chosenLanguage    // nil이면 맥의 언어를 따른다.

    var awake: Bool { state == .on || autoOffBroken }

    /// 마지막으로 꺼진 시각과 이유. 이유를 모르면 nil이다.
    var lastOff: String? {
        guard case .off(let at, let reason, let value) = sessions.first?.end else { return nil }
        return Text.lastOff(at, reason: reason, value: value)
    }

    var subtitle: String {
        if busy { return Text.working }
        if autoOffBroken { return Text.onWithoutAutoOff }
        return switch state {
        case nil: Text.checking
        case .on: Text.on(minutes: minutesOn)
        case .off: Text.off
        case .unknown: Text.attention
        }
    }

    /// 언제 꺼지는지. 둘째 줄은 없을 수 있다.
    var rules: [String] {
        switch state {
        case nil: return [" "]    // 읽는 동안에도 자리를 지킨다.
        case .unknown: return [problem]
        case .off: return [Text.ruleOff, lastOff].compactMap(\.self)
        case .on: break
        }
        return switch rule {
        case .charging: !untilDone ? [Text.ruleCharging] : sawWork ? [Text.ruleWork] : Text.ruleWaiting
        case .battery(let left, let floor): Text.ruleBattery(minutes: Int(max(0, left) / 60), floor: floor, untilDone: untilDone)
        }
    }
}

struct PanelView: View {
    let app: App
    let model: PanelModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let colors = Colors(dark: scheme == .dark)
        Group {
            switch model.page {
            case .main: main(colors)
            case .settings: settings(colors)
            case .language: languages(colors)
            case .history: history(colors)
            }
        }
        .id(model.language)    // 언어를 바꾸면 모든 글을 새로 그린다.
        .frame(width: 320)
        .foregroundStyle(colors.text)
        .background(colors.background)
        .clipShape(.rect(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(colors.border) }
        .fixedSize()
    }

    // MARK: 첫 화면

    private func main(_ colors: Colors) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            StageCard(app: app, model: model, dark: scheme == .dark)
            if model.state == .on {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "thermometer.medium").font(.system(size: 14)).frame(width: 14, height: wideLetters ? 18 : 16).accessibilityHidden(true)
                    label(Text.heat, size: 12, line: wideLetters ? 18 : 16)
                }
                .foregroundStyle(colors.heat).padding(.horizontal, 6)
            }
            toggle(Text.untilDone, detail: Text.untilDoneDetail, bold: true, colors, isOn: model.untilDone, set: app.setUntilDone)
                .disabled(model.busy || model.state == nil || model.state == .unknown)
                .padding(EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14))
                .background(colors.card, in: .rect(cornerRadius: 14))
            animals(colors)
            HStack(spacing: 0) {
                link(Text.settings, "slider.horizontal.3", app.openSettings)
                Spacer()
                link(Text.history, "clock.arrow.circlepath") { model.page = .history }
            }
            .foregroundStyle(colors.small)
        }
        .padding(12)
        .buttonStyle(Press())
    }

    private func link(_ title: String, _ symbol: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 14, weight: .medium)).frame(width: 16)
                label(title, size: 13, line: wideLetters ? 19 : 17)
            }
            .padding(.horizontal, 8).frame(height: 30).contentShape(.rect)
        }
    }

    private func animals(_ colors: Colors) -> some View {
        VStack(spacing: 6) {
            HStack {
                label(Text.animal, size: 12, line: wideLetters ? 18 : 16, weight: .semibold)
                Spacer()
                label(model.animal.name, size: 12, line: wideLetters ? 18 : 16)
            }
            .foregroundStyle(colors.small).padding(.horizontal, 6)
            VStack(spacing: 4) {
                HStack(spacing: 4) { ForEach(Animal.all.prefix(6), id: \.id) { small($0, colors) } }
                HStack(spacing: 4) { ForEach(Animal.all.dropFirst(6), id: \.id) { small($0, colors) } }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.top, 4)
    }

    private func small(_ animal: Animal, _ colors: Colors) -> some View {
        let selected = animal.id == model.animal.id
        return Button { app.pick(animal) } label: {
            still(animal, awake: selected && model.awake, energy: model.energy, side: 30, ink: colors.text)
                .frame(width: 42, height: 42)
                .background(selected ? colors.selected : .clear, in: .rect(cornerRadius: 11))
                .contentShape(.rect)
        }
        .help(animal.name)
        .accessibilityLabel(animal.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: 설정 화면

    private func settings(_ colors: Colors) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            header(Text.settings)
            group(Text.behavior, colors) {
                row(colors, first: true) { toggle(Text.whenHot, detail: Text.whenHotDetail(model.whenHot), colors, isOn: model.whenHot, set: app.setWhenHot).padding(.vertical, 6) }
                row(colors) { toggle(Text.openAtLogin, colors, isOn: model.openAtLogin) { _ in app.toggleLogin() } }
            }
            group(Text.display, colors) {
                row(colors, first: true) {
                    toggle(Text.animate, detail: model.reduceMotion ? Text.reduceMotionNote : nil, colors,
                           isOn: !model.motionOff && !model.reduceMotion) { _ in app.toggleMotion() }
                        .padding(.vertical, 6).disabled(model.reduceMotion)
                }
                row(colors) {
                    Button { model.page = .language } label: {
                        HStack(spacing: 6) {
                            label(Text.languageTitle, size: 13, line: wideLetters ? 19 : 17)
                            Spacer()
                            label(model.language?.name ?? Text.sameAsMac, size: 13, line: wideLetters ? 19 : 17).foregroundStyle(colors.small)
                            Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(colors.small)
                        }
                        .frame(minHeight: 44).contentShape(.rect)
                    }
                }
            }
            group(nil, colors) {
                row(colors, first: true) { action(Text.uninstall, app.uninstall).disabled(model.busy) }
                row(colors) { action(Text.quit, app.quit) }
            }
        }
        .padding(12)
        .buttonStyle(Press())
    }

    // MARK: 언어 화면

    private func languages(_ colors: Colors) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            header(Text.languageTitle, back: .settings)
            group(nil, colors) {
                ForEach([nil] + Language.allCases, id: \.self) { choice in
                    let selected = choice == model.language
                    row(colors, first: choice == nil) {
                        Button { app.pick(choice) } label: {
                            HStack {
                                label(choice?.name ?? Text.sameAsMac, size: 13, line: 19)
                                Spacer()
                                if selected { Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold)).foregroundStyle(colors.switchOn) }
                            }
                            .frame(minHeight: 44).contentShape(.rect)
                        }
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .disabled(model.busy)
            }
        }
        .padding(12)
        .buttonStyle(Press())
    }

    private func group(_ title: String?, _ colors: Colors, @ViewBuilder _ rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                label(title, size: 12, line: 16, weight: .semibold).foregroundStyle(colors.small).padding(.horizontal, 6).accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0, content: rows).padding(.horizontal, 14).padding(.vertical, 2).background(colors.card, in: .rect(cornerRadius: 14))
        }
    }

    private func row(_ colors: Colors, first: Bool = false, @ViewBuilder _ content: () -> some View) -> some View {
        content().frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .overlay(alignment: .top) { if !first { colors.cardLine.frame(height: 1) } }
    }

    private func header(_ title: String, back: PanelModel.Page = .main) -> some View {
        HStack(spacing: 6) {
            Button { model.page = back } label: {
                Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold)).frame(width: 28, height: 28).contentShape(.rect)
            }
            .accessibilityLabel(Text.back)
            .padding(.leading, -4)
            SwiftUI.Text(title).font(.system(size: 17, weight: .semibold)).accessibilityAddTraits(.isHeader)
        }
        .frame(height: 32)
    }

    // MARK: 기록 화면

    private func history(_ colors: Colors) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header(Text.history).padding(.leading, -4).padding(.bottom, 8)
            if model.sessions.isEmpty {
                label(Text.noHistory, size: 13, line: wideLetters ? 19 : 17).foregroundStyle(colors.small)
                    .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading).overlay(alignment: .top) { colors.line.frame(height: 1) }
            } else {
                ScrollView {
                    HistoryList(sessions: model.sessions, dark: scheme == .dark)
                }
                .frame(maxHeight: 400)    // 기록이 적으면 그만큼만 차지한다.
            }
        }
        .padding(EdgeInsets(top: 12, leading: 16, bottom: 8, trailing: 16))
        .buttonStyle(Press())
    }

    private func action(_ title: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            label(title, size: 13, line: wideLetters ? 19 : 17).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
        }
    }

    // MARK: 부품

    private func toggle(_ title: String, detail: String? = nil, bold: Bool = false, _ colors: Colors,
                        isOn: Bool, set: @escaping @MainActor @Sendable (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { isOn }, set: { set($0) })) {
            VStack(alignment: .leading, spacing: 0) {
                label(title, size: 13, line: wideLetters ? 19 : 17, weight: bold ? .semibold : .regular)
                if let detail { label(detail, size: 11, line: wideLetters ? 16 : 14).foregroundStyle(colors.small) }
            }
        }
        .toggleStyle(Switch(onColor: colors.switchOn, offColor: colors.switchOff))
    }
}

// MARK: 두 화면이 함께 쓰는 부품

func still(_ animal: Animal, awake: Bool, energy: Double, side: CGFloat, ink: Color) -> some View {
    awake ? picture(animal, .awake(energy: energy), 0, side, ink)
        : picture(animal, .turningOff, Motion.turningOffDuration, side, ink)
}

func picture(_ animal: Animal, _ motion: Motion, _ seconds: Double, _ side: CGFloat, _ ink: Color) -> Image {
    Image(nsImage: animal.frame(motion, at: seconds, ink: NSColor(ink), size: side * 72 / 80))
}

func label(_ text: String, size: CGFloat, line: CGFloat, weight: Font.Weight = .regular) -> some View {
    let font = NSFont.systemFont(ofSize: size)
    let natural = (font.ascender - font.descender + font.leading).rounded(.up)
    return SwiftUI.Text(keepingWords(text)).font(.system(size: size, weight: weight))
        .lineSpacing(max(0, line - natural)).padding(.vertical, max(0, line - natural) / 2)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityLabel(text)
}

/// 한국어를 단어 중간에서 줄바꿈하지 않도록 글자 사이를 붙인다.
private func keepingWords(_ text: String) -> String {
    guard language == .ko else { return text }
    return text.split(separator: " ", omittingEmptySubsequences: false)
        .map { $0.map(String.init).joined(separator: "\u{2060}") }.joined(separator: " ")
}
struct Press: ButtonStyle {
    var dims = true
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(!enabled && dims ? 0.45 : configuration.isPressed ? 0.7 : 1)
    }
}

struct Switch: ToggleStyle {
    let onColor: Color, offColor: Color
    var size = CGSize(width: 38, height: 22)
    var dims = true    // 쓸 수 없을 때 글까지 흐리게 할지
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 12) {
                configuration.label.frame(maxWidth: .infinity, alignment: .leading)
                Capsule().fill(configuration.isOn ? onColor : offColor).frame(width: size.width, height: size.height)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(.white).shadow(color: .black.opacity(0.3), radius: 1, y: 1).frame(width: size.height - 4).padding(2)
                    }
                    .opacity(enabled || dims ? 1 : 0.45)
            }
            .contentShape(.rect)
        }
        .buttonStyle(Press(dims: dims))
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label }.disabled(!enabled) }
    }
}

private struct Colors {
    let dark: Bool

    var background: Color { hex(dark ? 0x1F2226 : 0xECEEF1) }
    var card: Color { hex(dark ? 0x2E3238 : 0xFFFFFF) }
    var text: Color { hex(dark ? 0xF2F3F5 : 0x1D1D1F) }
    var small: Color { hex(dark ? 0xA9B1BB : 0x616871) }
    var heat: Color { hex(dark ? 0xFF9F5A : 0xA84300) }
    var switchOn: Color { hex(0xFF7A1A) }
    var switchOff: Color { hex(dark ? 0x5B626C : 0xC3C8CE) }
    var selected: Color { hex(dark ? 0x5A3823 : 0xFFE3CF) }
    var line: Color { hex(dark ? 0x3A3F46 : 0xD4D8DD) }
    var cardLine: Color { hex(dark ? 0x3F454D : 0xE4E7EB) }
    var border: Color { dark ? .white.opacity(0.14) : .black.opacity(0.12) }
}

func hex(_ value: Int) -> Color {
    Color(red: Double(value >> 16) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
}
