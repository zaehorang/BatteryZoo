// 메뉴 막대용 동물 그림. animals.txt의 72x72 좌표(y는 아래 방향) 그리기 명령을 읽어 18pt로 그린다.
// "@id 이름 off|on" 다음 줄부터 "<방식><F|S><굵기> <경로>"가 그리는 순서대로 온다.
// 방식: f 전경색, c 그때까지 그린 것을 뚫기, o 주황 불꽃. F 채움(굵기가 있으면 선도), S 선만.
import AppKit

struct Animal {
    let id: String
    let name: String
    var off: [Shape] = []
    var on: [Shape] = []

    struct Shape {
        let mode: Character
        let fills: Bool
        let width: CGFloat
        let path: CGPath
    }

    static let all = load()

    /// 꺼짐: 눈 감은 그림. template이라 색은 메뉴 막대가 정한다.
    func sleeping(size: CGFloat = 18) -> NSImage {
        let image = draw(off, .black, size)
        image.isTemplate = true
        return image
    }

    /// 켜짐: 눈에 불꽃이 있는 그림. 주황색 때문에 template이 될 수 없어 바탕에 맞는 전경색을 직접 고른다.
    func blazing(dark: Bool, size: CGFloat = 18) -> NSImage {
        draw(on, dark ? .white : .black, size)
    }

    private func draw(_ shapes: [Shape], _ foreground: NSColor, _ size: CGFloat) -> NSImage {
        NSImage(size: NSSize(width: size, height: size), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.scaleBy(x: size / 72, y: size / 72)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            // 뚫는 부분이 뒤의 메뉴 막대까지 지우지 않게 따로 그려 합친다.
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            for shape in shapes {
                let flame = CGColor(srgbRed: 1, green: 0x7A / 255, blue: 0x1A / 255, alpha: 1)
                let color = shape.mode == "o" ? flame : foreground.cgColor
                context.setBlendMode(shape.mode == "c" ? .destinationOut : .normal)
                context.setFillColor(color)
                context.setStrokeColor(color)
                context.setLineWidth(shape.width)
                if shape.fills {
                    context.addPath(shape.path)
                    context.fillPath()
                }
                if shape.width > 0 {
                    context.addPath(shape.path)
                    context.strokePath()
                }
            }
            context.endTransparencyLayer()
            return true
        }
    }

    private static func load() -> [Animal] {
        let text = try! String(contentsOf: Bundle.main.url(forResource: "animals", withExtension: "txt")!, encoding: .utf8)
        var animals: [Animal] = []
        var on = false
        for line in text.split(separator: "\n") {
            let fields = line.split(separator: " ", maxSplits: 1)
            if line.hasPrefix("@") {
                let words = line.dropFirst().split(separator: " ").map(String.init)
                on = words[2] == "on"
                if animals.last?.id != words[0] { animals.append(Animal(id: words[0], name: words[1])) }
            } else {
                let command = Array(fields[0])
                let shape = Shape(mode: command[0], fills: command[1] == "F",
                                  width: CGFloat(Double(String(command[2...]))!), path: path(String(fields[1])))
                if on { animals[animals.count - 1].on.append(shape) } else { animals[animals.count - 1].off.append(shape) }
            }
        }
        return animals
    }

    /// SVG 경로 중 여기서 쓰는 절대 좌표 명령(M L Q C Z)만 읽는다.
    private static func path(_ data: String) -> CGPath {
        let result = CGMutablePath()
        for command in data.matches(of: /[MLQCZ][^MLQCZ]*/).map(\.output) {
            let n = command.dropFirst().split(separator: " ").map { CGFloat(Double($0)!) }
            let p = stride(from: 0, to: n.count, by: 2).map { CGPoint(x: n[$0], y: n[$0 + 1]) }
            switch command.first {
            case "M": result.move(to: p[0])
            case "L": result.addLine(to: p[0])
            case "Q": result.addQuadCurve(to: p[1], control: p[0])
            case "C": result.addCurve(to: p[2], control1: p[0], control2: p[1])
            default: result.closeSubpath()
            }
        }
        return result
    }
}
