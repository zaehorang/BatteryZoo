// 앱 아이콘(icon.iconset)과 README 그림(animals.png)을 만든다. build.sh images가 실행한다.
import AppKit

func png(_ width: Int, _ height: Int, _ name: String, _ draw: () -> Void) {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
                                  samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                  bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    draw()
    NSGraphicsContext.current?.flushGraphics()
    try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: name))
}

@main enum Images {
    static func main() {
        let night = NSColor(srgbRed: 0.11, green: 0.12, blue: 0.2, alpha: 1)
        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let side = CGFloat(size * scale)
                png(size * scale, size * scale, "icon.iconset/icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png") {
                    let box = NSRect(x: 0, y: 0, width: side, height: side).insetBy(dx: side * 0.098, dy: side * 0.098)
                    night.setFill()
                    NSBezierPath(roundedRect: box, xRadius: side * 0.18, yRadius: side * 0.18).fill()
                    let face = side * 0.6
                    Animal.all[0].blazing(dark: true, size: face)
                        .draw(in: NSRect(x: (side - face) / 2, y: (side - face) / 2, width: face, height: face))
                }
            }
        }
        let cell: CGFloat = 120, face: CGFloat = 72
        png(Int(cell) * Animal.all.count, Int(cell) * 2, "animals.png") {
            night.setFill()
            NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: cell * CGFloat(Animal.all.count), height: cell * 2),
                         xRadius: 24, yRadius: 24).fill()
            for (index, animal) in Animal.all.enumerated() {
                let x = cell * CGFloat(index) + (cell - face) / 2
                animal.blazing(dark: true, size: face).draw(in: NSRect(x: x, y: cell + 20, width: face, height: face))
                let sleeping = animal.sleeping(size: face)
                let white = NSImage(size: sleeping.size, flipped: false) { rect in
                    sleeping.draw(in: rect)
                    NSColor.white.set()
                    rect.fill(using: .sourceAtop)
                    return true
                }
                white.draw(in: NSRect(x: x, y: 24, width: face, height: face))
            }
        }
    }
}
