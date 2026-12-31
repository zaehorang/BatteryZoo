// 동물의 움직임. 72x72 좌표(y는 아래 방향)로 그리고, 자세는 시간만으로 정해진다.
// 움직일 때 밖으로 나가는 부분을 위해 사방에 4씩 여백을 둔다. size는 72 단위가 차지하는 크기라서
// 기존 아이콘과 동물 크기가 같고, 이미지는 size*80/72로 조금 더 크다(18이면 20).
import AppKit

enum Motion {
    case turningOn
    /// energy: 남은 힘(0...1). 줄수록 불꽃이 작아지고 꾸벅꾸벅 존다.
    case awake(energy: Double)
    case turningOff

    static let turningOnDuration: TimeInterval = 2.8
    static let awakeDuration: TimeInterval = 8
    static let turningOffDuration: TimeInterval = 4.2

    var duration: TimeInterval {
        switch self {
        case .turningOn: Motion.turningOnDuration
        case .awake: Motion.awakeDuration
        case .turningOff: Motion.turningOffDuration
        }
    }
}

extension Animal {
    /// 움직임의 한 장. turningOn과 turningOff는 끝나면 마지막 장에 멈추고 awake는 되풀이한다.
    func frame(_ motion: Motion, at seconds: Double, dark: Bool, size: CGFloat = 18) -> NSImage {
        frame(motion, at: seconds, ink: dark ? .white : .black, size: size)
    }

    func frame(_ motion: Motion, at seconds: Double, ink: NSColor, size: CGFloat) -> NSImage {
        image(Pose(id, motion, seconds), ink, size)
    }

    /// 꺼짐 그림. turningOff의 마지막 장과 같고, template이라 색은 메뉴 막대가 정한다.
    func asleep(size: CGFloat = 18) -> NSImage {
        let image = image(Pose(id, .turningOff, Motion.turningOffDuration), .black, size)
        image.isTemplate = true
        return image
    }

    private func image(_ pose: Pose, _ ink: NSColor, _ size: CGFloat) -> NSImage {
        let side = size * 80 / 72
        return NSImage(size: NSSize(width: side, height: side), flipped: true) { [id] _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.scaleBy(x: side / 80, y: side / 80)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            // 켜짐 겹(면)이 아래에서 위로 차오른다. 경계는 픽셀에 맞춘다.
            let pixels = abs(context.convertToDeviceSpace(CGSize(width: 80, height: 80)).height)
            let edge = (pixels * (1 - pose.fill)).rounded() / pixels * 80
            if edge > 0 { drawLayer(id, pose, on: false, ink, CGRect(x: 0, y: 0, width: 80, height: edge), context) }
            if edge < 80 { drawLayer(id, pose, on: true, ink, CGRect(x: 0, y: edge, width: 80, height: 80 - edge), context) }
            return true
        }
    }
}

// MARK: - 시간 함수

private func clamp(_ v: CGFloat) -> CGFloat { min(1, max(0, v)) }
private func segment(_ t: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { clamp((t - a) / (b - a)) }
private func smooth(_ x: CGFloat) -> CGFloat { x * x * (3 - 2 * x) }
private func ease(_ t: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { smooth(segment(t, a, b)) }
/// a에서 b까지 올라갔다 내려온다.
private func bump(_ t: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { sin(.pi * segment(t, a, b)) }
/// a~b에 올라가 머물다가 c~d에 내려온다.
private func hold(_ t: CGFloat, _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
    ease(t, a, b) * (1 - ease(t, c, d))
}
private func mix(_ a: CGFloat, _ b: CGFloat, _ k: CGFloat) -> CGFloat { a + (b - a) * k }
/// 지나쳤다가 돌아오는 튕김.
private func spring(_ x: CGFloat) -> CGFloat { x <= 0 ? 0 : x >= 1 ? 1 : 1 - exp(-6 * x) * cos(10 * x) }

// MARK: - 자세

private struct Pose {
    var fill: CGFloat = 1       // 켜짐 겹이 차오른 비율
    var lid: CGFloat = 0        // 눈꺼풀. 1이면 감음
    var flame: CGFloat = 1      // 불꽃 크기
    var flicker: CGFloat = 0    // 불꽃이 일렁이는 정도
    var phase: CGFloat = 0      // 일렁임 위상. 초당 12장으로 끊는다
    var mouth: CGFloat = 0
    var breath: CGFloat = 0
    var leftEar: CGFloat = 1
    var rightEar: CGFloat = 1
    var out: CGFloat = 1        // 거북이 머리가 나온 정도
    var leg: CGFloat = 1
    var y: CGFloat = 0
    var rotation: CGFloat = 0   // 발밑을 축으로 기울기
    var spin: CGFloat = 0       // 가운데를 축으로 돌기
    var small: CGFloat = 1
    var look: CGFloat = 0
    var wink: CGFloat = 0
    var twitch: CGFloat = 0
    var croak: CGFloat = 0
    var snort: CGFloat = 0
    var scaleX: CGFloat = 1
    var scaleY: CGFloat = 1

    init(_ id: String, _ motion: Motion, _ seconds: Double) {
        var t = CGFloat(max(0, seconds))
        switch motion {
        case .turningOn, .turningOff: t = min(t, CGFloat(motion.duration))
        case .awake: break
        }
        phase = (t * 12).rounded(.down) / 12 * 6
        switch motion {
        case .turningOn: turnOn(id, t)
        case .awake(let energy):
            t = t.truncatingRemainder(dividingBy: CGFloat(Motion.awakeDuration))
            idle(id, t)
            if energy < 1 { tire(CGFloat(max(0, energy)), t) }
        case .turningOff: turnOff(t)
        }
    }

    private mutating func turnOn(_ id: String, _ t: CGFloat) {
        fill = ease(t, 0.5, 0.8)
        lid = 1 - segment(t, 0.78, 0.86)
        let u = segment(t, 0.78, 1.7)
        flame = u <= 0 ? 0 : clamp(u * 9) * (1 + 0.42 * exp(-3.5 * u) * cos(8 * u))
        scaleY = 1 - 0.13 * bump(t, 0.2, 0.6) + 0.09 * bump(t, 0.55, 1)
        scaleX = 1 + 0.07 * bump(t, 0.2, 0.6) - 0.05 * bump(t, 0.55, 1)
        y = -2 * bump(t, 0.6, 1.05)
        leftEar = spring(segment(t, 0.55, 1.3))
        rightEar = spring(segment(t, 0.68, 1.45))
        out = spring(segment(t, 0.55, 1.35))
        leg = ease(t, 0.4, 0.65)
        flicker = t > 0.8 ? 1 - ease(t, 2.2, 2.7) : 0
        switch id {
        case "tiger":
            mouth = hold(t, 1.05, 1.25, 1.85, 2.15)
        case "dragon":
            breath = hold(t, 1.05, 1.3, 2.15, 2.5)
        case "cat":
            let stretch = hold(t, 1, 1.3, 1.6, 1.9)
            scaleY += 0.1 * stretch
            scaleX -= 0.07 * stretch
            twitch = 0.3 * bump(t, 1.9, 2.1)
        case "fox":
            look = 6.5 * (hold(t, 1.1, 1.25, 1.5, 1.65) - hold(t, 1.6, 1.75, 2.1, 2.3))
            lid = max(lid, 0.3 * hold(t, 1.05, 1.15, 2.1, 2.3))
        case "pomeranian":
            let shake = hold(t, 0.95, 1.05, 1.7, 1.9)
            rotation = 0.16 * shake * sin(t * 38)
            scaleX += 0.07 * shake
            scaleY -= 0.03 * shake
        case "panda":
            spin = ease(t, 0.95, 1.9) * 2 * .pi
            small = 1 - 0.12 * bump(t, 0.9, 1.95)
        case "frog":
            for (start, height) in [(0.95, 15), (1.65, 8)] as [(CGFloat, CGFloat)] {
                let landing = bump(t, start + 0.48, start + 0.7)
                y -= height * bump(t, start, start + 0.5)
                scaleY -= 0.16 * landing
                scaleX += 0.1 * landing
            }
            small = 1 - 0.14 * hold(t, 0.8, 0.95, 2.1, 2.3)
        case "owl":
            spin = 1.5 * (hold(t, 1, 1.2, 1.45, 1.65) - hold(t, 1.6, 1.8, 2.05, 2.3))
            small = 1 - 0.12 * hold(t, 0.95, 1.15, 2.1, 2.3)
        case "pig":
            snort = bump(t, 0.95, 1.2) + hold(t, 1.25, 1.35, 1.9, 2.1)
            breath = hold(t, 1.25, 1.4, 1.9, 2.15)
        default: break
        }
    }

    private mutating func idle(_ id: String, _ t: CGFloat) {
        flicker = max(hold(t, 0, 0.3, 1.7, 2.1), hold(t, 5.4, 5.7, 7.4, 7.8))
        lid = max(bump(t, 2.6, 2.82), bump(t, 2.95, 3.17))
        if lid < 0.05 { lid = 0 }
        switch id {
        case "tiger":
            mouth = 0.55 * hold(t, 4, 4.2, 4.7, 4.95)
        case "dragon":
            breath = 0.5 * hold(t, 4, 4.2, 4.8, 5.1)
        case "rabbit":
            rightEar = 1 - 0.32 * bump(t, 4, 4.25) - 0.32 * bump(t, 4.35, 4.6)
            leftEar = 1 - 0.3 * bump(t, 4.7, 4.95)
        case "turtle":
            out = 1 - 0.6 * hold(t, 4, 4.25, 4.7, 5)
        case "cat":
            wink = hold(t, 4, 4.1, 4.45, 4.6)
            twitch = 0.3 * (bump(t, 4.7, 4.85) + bump(t, 4.9, 5.05))
        case "fox":
            look = 6.5 * (hold(t, 3.8, 4, 4.4, 4.6) - hold(t, 4.5, 4.7, 5, 5.2))
            lid = max(lid, 0.3 * hold(t, 3.8, 3.95, 5, 5.2))
        case "pomeranian":
            rotation = 0.24 * (hold(t, 3.9, 4.1, 4.5, 4.7) - hold(t, 4.6, 4.8, 5.1, 5.3))
        case "panda":
            rotation = 0.2 * sin((t - 3.9) * .pi * 1.4) * hold(t, 3.9, 4.1, 5, 5.3)
            small = 1 - 0.1 * hold(t, 3.8, 4, 5, 5.3)
        case "frog":
            croak = bump(t, 3.9, 4.4) + bump(t, 4.5, 5)
        case "owl":
            spin = 1.1 * hold(t, 3.9, 4.15, 4.8, 5.1)
            small = 1 - 0.1 * hold(t, 3.8, 4.1, 4.8, 5.1)
        case "pig":
            snort = bump(t, 3.9, 4.1) + bump(t, 4.2, 4.4)
            breath = 0.6 * hold(t, 4.2, 4.35, 4.6, 4.8)
        default: break
        }
    }

    /// 힘이 줄수록 고유 동작은 사라지고, 불꽃이 작아지며 꾸벅꾸벅 존다.
    private mutating func tire(_ energy: CGFloat, _ t: CGFloat) {
        let lost = 1 - energy
        let lively = clamp((energy - 0.45) / 0.25)
        for part in [\Pose.mouth, \.breath, \.look, \.wink, \.twitch, \.croak, \.snort, \.spin, \.rotation] {
            self[keyPath: part] *= lively
        }
        small = mix(1, small, lively)
        leftEar = mix(1, leftEar, lively)
        rightEar = mix(1, rightEar, lively)
        out = mix(1, out, lively)

        let cycle: CGFloat = 8 / 3
        let n = t.truncatingRemainder(dividingBy: cycle) / cycle
        let nod = clamp((0.72 - energy) / 0.6) * (n < 0.72 ? smooth(n / 0.72) : 1 - segment(n, 0.72, 0.82))
        flame = mix(0.6, 1, energy)
        lid = max(lid * lively, 0.5 * lost, nod * 1.02)
        if lid < 0.04 { lid = 0 }
        flicker *= 0.3 + 0.7 * energy
        y += 5 * nod
        rotation += 0.13 * nod
        scaleY -= 0.05 * nod
        leftEar -= 0.45 * lost + 0.3 * nod
        rightEar -= 0.3 * lost + 0.35 * nod
        out -= 0.35 * lost + 0.45 * nod
    }

    private mutating func turnOff(_ t: CGFloat) {
        lid = segment(t, 0.15, 0.35)
        flame = 1 - 0.8 * segment(t, 0.1, 0.35)
        mouth = hold(t, 0.5, 0.95, 1.4, 1.75)
        rotation = -0.05 * mouth
        fill = 1 - ease(t, 1.8, 2.4)
        leftEar = 1 - ease(t, 1.75, 2.3)
        rightEar = 1 - ease(t, 1.95, 2.5)
        out = 1 - ease(t, 1.5, 2.1)
        leg = 1 - ease(t, 2, 2.4)
        scaleY = (1 + 0.06 * mouth) * (1 - 0.05 * bump(t, 2.2, 2.7) + 0.035 * bump(t, 2.8, 4.1))
    }
}

// MARK: - 경로

private enum Outline {
    static let tiger = symmetric(36, 13, [
        [41, 13, 46, 14, 49, 16], [51, 8, 61, 6, 65, 13], [68, 19, 66, 25, 62, 28], [64, 33, 65, 38, 65, 42],
        [66, 45, 68, 47, 70, 49], [67, 51, 65, 52, 63, 52], [59, 61, 48, 66, 36, 66]])
    static let dragon = symmetric(36, 22, [
        [40, 22, 43, 21, 45, 18], [46, 12, 49, 6, 55, 2], [54, 6, 55, 10, 57, 12], [60, 13, 64, 12, 67, 9],
        [67, 16, 64, 21, 60, 25], [64, 26, 68, 26, 71, 25], [70, 30, 68, 34, 65, 36], [67, 38, 69, 39, 71, 39],
        [69, 45, 64, 49, 57, 49], [56, 62, 48, 69, 36, 69]])
    static let rabbitHead = symmetric(36, 30, [[42, 29, 50, 30, 55, 33], [62, 38, 65, 44, 65, 51], [65, 63, 50, 69, 36, 69]])
    static let rabbitEar = svg("M-7 2C-8 -14 -3 -30 4 -30C12 -30 11 -12 6 4Z")
    static let shell = svg("M1.5 54C1.5 35.5 10 26 24 26C38 26 46 35.5 46 54Z")
    static let turtleNeck = svg("M34 56L48 56C58 56 63 50.5 63 42.5C68 39 71 34.5 71 28C71 18.5 63.5 11.5 54 11.5C44.5 11.5 37 18.5 37 28C37 33 39 36.5 41 39.5L34 47Z")
    static let cat = symmetric(36, 17, [
        [41, 17, 45, 18, 48, 19], [53, 13, 58, 8, 62, 6], [66, 5, 67, 20, 66, 31], [70, 50, 58, 65, 36, 65]])
    static let fox = symmetric(36, 20, [
        [40, 20, 43, 20, 46, 21], [52, 13, 58, 6, 65, 4], [69, 6, 68, 22, 65, 32], [66, 39, 69, 43, 71, 47], [60, 50, 46, 68, 36, 68]])
    static let frog = symmetric(36, 21, [
        [38, 21, 39, 21, 40, 21], [40, 10, 45, 4, 53, 4], [62, 4, 68, 10, 68, 19], [68, 23, 67, 26, 65, 28],
        [69, 32, 70, 37, 70, 43], [70, 57, 55, 66, 36, 66]])
    static let pomeranian = symmetric(36, 13, [
        [40, 12, 43, 13, 45, 15], [48, 10, 52, 6, 56, 5], [59, 10, 60, 16, 59, 21], [66, 22, 68, 29, 64, 33],
        [71, 36, 71, 44, 65, 46], [68, 53, 62, 59, 56, 57], [54, 65, 45, 69, 41, 64], [40, 67, 38, 67, 36, 67]])
    static let owl = symmetric(36, 17, [[45, 17, 54, 13, 62, 5], [67, 14, 67, 26, 67, 38], [67, 57, 54, 67, 36, 67]])
    static let pig = symmetric(36, 15, [
        [41, 15, 45, 15, 48, 17], [54, 11, 61, 9, 67, 10], [68, 18, 66, 25, 62, 31], [64, 35, 65, 39, 65, 43], [65, 58, 52, 67, 36, 67]])
    static let panda = oval(36, 40, 29, 26)
    static let nose = svg("M31 49L41 49L36 54Z")

    /// 오른쪽 절반(위 가운데 → 아래 가운데)을 받아 왼쪽까지 닫는다.
    private static func symmetric(_ x: CGFloat, _ y: CGFloat, _ right: [[CGFloat]]) -> CGPath {
        let starts = [[x, y]] + right.map { [$0[4], $0[5]] }
        let left = right.indices.reversed().map { i in
            let c = right[i], p = starts[i]
            return [72 - c[2], c[3], 72 - c[0], c[1], 72 - p[0], p[1]]
        }
        return curves(x, y, (right + left).flatMap { $0 })
    }
}

/// 시작점에서 3차 곡선(좌표 6개씩)을 이어 닫은 모양.
private func curves(_ x: CGFloat, _ y: CGFloat, _ n: [CGFloat]) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: x, y: y))
    for i in stride(from: 0, to: n.count, by: 6) {
        path.addCurve(to: CGPoint(x: n[i + 4], y: n[i + 5]), control1: CGPoint(x: n[i], y: n[i + 1]), control2: CGPoint(x: n[i + 2], y: n[i + 3]))
    }
    path.closeSubpath()
    return path
}

private func segmentPath(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: x1, y: y1))
    path.addLine(to: CGPoint(x: x2, y: y2))
    return path
}

private func arcPath(_ x1: CGFloat, _ y1: CGFloat, _ cx: CGFloat, _ cy: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: x1, y: y1))
    path.addQuadCurve(to: CGPoint(x: x2, y: y2), control: CGPoint(x: cx, y: cy))
    return path
}

private func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2), transform: nil)
}

private var parsed: [String: CGPath] = [:]

/// 바뀌지 않는 SVG 경로. 여기서 쓰는 절대 좌표 명령(M L Q C Z)만 읽고, 한 번 읽은 것은 다시 쓴다.
private func svg(_ data: String) -> CGPath {
    if let path = parsed[data] { return path }
    let path = CGMutablePath()
    for command in data.matches(of: /([MLQCZ])([^MLQCZ]*)/) {
        let n = command.2.matches(of: /-?\d*\.?\d+/).map { CGFloat(Double($0.output)!) }
        let p = stride(from: 0, to: n.count, by: 2).map { CGPoint(x: n[$0], y: n[$0 + 1]) }
        switch command.1 {
        case "M": path.move(to: p[0])
        case "L": for q in p { path.addLine(to: q) }
        case "Q": for i in stride(from: 0, to: p.count, by: 2) { path.addQuadCurve(to: p[i + 1], control: p[i]) }
        case "C": for i in stride(from: 0, to: p.count, by: 3) { path.addCurve(to: p[i + 2], control1: p[i], control2: p[i + 1]) }
        default: path.closeSubpath()
        }
    }
    parsed[data] = path
    return path
}

// MARK: - 그리기

/// 한 겹(꺼짐=선, 켜짐=면)을 band 안에만 그린다. 뚫기가 다른 겹이나 뒤의 메뉴 막대를 지우지 않게 따로 그려 합친다.
private func drawLayer(_ id: String, _ pose: Pose, on: Bool, _ ink: NSColor, _ band: CGRect, _ context: CGContext) {
    context.saveGState()
    context.clip(to: band)
    context.beginTransparencyLayer(in: band, auxiliaryInfo: nil)
    context.translateBy(x: 4, y: 4)
    context.translateBy(x: 36, y: 68 + pose.y)
    context.rotate(by: pose.rotation)
    context.scaleBy(x: pose.scaleX, y: pose.scaleY)
    context.translateBy(x: -36, y: -68)
    let scale = mix(0.93, 1, pose.fill) * pose.small
    context.translateBy(x: 36, y: 40)
    context.rotate(by: pose.spin)
    context.scaleBy(x: scale, y: scale)
    context.translateBy(x: -36, y: -40)
    Pen(c: context, on: on, ink: ink.cgColor, pose: pose).draw(id)
    context.endTransparencyLayer()
    context.restoreGState()
}

private struct Pen {
    let c: CGContext
    let on: Bool
    let ink: CGColor
    let pose: Pose

    static let flameColor = CGColor(srgbRed: 1, green: 0x7A / 255, blue: 0x1A / 255, alpha: 1)

    // MARK: 도구

    func isolated(_ body: () -> Void) {
        c.saveGState()
        body()
        c.restoreGState()
    }

    func paint(_ path: CGPath, fills: Bool, _ width: CGFloat, _ color: CGColor) {
        if fills {
            c.setFillColor(color)
            c.addPath(path)
            c.fillPath()
        }
        if width > 0 {
            c.setStrokeColor(color)
            c.setLineWidth(width)
            c.addPath(path)
            c.strokePath()
        }
    }

    func cut(_ path: CGPath, fills: Bool, _ width: CGFloat) {
        c.setBlendMode(.destinationOut)
        paint(path, fills: fills, width, ink)
        c.setBlendMode(.normal)
    }

    func fill(_ path: CGPath, _ width: CGFloat = 0) { paint(path, fills: true, width, ink) }
    func line(_ path: CGPath, _ width: CGFloat) { paint(path, fills: false, width, ink) }
    func cutFill(_ path: CGPath, _ width: CGFloat = 0) { cut(path, fills: true, width) }
    func cutLine(_ path: CGPath, _ width: CGFloat) { cut(path, fills: false, width) }

    func body(_ path: CGPath, _ width: CGFloat = 5) { on ? fill(path) : line(path, width) }
    /// 줄무늬처럼 켜지면 뚫리는 선.
    func mark(_ path: CGPath, _ width: CGFloat) { on ? cutLine(path, width) : line(path, width) }
    func dot(_ path: CGPath, _ width: CGFloat = 2.5) { on ? cutFill(path, width) : fill(path, width) }

    /// 그대로 한 번, 좌우를 뒤집어 한 번 그린다.
    func both(_ body: (_ mirrored: Bool) -> Void) {
        body(false)
        isolated {
            c.translateBy(x: 72, y: 0)
            c.scaleBy(x: -1, y: 1)
            body(true)
        }
    }

    func shifted(_ x: CGFloat, _ y: CGFloat, _ body: () -> Void) {
        isolated {
            c.translateBy(x: x, y: y)
            body()
        }
    }

    func eye(_ center: CGFloat, _ y: CGFloat, _ k: CGFloat, _ mirrored: Bool = false) {
        let x = center + (mirrored ? -pose.look : pose.look)
        let lid = max(pose.lid, mirrored ? pose.wink : 0)
        if !on || lid > 0.8 || pose.flame < 0.15 {
            mark(arcPath(x - 7, y - 1, x, y + 6, x + 7, y - 1), 4.8)
            return
        }
        let q = pose.phase + (mirrored ? 5 : 0)
        let a = sin(q * 2.1) * pose.flicker
        let b = sin(q * 3.3 + 1) * pose.flicker
        let e = sin(q * 2.7 + 2) * pose.flicker
        let flame = curves(0, 8, [
            -6, 8, -9, 4, -9, 0,
            -9, -5, -5 + a, -7, -6 + a * 2.6, -14 - b * 4,
            -1, -12, 2, -8, 2, -4,
            4, -5, 5, -7, 5 + e * 1.8, -9 - e * 3.4,
            8, -6, 9, -3, 9, 0,
            9, 5, 5, 8, 0, 8])
        isolated {
            // 눈꺼풀이 내려온 만큼 불꽃 위쪽을 가린다.
            let top = lid > 0 ? y - 17 * k + 25 * k * lid : y - 34
            c.clip(to: CGRect(x: x - 20, y: top, width: 40, height: 70))
            c.translateBy(x: x, y: y + 8 * k)
            c.scaleBy(x: k * pose.flame, y: k * pose.flame)
            c.translateBy(x: 0, y: -8)
            cutFill(flame, 6 / max(0.7, pose.flame))
            paint(flame, fills: true, 0, Pen.flameColor)
        }
    }

    /// 아래로 뿜는 불.
    func jet(_ x: CGFloat, _ y: CGFloat, _ rotation: CGFloat, _ k: CGFloat) {
        let w = sin(pose.phase * 2.3) * 2
        let v = sin(pose.phase * 3.1 + 1) * 2.4
        let fire = curves(-4, 0, [
            -8, 5, -15, 9, -15, 17,
            -15, 22, -13, 25, -14 + w, 29 + v,
            -9, 28, -7, 26, -6, 23,
            -4, 28, -2, 31, 1 + v * 0.6, 32 - abs(w),
            3, 30, 5, 27, 6, 23,
            8, 26, 10, 27, 14 + w, 28 - v,
            13, 24, 15, 21, 15, 16,
            15, 9, 8, 5, 4, 0])
        isolated {
            c.translateBy(x: x, y: y)
            c.rotate(by: rotation)
            c.scaleBy(x: k, y: k)
            cutFill(fire, 5)
            paint(fire, fills: true, 0, Pen.flameColor)
        }
    }

    func mouth(_ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) {
        let open = pose.mouth
        if open > 0.04 { dot(oval(36, y + ry * open * 0.4, rx * (0.55 + 0.45 * open), ry * open), 1) }
    }

    // MARK: 동물

    func draw(_ id: String) {
        switch id {
        case "dragon": dragon()
        case "rabbit": rabbit()
        case "pomeranian": pomeranian()
        case "turtle": turtle()
        case "cat": cat()
        case "fox": fox()
        case "panda": panda()
        case "frog": frog()
        case "owl": owl()
        case "pig": pig()
        default: tiger()
        }
    }

    func tiger() {
        body(Outline.tiger)
        both { _ in mark(svg("M26 17L29 24"), 4.6) }
        mark(svg("M36 15L36 25"), 4.6)
        if on { both { _ in cutLine(svg("M13 52L19 52"), 4.5) } }
        both { eye(22.5, 39, 0.95, $0) }
        shifted(0, (on ? 1.5 : 0) - 4 * pose.mouth) { dot(Outline.nose) }
        mouth(56, 8.5, 6.5)
    }

    func dragon() {
        let breath = pose.breath
        let scale = 1 - 0.34 * breath
        isolated {
            c.translateBy(x: 36, y: 0)
            c.scaleBy(x: scale, y: scale)
            c.translateBy(x: -36, y: 0)
            body(Outline.dragon)
            if on { cutLine(svg("M36 27L36 35"), 4.5) }
            both { eye(23, 39.5, 0.9, $0) }
            both { _ in mark(segmentPath(29.5, 57 - 3 * pose.mouth, 30.5, 58 - 3 * pose.mouth), 5) }
            mouth(62, 6, 4)
        }
        if breath > 0.03 { jet(36, 69 * scale - 4, 0, breath) }
    }

    func rabbit() {
        func inEar(_ mirrored: Bool, _ draw: () -> Void) {
            let e = mirrored ? pose.rightEar : pose.leftEar
            isolated {
                c.translateBy(x: 49, y: 33)
                c.rotate(by: mix(0.58, 0, e))
                c.scaleBy(x: mix(0.95, 1, clamp(e)), y: mix(0.9, 1, e))
                draw()
            }
        }
        func parts(_ draw: (CGPath) -> Void) {
            draw(Outline.rabbitHead)
            both { inEar($0) { draw(Outline.rabbitEar) } }
        }
        if on {
            parts { fill($0) }
            both { inEar($0) { cutLine(svg("M1.5 -21L-.5 -9"), 4.5) } }
        } else {
            // 귀와 머리가 겹친 곳에 선이 남지 않게, 굵게 칠한 뒤 속을 비운다.
            parts { fill($0, 9.6) }
            parts { cutFill($0) }
        }
        both { eye(23.5, 47.5, 0.85, $0) }
        shifted(0, 8 - 3 * pose.mouth) { dot(Outline.nose) }
        mouth(62.5, 5, 4)
    }

    func turtle() {
        let hidden = 1 - pose.out
        let folded = 1 - pose.leg
        line(segmentPath(11, 59 - 7 * folded, 11, 64 - 7 * folded), 9)
        line(segmentPath(36, 59 - 7 * folded, 36, 64 - 7 * folded), 9)
        shifted(2 * folded, 8 * folded) {
            isolated {
                c.clip(to: CGRect(x: -10, y: -20, width: 100, height: 76.5))
                isolated {
                    c.translateBy(x: 54 - hidden, y: 28 + 17 * hidden)
                    c.scaleBy(x: 1 - 0.2 * hidden, y: 1 - 0.2 * hidden)
                    c.translateBy(x: -54, y: -28)
                    body(Outline.turtleNeck, 5 + hidden)
                    eye(55 + 2 * hidden, 29 + 3 * hidden, 0.95)
                }
                if !on && hidden > 0.4 { line(svg("M40 54L62 54"), 5) }
            }
            cutFill(Outline.shell, on ? 6 : 9)
            body(Outline.shell)
            if on {
                cutLine(svg("M19 36L29 36L33 43L29 49L19 49L15 43Z"), 4)
            } else {
                fill(svg("M20 37L28 37L31 42L28 47L20 47L17 42Z"), 2)
            }
        }
    }

    func cat() {
        body(Outline.cat)
        both { _ in
            isolated {
                c.translateBy(x: 14, y: 54)
                c.rotate(by: pose.twitch)
                c.translateBy(x: -14, y: -54)
                mark(svg(on ? "M9 52L16 53" : "M11 48L18 49"), 4.2)
                mark(svg(on ? "M15 60L21 57" : "M14 56L20 54"), 4.2)
            }
        }
        both { eye(22.5, 38, 0.95, $0) }
        shifted(pose.look, (on ? 2 : -1) - 3 * pose.mouth) { dot(Outline.nose) }
        mouth(57, 6.5, 5)
    }

    func fox() {
        body(Outline.fox)
        if on { both { _ in cutLine(svg("M12 13L15 21"), 4.5) } }
        both { eye(22.5, 38.5, 0.92, $0) }
        shifted(pose.look * 1.2, -3 * pose.mouth) { dot(svg(on ? "M30 56L42 56L36 63Z" : "M29 54L43 54L36 63Z")) }
        mouth(62, 3.5, 3)
    }

    func pomeranian() {
        let y: CGFloat = on ? 49 : 45
        body(Outline.pomeranian)
        both { eye(23.5, 37, 0.88, $0) }
        shifted(0, -2 * pose.mouth) {
            dot(oval(36, y, 4.5, 3.5), 0)
            if pose.mouth < 0.15 { both { _ in mark(arcPath(36, y + 2, 35, y + 7, 29, y + 6), 3.8) } }
        }
        mouth(57, 6, 5)
    }

    func panda() {
        both { _ in fill(oval(12, 15, 10, 10)) }
        cutFill(Outline.panda, on ? 5 : 10)
        body(Outline.panda)
        let shut = pose.lid > 0.8 || pose.flame < 0.15
        both { mirrored in
            if on {
                cutFill(oval(22, 39, 11.5, shut ? 10 : 13))
                if shut { line(svg("M15 38Q22 45 29 38"), 4.2) } else { eye(22, 39.5, 0.92, mirrored) }
            } else {
                fill(oval(23, 40, 10.5, 9.5))
                cutLine(svg("M16 38Q23 44 30 38"), 4.2)
            }
        }
        shifted(0, (on ? 5 : 2) - 3 * pose.mouth) { dot(Outline.nose) }
        mouth(59, 5, 3.5)
    }

    func frog() {
        body(Outline.frog)
        both { eye(19, 22, 0.85, $0) }
        if pose.mouth < 0.12 { mark(svg("M17.5 48Q36 62 54.5 48"), 5) } else { mouth(49, 15, 8) }
        if pose.croak > 0.05 {
            let throat = oval(36, 63, 17 * pose.croak, 9 * pose.croak)
            cutFill(throat, 8 * pose.croak)
            fill(throat)
        }
    }

    func owl() {
        body(Outline.owl)
        if on {
            both { _ in cutLine(svg("M20 58L24 61"), 4.2) }
        } else {
            both { _ in line(svg("M36 32Q29 24 17 23"), 4.5) }
        }
        both { eye(21, on ? 38 : 40, on ? 1 : 0.95, $0) }
        dot(svg(on ? "M31 48L41 48L36 58Z" : "M31 46L41 46L36 56Z"))
        mouth(60, 4, 3.5)
    }

    func pig() {
        let y: CGFloat = on ? 53 : 49
        body(Outline.pig)
        both { eye(21, 35, 0.88, $0) }
        isolated {
            c.translateBy(x: 36 + pose.look * 1.5, y: y)
            c.scaleBy(x: 1 + 0.14 * pose.snort, y: 1 - 0.1 * pose.snort)
            c.translateBy(x: -36, y: -y)
            if on { cutFill(oval(36, y, 11.5, 8)) } else { line(oval(36, y, 11, 7.5), 4.2) }
            both { _ in fill(oval(32, y, 2.4, 3.1)) }
        }
        if pose.breath > 0.05 { both { _ in jet(29, 58, 0.75, 0.5 * pose.breath) } }
    }
}
