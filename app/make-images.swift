// 앱 아이콘(icon.iconset)과 README 그림(animals.gif)을 만든다. build.sh images가 실행한다.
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
                    let image = Animal.all[0].frame(.awake(energy: 1), at: 0, dark: true, size: side * 0.6)
                    let inset = (side - image.size.width) / 2
                    image.draw(in: NSRect(x: inset, y: inset, width: image.size.width, height: image.size.height))
                }
            }
        }
        writeGIF(night)
    }

    /// 켜기, 켜져 있는 동안, 배터리로 졸기, 끄기를 이어서 보여 준다.
    static func writeGIF(_ background: NSColor) {
        let cell = 88, face: CGFloat = 60, fps = 12.0
        let width = cell * 6, height = cell * 2
        let scenes: [(Motion, Double)] = [(.turningOn, 2.8), (.awake(energy: 1), 5.4), (.awake(energy: 0.2), 5.4), (.turningOff, 5)]
        let count = Int(scenes.reduce(0) { $0 + $1.1 } * fps)
        let gif = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "animals.gif") as CFURL, "com.compuserve.gif" as CFString, count, nil)!
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for index in 0..<count {
            var time = Double(index) / fps, scene = 0
            while time >= scenes[scene].1 { time -= scenes[scene].1; scene += 1 }
            let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
                                          samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                          bytesPerRow: 0, bitsPerPixel: 0)!
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
            background.setFill()
            NSRect(x: 0, y: 0, width: width, height: height).fill()
            for (place, animal) in Animal.all.enumerated() {
                let image = animal.frame(scenes[scene].0, at: time, dark: true, size: face)
                let inset = (CGFloat(cell) - image.size.width) / 2
                // 윗줄 6마리, 아랫줄 5마리를 가운데로 맞춘다.
                let x = CGFloat(place % 6 * cell) + (place < 6 ? 0 : CGFloat(cell) / 2) + inset
                image.draw(in: NSRect(x: x, y: CGFloat(place < 6 ? cell : 0) + inset, width: image.size.width, height: image.size.height))
            }
            NSGraphicsContext.current?.flushGraphics()
            CGImageDestinationAddImage(gif, bitmap.cgImage!, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: 1 / fps]] as CFDictionary)
        }
        CGImageDestinationFinalize(gif)
    }
}
