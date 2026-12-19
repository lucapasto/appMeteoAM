import AppKit
import Foundation

// Generates a crisp macOS .icns icon set (Aeronautica Militare navy + golden sun + soft cloud)
let outputIconset = CommandLine.arguments.dropFirst().first ?? "AppIcon.iconset"
let fm = FileManager.default
try? fm.removeItem(atPath: outputIconset)
try fm.createDirectory(atPath: outputIconset, withIntermediateDirectories: true)

func renderIcon(size: Int) -> Data {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(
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
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let bounds = NSRect(x: 0, y: 0, width: s, height: s)
    let inset = s * 0.08
    let cardRect = bounds.insetBy(dx: inset, dy: inset)
    let radius = cardRect.width * 0.23
    let path = NSBezierPath(roundedRect: cardRect, xRadius: radius, yRadius: radius)

    // Deep AM blue sky gradient
    let gradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.08, green: 0.28, blue: 0.62, alpha: 1.0),
        NSColor(calibratedRed: 0.16, green: 0.50, blue: 0.85, alpha: 1.0),
    ])!
    gradient.draw(in: path, angle: -45)

    // Subtle specular border
    NSColor(calibratedWhite: 1.0, alpha: 0.30).setStroke()
    path.lineWidth = max(1, s * 0.015)
    path.stroke()

    // Golden sun
    let sunSize = cardRect.width * 0.42
    let sunRect = NSRect(
        x: cardRect.midX - sunSize * 0.18,
        y: cardRect.midY - sunSize * 0.05,
        width: sunSize,
        height: sunSize
    )
    let sunGrad = NSGradient(colors: [
        NSColor(calibratedRed: 1.0, green: 0.90, blue: 0.42, alpha: 1.0),
        NSColor(calibratedRed: 0.96, green: 0.66, blue: 0.14, alpha: 1.0),
    ])!
    sunGrad.draw(in: NSBezierPath(ovalIn: sunRect), angle: -90)

    // Soft white cloud foreground
    let cloudPath = NSBezierPath()
    let cw = cardRect.width
    let cx = cardRect.minX + cw * 0.18
    let cy = cardRect.minY + cw * 0.22
    cloudPath.appendOval(in: NSRect(x: cx, y: cy, width: cw * 0.32, height: cw * 0.28))
    cloudPath.appendOval(in: NSRect(x: cx + cw * 0.16, y: cy + cw * 0.06, width: cw * 0.34, height: cw * 0.32))
    cloudPath.appendOval(in: NSRect(x: cx + cw * 0.36, y: cy, width: cw * 0.26, height: cw * 0.24))
    cloudPath.appendRoundedRect(
        NSRect(x: cx + cw * 0.10, y: cy, width: cw * 0.40, height: cw * 0.17),
        xRadius: cw * 0.08,
        yRadius: cw * 0.08
    )

    let shadow = NSShadow()
    shadow.shadowColor = NSColor(calibratedWhite: 0, alpha: 0.22)
    shadow.shadowBlurRadius = s * 0.04
    shadow.shadowOffset = NSSize(width: 0, height: -s * 0.02)
    shadow.set()

    NSColor(calibratedWhite: 0.99, alpha: 0.96).setFill()
    cloudPath.fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let specs: [(Int, String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_512x512@2x.png"),
]

for (px, filename) in specs {
    let data = renderIcon(size: px)
    let url = URL(fileURLWithPath: outputIconset).appendingPathComponent(filename)
    try data.write(to: url)
}
print("Generated iconset at \(outputIconset)")
