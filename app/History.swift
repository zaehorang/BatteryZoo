// keep-awake.sh가 적은 기록을 켰다가 끈 것 하나씩으로 묶는다.
import Foundation

struct Session: Identifiable {
    enum End: Equatable { case stillOn, off(Date, reason: String, value: Int), unseen }    // unseen은 밖에서 꺼져 언제 꺼졌는지 모른다.
    struct Sleep: Equatable { let from: Date, to: Date }

    let start: Date
    var end = End.unseen
    var sleptWhileOn: [Sleep] = []
    var sleptAfter: Date?    // 꺼진 뒤 처음 잠든 시각
    var id: Date { start }

    /// 켜져 있던 시간. 언제 꺼졌는지 모르면 nil이다.
    var length: TimeInterval? {
        switch end {
        case .off(let at, _, _): max(0, at.timeIntervalSince(start))
        case .stillOn: max(0, Date().timeIntervalSince(start))
        case .unseen: nil
        }
    }

    /// 켠 날마다 묶는다.
    static func days(_ all: [Session]) -> [(day: Date, sessions: [Session])] {
        var days: [(day: Date, sessions: [Session])] = []
        for session in all {
            let day = Calendar.current.startOfDay(for: session.start)
            if days.last?.day == day { days[days.count - 1].sessions.append(session) } else { days.append((day, [session])) }
        }
        return days
    }

    /// 최근 것부터 돌려준다. 알아볼 수 없는 줄은 건너뛴다.
    static func read(_ text: String, isOn: Bool) -> [Session] {
        var all: [Session] = []
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: " ").map(String.init)
            guard parts.count >= 2, let seconds = Double(parts[0]) else { continue }
            let at = Date(timeIntervalSince1970: seconds)
            if parts[1] == "on" { all.append(Session(start: at)); continue }
            guard let last = all.indices.last else { continue }
            switch parts[1] {
            case "off" where parts.count > 2 && all[last].end == .unseen:
                all[last].end = .off(at, reason: parts[2], value: parts.count > 3 ? Int(parts[3]) ?? 0 : 0)
            case "slept" where parts.count > 2:
                let sleep = Sleep(from: at, to: Date(timeIntervalSince1970: Double(parts[2]) ?? seconds))
                if all[last].end != .unseen { all[last].sleptAfter = all[last].sleptAfter ?? at }
                else if !all[last].sleptWhileOn.contains(sleep) { all[last].sleptWhileOn.append(sleep) }
            default: break
            }
        }
        if isOn, let last = all.indices.last, all[last].end == .unseen { all[last].end = .stillOn }
        return all.reversed()
    }
}
