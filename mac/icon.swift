import AppKit

let icon = NSImage(size: .init(width: 1024, height: 1024))
icon.lockFocus()
let board = NSBezierPath(roundedRect: NSRect(x: 80, y: 80, width: 864, height: 864), xRadius: 196, yRadius: 196)
let dark = NSColor(srgbRed: 0.1, green: 0.02, blue: 0.06, alpha: 1)
let red = NSColor(srgbRed: 0.85, green: 0, blue: 0.18, alpha: 1)
NSGradient(starting: dark, ending: red.blended(withFraction: 0.72, of: dark)!)!.draw(in: board, angle: 90)
let drop = NSBezierPath()
drop.move(to: .init(x: 512, y: 855))
drop.curve(to: .init(x: 512, y: 194), controlPoint1: .init(x: 433, y: 720), controlPoint2: .init(x: -30, y: 224))
drop.curve(to: .init(x: 512, y: 855), controlPoint1: .init(x: 1054, y: 224), controlPoint2: .init(x: 591, y: 720))
NSGradient(colors: [red.blended(withFraction: 0.5, of: dark)!, red, NSColor.systemPink])!.draw(in: drop, angle: 90)
let trace = NSBezierPath()
trace.move(to: .init(x: 200, y: 448))
for (x,y) in [(402,448),(455,531),(525,333),(590,490),(623,448),(824,448)] {
    trace.line(to: .init(x: x, y: y))
}
trace.lineWidth = 32
trace.lineJoinStyle = .round
trace.lineCapStyle = .round
NSColor.white.setStroke()
trace.stroke()
icon.unlockFocus()
for scale in [1,2] {
    for size in [16,32,128,256,512] {
        let n = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        icon.draw(in: .init(x: 0, y: 0, width: n, height: n))
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 1 ? "" : "@2x"
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "build/Pulse.iconset/icon_\(size)x\(size)\(suffix).png"))
    }
}
