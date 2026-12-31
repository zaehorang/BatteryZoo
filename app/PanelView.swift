// 패널의 화면(무대형). 값은 PanelModel에서 읽고, 누른 일은 App이 한다.
import SwiftUI

@Observable final class PanelModel {
    enum Rule { case charging, battery(secondsLeft: Double, floor: Int) }

    var isOpen = false
    var showsSettings = false
    var state: App.State?       // nil이면 아직 읽지 못했다.
    var busy = false
    var problem = ""            // state가 unknown일 때 보여 줄 안내
    var minutesOn: Int?
    var rule = Rule.charging
    var energy = 1.0
    var animal = Animal.all[0]
    var scene: (motion: Motion, start: Date)?    // 켜고 끌 때의 큰 움직임
    var untilDone = false
    var motionOff = false
    var reduceMotion = false
    var openAtLogin = false

    var title: String {
        if busy { return Text.working }
        return switch state {
        case nil: Text.checking
        case .on: Text.titleOn
        case .off: Text.titleOff
        case .unknown: Text.attention
        }
    }

    var subtitle: String {
        switch state {
        case nil: " "
        case .on: Text.on(minutes: minutesOn)
        case .off: Text.subtitleOff
        case .unknown: problem
        }
    }

    var ruleText: String {
        guard state == .on else { return Text.ruleOff }
        return switch rule {
        case .charging: Text.ruleCharging
        case .battery(let left, let floor): Text.ruleBattery(minutes: Int(max(0, left) / 60), floor: floor)
        }
    }
}

struct PanelView: View {
    let app: App
    let model: PanelModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let colors = Colors(on: model.state == .on, dark: scheme == .dark)
        Group {
            if model.showsSettings { settings(colors) } else { main(colors) }
        }
        .frame(width: 320)
        .foregroundStyle(colors.text)
        .background(colors.background)
        .clipShape(.rect(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(colors.border) }
        .fixedSize()
    }

    // MARK: 첫 화면

    private func main(_ colors: Colors) -> some View {
        VStack(spacing: 0) {
            stage(colors)
            VStack(spacing: 12) {
                Button { model.state == .off ? app.turnOn() : app.turnOff() } label: {
                    SwiftUI.Text(model.state == .on || model.state == .unknown ? Text.turnOff : Text.turnOn)
                        .font(.heading(korean ? 18 : 17))
                        .frame(maxWidth: .infinity).frame(height: 46)
                        .foregroundStyle(colors.buttonText)
                        .background(colors.button, in: .capsule)
                        .contentShape(.capsule)
                }
                .disabled(model.busy || model.state == nil)
                if model.state == .on || model.state == .off {
                    label(model.ruleText, size: 12, line: korean ? 18 : 16).foregroundStyle(colors.note)
                        .multilineTextAlignment(.center)
                }
                divided(colors, space: 12) {
                    toggle(Text.untilDone, detail: Text.untilDoneDetail, bold: true, colors, isOn: model.untilDone, set: app.setUntilDone)
                        .disabled(model.busy || model.state == nil || model.state == .unknown)
                }
                divided(colors, space: 10) {
                    HStack(spacing: 0) { ForEach(Animal.all, id: \.id) { small($0, colors) } }.frame(maxWidth: .infinity)
                }
            }
            .padding(14)
        }
        .buttonStyle(Press())
    }

    private func stage(_ colors: Colors) -> some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                round(Text.settings, "slider.horizontal.3", 32, 15, colors) { app.openSettings() }
            }
            HStack {
                round(Text.previousAnimal, "chevron.left", 36, 14, colors) { app.pick(offset: -1) }
                Spacer()
                bigAnimal(colors).frame(width: 132, height: 132)
                    .accessibilityElement().accessibilityLabel(model.animal.name).accessibilityAddTraits(.isImage)
                Spacer()
                round(Text.nextAnimal, "chevron.right", 36, 14, colors) { app.pick(offset: 1) }
            }
            .padding(.top, -8)
            laptop(colors).padding(.top, -13)
            VStack(spacing: 2) {
                SwiftUI.Text(model.title).font(.heading(korean ? 25 : 24)).frame(height: korean ? 32 : 28)
                    .accessibilityAddTraits(.isHeader)
                label(model.subtitle, size: 13, line: korean ? 19 : 17, weight: .medium).multilineTextAlignment(.center)
            }
            .padding(.top, 16)
        }
        .padding(EdgeInsets(top: 12, leading: 14, bottom: 16, trailing: 14))
        .foregroundStyle(colors.ink)
        .background(alignment: .topLeading) { Circle().fill(colors.orb).frame(width: 34).offset(x: 34, y: 30) }
        .background(colors.stage)
    }

    /// 닫혀 있을 때는 그리지 않는다.
    @ViewBuilder private func bigAnimal(_ colors: Colors) -> some View {
        if !model.isOpen {
            Color.clear
        } else if model.motionOff || model.reduceMotion || (model.state != .on && model.scene == nil) {
            still(model.animal, awake: model.state == .on, side: 132, ink: colors.ink)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                let scene = model.scene, seconds = max(0, context.date.timeIntervalSince(scene?.start ?? .distantPast))
                if let scene, seconds < scene.motion.duration {
                    picture(model.animal, scene.motion, seconds, 132, colors.ink)
                } else if model.state == .on {
                    let rest = scene.map { seconds - $0.motion.duration } ?? context.date.timeIntervalSinceReferenceDate
                    picture(model.animal, .awake(energy: model.energy), rest.truncatingRemainder(dividingBy: Motion.awakeDuration), 132, colors.ink)
                } else {
                    still(model.animal, awake: false, side: 132, ink: colors.ink)
                }
            }
        }
    }

    private func still(_ animal: Animal, awake: Bool, side: CGFloat, ink: Color) -> some View {
        awake ? picture(animal, .awake(energy: model.energy), 0, side, ink)
            : picture(animal, .turningOff, Motion.turningOffDuration, side, ink)
    }

    private func picture(_ animal: Animal, _ motion: Motion, _ seconds: Double, _ side: CGFloat, _ ink: Color) -> Image {
        Image(nsImage: animal.frame(motion, at: seconds, ink: NSColor(ink), size: side * 72 / 80))
    }

    private func laptop(_ colors: Colors) -> some View {
        VStack(spacing: 1) {
            UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4).fill(colors.lid).frame(width: 194, height: 5)
            UnevenRoundedRectangle(topLeadingRadius: 1, bottomLeadingRadius: 9, bottomTrailingRadius: 9, topTrailingRadius: 1)
                .fill(colors.laptop).frame(width: 200, height: 9)
                .overlay(alignment: .top) {
                    UnevenRoundedRectangle(bottomLeadingRadius: 3, bottomTrailingRadius: 3).fill(colors.lid).frame(width: 36, height: 3)
                }
        }
        .accessibilityHidden(true)
    }

    private func small(_ animal: Animal, _ colors: Colors) -> some View {
        let selected = animal.id == model.animal.id
        return Button { app.pick(animal) } label: {
            still(animal, awake: selected && model.state == .on, side: 22, ink: colors.text)
                .frame(width: 26, height: 26)
                .background(selected ? colors.selected : .clear, in: .rect(cornerRadius: 8))
                .contentShape(.rect)
        }
        .help(animal.name)
        .accessibilityLabel(animal.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: 설정 화면

    private func settings(_ colors: Colors) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Button { model.showsSettings = false } label: {
                    Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold)).frame(width: 28, height: 28).contentShape(.rect)
                }
                .accessibilityLabel(Text.back)
                .padding(.leading, -8)
                SwiftUI.Text(Text.settings).font(.heading(17)).accessibilityAddTraits(.isHeader)
            }
            .frame(height: 32)
            .padding(.bottom, 8)
            row(colors) {
                toggle(Text.animate, detail: model.reduceMotion ? Text.reduceMotionNote : nil, colors,
                       isOn: !model.motionOff && !model.reduceMotion) { _ in app.toggleMotion() }
                    .disabled(model.reduceMotion)
            }
            row(colors) { toggle(Text.openAtLogin, colors, isOn: model.openAtLogin) { _ in app.toggleLogin() } }
            row(colors) { action(Text.uninstall, app.uninstall).disabled(model.busy) }
            row(colors) { action(Text.quit, app.quit) }
        }
        .padding(EdgeInsets(top: 12, leading: 16, bottom: 8, trailing: 16))
        .buttonStyle(Press())
    }

    private func row(_ colors: Colors, @ViewBuilder _ content: () -> some View) -> some View {
        content().frame(minHeight: 40).overlay(alignment: .top) { colors.line.frame(height: 1) }
    }

    private func action(_ title: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            label(title, size: 13, line: korean ? 19 : 17).frame(maxWidth: .infinity, minHeight: 40, alignment: .leading).contentShape(.rect)
        }
    }

    // MARK: 부품

    private func divided(_ colors: Colors, space: CGFloat, @ViewBuilder _ content: () -> some View) -> some View {
        content().padding(.top, space).overlay(alignment: .top) { colors.line.frame(height: 1) }
    }

    private func round(_ name: String, _ symbol: String, _ size: CGFloat, _ icon: CGFloat, _ colors: Colors, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(systemName: symbol).font(.system(size: icon, weight: .semibold))
                .frame(width: size, height: size).background(colors.chip, in: .circle).contentShape(.circle)
        }
        .help(name)
        .accessibilityLabel(name)
    }

    private func toggle(_ title: String, detail: String? = nil, bold: Bool = false, _ colors: Colors,
                        isOn: Bool, set: @escaping @MainActor @Sendable (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { isOn }, set: set)) {
            VStack(alignment: .leading, spacing: 0) {
                label(title, size: 13, line: korean ? 19 : 17, weight: bold ? .semibold : .regular)
                if let detail { label(detail, size: 11, line: korean ? 16 : 14).foregroundStyle(colors.small) }
            }
        }
        .toggleStyle(Switch(colors: colors))
    }

    private func label(_ text: String, size: CGFloat, line: CGFloat, weight: Font.Weight = .regular) -> some View {
        let font = NSFont.systemFont(ofSize: size)
        let natural = (font.ascender - font.descender + font.leading).rounded(.up)
        return SwiftUI.Text(keepingWords(text)).font(.system(size: size, weight: weight))
            .lineSpacing(max(0, line - natural)).padding(.vertical, max(0, line - natural) / 2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(text)
    }

    /// 한국어를 단어 중간에서 줄바꿈하지 않도록 글자 사이를 붙인다.
    private func keepingWords(_ text: String) -> String {
        guard korean else { return text }
        return text.split(separator: " ", omittingEmptySubsequences: false)
            .map { $0.map(String.init).joined(separator: "\u{2060}") }.joined(separator: " ")
    }
}

private struct Press: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(!enabled ? 0.45 : configuration.isPressed ? 0.7 : 1)
    }
}

private struct Switch: ToggleStyle {
    let colors: Colors
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 12) {
                configuration.label.frame(maxWidth: .infinity, alignment: .leading)
                Capsule().fill(configuration.isOn ? colors.switchOn : colors.switchOff).frame(width: 38, height: 22)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(.white).shadow(color: .black.opacity(0.3), radius: 1, y: 1).frame(width: 18).padding(2)
                    }
            }
            .contentShape(.rect)
        }
        .buttonStyle(Press())
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label }.disabled(!enabled) }
    }
}

private extension Font {
    /// 제목 글꼴. Jua는 굵기가 하나뿐이다.
    static func heading(_ size: CGFloat) -> Font { .custom(korean ? "Jua-Regular" : "Fredoka-SemiBold", fixedSize: size) }
}

private struct Colors {
    let on: Bool, dark: Bool

    var stage: Color { on ? hex(dark ? 0x82BFE4 : 0x9ED4F5) : hex(dark ? 0x14233B : 0x1B2D49) }
    var ink: Color { hex(on ? 0x14212E : 0xEAF1FB) }
    var orb: Color { hex(on ? 0xFFE27A : 0x5B7196) }
    var laptop: Color { hex(on ? 0x5D6F80 : 0x8797AD) }
    var lid: Color { hex(on ? 0x3F4F5E : 0xB3C0D2) }
    var chip: Color { .white.opacity(on ? 0.5 : 0.14) }
    var background: Color { hex(dark ? 0x212429 : 0xFFFFFF) }
    var text: Color { hex(dark ? 0xF2F3F5 : 0x1D1D1F) }
    var note: Color { hex(dark ? 0xB3BAC3 : 0x565D66) }
    var small: Color { hex(dark ? 0xA4ACB6 : 0x656C75) }
    var line: Color { hex(dark ? 0x3A3F46 : 0xE4E7EA) }
    var border: Color { dark ? .white.opacity(0.14) : .black.opacity(0.12) }
    var button: Color { on ? hex(dark ? 0xF2F3F5 : 0x1D1D1F) : switchOn }
    var buttonText: Color { hex(on && !dark ? 0xFFFFFF : 0x1D1D1F) }
    var switchOn: Color { hex(0xFF7A1A) }
    var switchOff: Color { hex(dark ? 0x5B626C : 0xC3C8CE) }
    var selected: Color { hex(dark ? 0x5A3823 : 0xFFE3CF) }

    private func hex(_ value: Int) -> Color {
        Color(red: Double(value >> 16) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}
