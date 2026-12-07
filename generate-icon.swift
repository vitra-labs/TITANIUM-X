import AppKit

let size = 1024
let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size,
    pixelsHigh: size,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
NSGraphicsContext.current?.imageInterpolation = .high
let canvas = NSRect(x: 0, y: 0, width: size, height: size)

let background = NSBezierPath(roundedRect: canvas.insetBy(dx: 4, dy: 4), xRadius: 222, yRadius: 222)
NSGradient(colors: [
    NSColor(calibratedRed: 0.035, green: 0.075, blue: 0.19, alpha: 1),
    NSColor(calibratedRed: 0.055, green: 0.18, blue: 0.37, alpha: 1),
    NSColor(calibratedRed: 0.08, green: 0.31, blue: 0.48, alpha: 1)
])!.draw(in: background, angle: -45)

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current?.compositingOperation = .screen
NSColor(calibratedRed: 0.12, green: 0.66, blue: 0.94, alpha: 0.24).setFill()
NSBezierPath(ovalIn: NSRect(x: 320, y: 650, width: 560, height: 330)).fill()
NSGraphicsContext.restoreGraphicsState()

if let arrows = NSImage(systemSymbolName: "arrow.triangle.2.circlepath", accessibilityDescription: nil)?
    .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 720, weight: .regular)) {
    arrows.draw(
        in: NSRect(x: 152, y: 152, width: 720, height: 720),
        from: .zero,
        operation: .sourceOver,
        fraction: 0.38
    )
}

let phoneFrame = NSRect(x: 340, y: 172, width: 344, height: 680)
let phone = NSBezierPath(roundedRect: phoneFrame, xRadius: 62, yRadius: 62)
phone.addClip()
NSGradient(colors: [
    NSColor(calibratedRed: 0.88, green: 0.95, blue: 1, alpha: 1),
    NSColor(calibratedRed: 0.43, green: 0.62, blue: 0.78, alpha: 1),
    NSColor(calibratedRed: 0.89, green: 0.96, blue: 1, alpha: 1)
])!.draw(in: phoneFrame, angle: 12)
NSBezierPath(roundedRect: phoneFrame.insetBy(dx: 9, dy: 9), xRadius: 55, yRadius: 55).fill()
NSBezierPath(roundedRect: NSRect(x: 358, y: 192, width: 308, height: 640), xRadius: 47, yRadius: 47).fill()

let screen = NSRect(x: 366, y: 200, width: 292, height: 624)
NSGradient(colors: [
    NSColor(calibratedRed: 0.035, green: 0.12, blue: 0.27, alpha: 1),
    NSColor(calibratedRed: 0.04, green: 0.24, blue: 0.40, alpha: 1),
    NSColor(calibratedRed: 0.07, green: 0.11, blue: 0.25, alpha: 1)
])!.draw(in: NSBezierPath(roundedRect: screen, xRadius: 40, yRadius: 40), angle: 90)

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current?.compositingOperation = .screen
NSColor(calibratedRed: 0.10, green: 0.73, blue: 0.98, alpha: 0.25).setFill()
NSBezierPath(ovalIn: NSRect(x: 395, y: 478, width: 250, height: 205)).fill()
NSGraphicsContext.restoreGraphicsState()

let island = NSBezierPath(roundedRect: NSRect(x: 455, y: 774, width: 116, height: 25), xRadius: 13, yRadius: 13)
NSColor(calibratedRed: 0.008, green: 0.025, blue: 0.055, alpha: 1).setFill()
island.fill()
NSColor(calibratedRed: 0.25, green: 0.76, blue: 0.98, alpha: 0.9).setFill()
NSBezierPath(ovalIn: NSRect(x: 552, y: 783, width: 8, height: 8)).fill()

let updateMark = NSBezierPath()
updateMark.lineCapStyle = .round
updateMark.lineJoinStyle = .round
updateMark.lineWidth = 19
updateMark.move(to: NSPoint(x: 418, y: 481))
updateMark.curve(to: NSPoint(x: 598, y: 481), controlPoint1: NSPoint(x: 445, y: 574), controlPoint2: NSPoint(x: 571, y: 574))
NSColor(calibratedRed: 0.30, green: 0.88, blue: 1, alpha: 0.92).setStroke()
updateMark.stroke()
let arrowHead = NSBezierPath()
arrowHead.move(to: NSPoint(x: 600, y: 481))
arrowHead.line(to: NSPoint(x: 561, y: 506))
arrowHead.line(to: NSPoint(x: 566, y: 461))
arrowHead.close()
NSColor(calibratedRed: 0.30, green: 0.88, blue: 1, alpha: 0.92).setFill()
arrowHead.fill()

let chip = NSBezierPath(roundedRect: NSRect(x: 570, y: 282, width: 54, height: 54), xRadius: 14, yRadius: 14)
NSColor(calibratedRed: 0.27, green: 0.82, blue: 1, alpha: 0.95).setFill()
chip.fill()
let chipCore = NSBezierPath(roundedRect: NSRect(x: 585, y: 297, width: 24, height: 24), xRadius: 6, yRadius: 6)
NSColor(calibratedRed: 0.055, green: 0.18, blue: 0.34, alpha: 1).setFill()
chipCore.fill()

NSGraphicsContext.restoreGraphicsState()

let border = NSBezierPath(roundedRect: canvas.insetBy(dx: 8, dy: 8), xRadius: 218, yRadius: 218)
border.lineWidth = 3
NSColor.white.withAlphaComponent(0.20).setStroke()
border.stroke()

let png = bitmap.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
