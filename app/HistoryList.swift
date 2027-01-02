// 기록 화면의 목록. 켠 날마다 묶고, 기록 하나를 한 칸으로 보여 준다.
import SwiftUI

struct HistoryList: View {
    let sessions: [Session]
    let dark: Bool
    private var small: Color { hex(dark ? 0xA4ACB6 : 0x656C75) }
    private var card: Color { hex(dark ? 0x2E3238 : 0xFFFFFF) }
    private var line: Color { hex(dark ? 0x3F454D : 0xE4E7EB) }
    private var problem: Color { hex(dark ? 0xFF9F5A : 0xB84A00) }
    private var size: CGFloat { wideLetters ? 19 : 17 }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Session.days(sessions), id: \.day) { day in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        label(Text.day(day.day), size: 12, line: 16, weight: .semibold)
                        Spacer()
                        if let total = Text.total(day.sessions) { label(total, size: 11, line: 16) }
                    }
                    .foregroundStyle(small).padding(.horizontal, 6)
                    cards(day.sessions)
                }
            }
        }
    }

    private func cards(_ sessions: [Session]) -> some View {
        VStack(spacing: 0) {
            ForEach(sessions) { s in
                if s.id != sessions.first?.id { line.frame(height: 1).padding(.leading, 48) }
                HStack(alignment: .top, spacing: 10) {
                    badge(s)
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(alignment: .firstTextBaseline) {
                            label(Text.reason(s), size: 13, line: size, weight: .semibold)
                            Spacer(minLength: 6)
                            if let length = Text.length(s) { label(length, size: 12, line: size).monospacedDigit().foregroundStyle(small) }
                        }
                        label(Text.period(s), size: 12, line: wideLetters ? 18 : 16).foregroundStyle(small)
                        if !s.sleptWhileOn.isEmpty { bar(s).padding(.vertical, 4) }
                        ForEach(Text.sleeps(s), id: \.text) { note in
                            label(note.text, size: 12, line: wideLetters ? 18 : 16).foregroundStyle(note.isProblem ? problem : small)
                        }
                    }
                }
                .padding(EdgeInsets(top: 9, leading: 12, bottom: 9, trailing: 12))
            }
        }
        .background(card, in: .rect(cornerRadius: 14))
    }

    private func look(_ s: Session) -> (symbol: String, color: Color) {
        let gray = hex(dark ? 0x7D8792 : 0x8A939D)
        return switch s.end {
        case .stillOn: ("sun.max.fill", hex(0xFF7A1A))
        case .unseen: ("questionmark", gray)
        case .off(_, "done", _): ("checkmark", hex(dark ? 0x3FA66B : 0x2E9E5B))
        case .off(_, "battery", _): ("battery.25percent", hex(0xD9822B))
        case .off(_, "time", _): ("powerplug.fill", hex(dark ? 0x5B8DD6 : 0x3D74C4))
        case .off(_, "hot", _): ("thermometer.high", hex(dark ? 0xE0604F : 0xD0463A))
        case .off(_, "manual", _): ("power", hex(dark ? 0x6A7D99 : 0x536B8C))
        default: ("questionmark", gray)
        }
    }

    private func badge(_ s: Session) -> some View {
        let look = look(s)
        return Image(systemName: look.symbol).font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
            .frame(width: 26, height: 26).background(look.color, in: .circle).accessibilityHidden(true)
    }

    /// 켜져 있던 시간. 그동안 잠든 곳은 비워 보인다.
    private func bar(_ s: Session) -> some View {
        let end: Date = if case .off(let at, _, _) = s.end { at } else { Date() }
        let all = max(1, end.timeIntervalSince(s.start))
        return GeometryReader { g in
            Capsule().fill(hex(0xFF7A1A))
            ForEach(s.sleptWhileOn, id: \.from) { z in
                Rectangle().fill(hex(dark ? 0x12182A : 0x1B2440))
                    .frame(width: max(3, g.size.width * z.to.timeIntervalSince(z.from) / all))
                    .offset(x: g.size.width * z.from.timeIntervalSince(s.start) / all)
            }
        }
        .frame(height: 6).clipShape(.capsule)
    }
}
