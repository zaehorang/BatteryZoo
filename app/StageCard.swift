// 패널 맨 위 카드. 덮은 맥북 위에 고른 동물이 앉아 있고, 큰 스위치로 켜고 끈다.
import SwiftUI

struct StageCard: View {
    let app: App
    let model: PanelModel
    let dark: Bool

    var body: some View {
        let on = model.state == .on
        let sky = on ? hex(dark ? 0x82BFE4 : 0x9ED4F5) : hex(dark ? 0x14233B : 0x1B2D49)
        let ink = hex(on ? 0x14212E : 0xEAF1FB)
        VStack(spacing: 0) {
            bigAnimal(ink).frame(width: 124, height: 124).accessibilityHidden(true)
            laptop(body: hex(on ? 0x5D6F80 : 0x8797AD), lid: hex(on ? 0x3F4F5E : 0xB3C0D2)).padding(.top, -13)
            power.padding(.top, 14)
        }
        .padding(EdgeInsets(top: 12, leading: 14, bottom: 14, trailing: 14))
        .foregroundStyle(ink)
        .background(alignment: .topLeading) {
            Circle().fill(hex(on ? 0xFFE27A : 0x5B7196)).frame(width: 30, height: 30).offset(x: 26, y: 20)    // 해와 달
        }
        .background(sky, in: .rect(cornerRadius: 14))
    }

    // 확인이 필요한 상태는 켜져 있을 수 있으니, 누르면 끄도록 켜짐으로 보여 준다.
    private var power: some View {
        Toggle(isOn: Binding(get: { model.state == .on || model.state == .unknown },
                             set: { [app] in $0 ? app.turnOn() : app.turnOff() })) {
            VStack(alignment: .leading, spacing: 0) {
                SwiftUI.Text(Text.keepAwake).font(.system(size: korean ? 16 : 17, weight: .bold)).kerning(korean ? -0.32 : -0.17).frame(height: 22)
                label(model.subtitle, size: 13, line: korean ? 19 : 17, weight: .medium)
            }
        }
        .toggleStyle(Switch(onColor: hex(0xFF7A1A), offColor: hex(0x56688A), size: CGSize(width: 52, height: 30), dims: false))
        .disabled(model.busy || model.state == nil)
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
    @ViewBuilder private func bigAnimal(_ ink: Color) -> some View {
        if !model.isOpen {
            Color.clear
        } else if model.motionOff || model.reduceMotion || (model.state != .on && model.scene == nil) {
            still(model.animal, awake: model.state == .on, energy: model.energy, side: 124, ink: ink)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                let scene = model.scene, seconds = max(0, context.date.timeIntervalSince(scene?.start ?? .distantPast))
                if let scene, seconds < scene.motion.duration {
                    picture(model.animal, scene.motion, seconds, 124, ink)
                } else if model.state == .on {
                    let rest = scene.map { seconds - $0.motion.duration } ?? context.date.timeIntervalSinceReferenceDate
                    picture(model.animal, .awake(energy: model.energy), rest.truncatingRemainder(dividingBy: Motion.awakeDuration), 124, ink)
                } else {
                    still(model.animal, awake: false, energy: 1, side: 124, ink: ink)
                }
            }
        }
    }
}
