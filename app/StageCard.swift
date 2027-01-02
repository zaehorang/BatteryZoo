// 패널 맨 위 카드. 덮은 맥북 위에 고른 동물이 앉아 있고, 큰 스위치로 켜고 끈다.
import SwiftUI

struct StageCard: View {
    let app: App
    let model: PanelModel
    let dark: Bool

    var body: some View {
        let on = model.awake
        let sky = on ? hex(dark ? 0xE6EAEF : 0xFFFFFF) : hex(0x101A2B)
        let ink = hex(on ? 0x14212E : 0xEAF1FB), small = hex(on ? 0x525A63 : 0xAEBBD0)
        VStack(spacing: 0) {
            bigAnimal(hex(on ? model.animal.day : model.animal.night)).frame(width: 124, height: 124).accessibilityHidden(true)
            laptop(body: hex(on ? 0x5D6F80 : 0x8797AD), lid: hex(on ? 0x3F4F5E : 0xB3C0D2)).padding(.top, -13)
            power(small).padding(.top, 14)
            ink.opacity(on ? 0.14 : 0.18).frame(height: 1).padding(.top, 12)
            rule(small).padding(.top, 10)
        }
        .padding(EdgeInsets(top: 12, leading: 14, bottom: 14, trailing: 14))
        .foregroundStyle(ink)
        .background(alignment: .topLeading) {
            // 해와 달. 가운데가 카드 왼쪽에서 41, 위에서 37이다.
            Group { if on { sun } else { Moon().fill(hex(0xFFE9A8)).frame(width: 36, height: 36) } }
                .frame(width: 60, height: 60).offset(x: 11, y: 7).accessibilityHidden(true)
        }
        .background {
            // 켜진 밝은 모드에서는 아래 카드도 흰색이라 테두리와 그림자로 구분한다.
            RoundedRectangle(cornerRadius: 14).fill(sky).shadow(color: .black.opacity(on && !dark ? 0.1 : 0), radius: 2, y: 1)
            if on != dark { RoundedRectangle(cornerRadius: 14).strokeBorder(hex(on ? 0xC3D3DF : 0x34476A)) }
        }
    }

    // 확인이 필요한 상태는 켜져 있을 수 있으니, 누르면 끄도록 켜짐으로 보여 준다.
    private func power(_ small: Color) -> some View {
        Toggle(isOn: Binding(get: { model.state == .on || model.state == .unknown },
                             set: { [app] in $0 ? app.turnOn() : app.turnOff() })) {
            VStack(alignment: .leading, spacing: 0) {
                label(Text.keepAwake, size: 12, line: wideLetters ? 18 : 16, weight: .semibold).foregroundStyle(small)
                label(model.subtitle, size: language == .ja ? 19 : 20, line: language == .ja ? 26 : 27, weight: .bold).kerning(-0.4).lineLimit(2)
            }
        }
        .toggleStyle(Switch(onColor: hex(0xFF7A1A), offColor: hex(0x56688A), size: CGSize(width: 52, height: 30), dims: false))
        .disabled(model.busy || model.state == nil)
    }

    /// 언제 꺼지는지. 첫 줄이 중심이고 둘째 줄은 덧붙이는 말이다.
    private func rule(_ small: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(Array(model.rules.enumerated()), id: \.offset) { i, text in
                if i == 0 { label(text, size: 13, line: wideLetters ? 19 : 17, weight: .semibold) }
                else { label(text, size: 12, line: wideLetters ? 18 : 16).foregroundStyle(small) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func laptop(body: Color, lid: Color) -> some View {
        VStack(spacing: 1) {
            UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4).fill(lid).frame(width: 194, height: 5)
            UnevenRoundedRectangle(topLeadingRadius: 1, bottomLeadingRadius: 9, bottomTrailingRadius: 9, topTrailingRadius: 1)
                .fill(body).frame(width: 200, height: 9)
                .overlay(alignment: .top) {
                    UnevenRoundedRectangle(bottomLeadingRadius: 3, bottomTrailingRadius: 3).fill(lid).frame(width: 36, height: 3)
                }
        }
        .accessibilityHidden(true)
    }

    /// 닫혀 있을 때는 그리지 않는다.
    @ViewBuilder private var sun: some View {
        if model.isOpen {
            if model.motionOff || model.reduceMotion {
                Sun(seconds: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 20)) { Sun(seconds: $0.date.timeIntervalSinceReferenceDate) }
            }
        }
    }

    /// 닫혀 있을 때는 그리지 않는다.
    @ViewBuilder private func bigAnimal(_ ink: Color) -> some View {
        if !model.isOpen {
            Color.clear
        } else if model.motionOff || model.reduceMotion || (!model.awake && model.scene == nil) {
            still(model.animal, awake: model.awake, energy: model.energy, side: 124, ink: ink)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                let scene = model.scene, seconds = max(0, context.date.timeIntervalSince(scene?.start ?? .distantPast))
                if let scene, seconds < scene.motion.duration {
                    picture(model.animal, scene.motion, seconds, 124, ink)
                } else if model.awake {
                    let rest = scene.map { seconds - $0.motion.duration } ?? context.date.timeIntervalSinceReferenceDate
                    picture(model.animal, .awake(energy: model.energy), rest.truncatingRemainder(dividingBy: Motion.awakeDuration), 124, ink)
                } else {
                    still(model.animal, awake: false, energy: 1, side: 124, ink: ink)
                }
            }
        }
    }
}

/// 불꽃이 제각각 길어졌다 짧아지며 이글거리는 해. 4초마다 되풀이된다.
private struct Sun: View {
    let seconds: Double

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            context.fill(flames(center, base: 15, reach: 13.5, shift: 0), with: .color(hex(0xFF7A1A)))
            context.fill(flames(center, base: 13.5, reach: 9, shift: 1.3), with: .color(hex(0xFFB52E)))
            context.fill(Path(ellipseIn: CGRect(x: center.x - 12.5, y: center.y - 12.5, width: 25, height: 25)), with: .color(hex(0xFFE27A)))
        }
    }

    private func flames(_ center: CGPoint, base: Double, reach: Double, shift: Double) -> Path {
        let count = 9, step = 2 * Double.pi / Double(count), turn = seconds.truncatingRemainder(dividingBy: 4) / 4 * 2 * .pi
        func point(_ angle: Double, _ radius: Double) -> CGPoint {
            CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
        }
        var path = Path()
        path.move(to: point(-step / 2, base))
        for i in 0..<count {
            let angle = Double(i) * step, phase = Double(i) * 2.4 + shift
            let flicker = 0.68 + 0.2 * sin(turn * 3 + phase) + 0.12 * sin(turn * 7 + phase * 1.7)
            let tip = point(angle + step * (0.3 + 0.28 * sin(turn * 2 + phase)), base + reach * flicker)
            path.addQuadCurve(to: tip, control: point(angle - step * 0.3, base + reach * 0.55))
            path.addQuadCurve(to: point(angle + step / 2, base), control: point(angle + step * 0.38, base + reach * 0.2))
        }
        path.closeSubpath()
        return path
    }
}

private struct Moon: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        let bite = rect.insetBy(dx: rect.width * 0.08, dy: rect.height * 0.08).offsetBy(dx: rect.width * 0.3, dy: -rect.height * 0.14)
        return Path(ellipseIn: rect).subtracting(Path(ellipseIn: bite))
    }
}
