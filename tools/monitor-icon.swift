import AppKit

// Draw at each macOS icon size so small Dock and Finder icons stay sharp.
let directory = URL(fileURLWithPath: CommandLine.arguments[1])
for points in [16, 32, 128, 256, 512] {
    for scale in 1...2 {
        let pixels = points * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let context = NSGraphicsContext.current!.cgContext
        let factor = CGFloat(pixels) / 100
        context.scaleBy(x: factor, y: factor)
        let tile = NSBezierPath(roundedRect: NSRect(x: 7, y: 7, width: 86, height: 86), xRadius: 20, yRadius: 20)
        let gradient = NSGradient(starting: NSColor(red: 0.04, green: 0.29, blue: 0.34, alpha: 1),
                                  ending: NSColor(red: 0.05, green: 0.79, blue: 0.65, alpha: 1))!
        gradient.draw(in: tile, angle: 65)
        NSColor.white.setStroke()
        let circle = NSBezierPath(ovalIn: NSRect(x: 21, y: 21, width: 58, height: 58))
        circle.lineWidth = 4
        circle.stroke()
        let pulse = NSBezierPath()
        pulse.move(to: NSPoint(x: 30, y: 49))
        for (x,y) in [(40,49), (46,63), (54,36), (60,49), (70,49)] {
            pulse.line(to: NSPoint(x: x, y: y))
        }
        pulse.lineJoinStyle = .round
        pulse.lineCapStyle = .round
        pulse.lineWidth = 4
        pulse.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(points)x\(points)" + (scale == 2 ? "@2x" : "") + ".png"
        try rep.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent(name))
    }
}
