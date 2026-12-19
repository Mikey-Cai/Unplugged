// Renders the two Dock states (and the app icon) from SF Symbols, so the repo ships no third-party artwork.
// Usage: swift scripts/make-icons.swift <output-dir>
//   -> State_bt.png, State_wired.png (512 px) and AppIcon.iconset/ (run `iconutil -c icns` on it)
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/icons")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func render(px: Int, bluetooth: Bool) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let k = CGFloat(px) / 1024
    let t = NSAffineTransform(); t.scale(by: k); t.concat()
    let glow = bluetooth ? NSColor(srgbRed: 0.35, green: 0.62, blue: 1, alpha: 1)
                         : NSColor(srgbRed: 1, green: 0.66, blue: 0.28, alpha: 1)

    // Plate (macOS icon grid: 824 pt rounded square centered in 1024)
    let plate = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    let sh = NSShadow(); sh.shadowColor = NSColor.black.withAlphaComponent(0.35); sh.shadowBlurRadius = 24 * k
    sh.shadowOffset = NSSize(width: 0, height: -10 * k); sh.set()
    NSColor.black.setFill(); plate.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(colors: [NSColor(srgbRed: 0.05, green: 0.06, blue: 0.09, alpha: 1),
                        NSColor(srgbRed: 0.16, green: 0.18, blue: 0.24, alpha: 1)])!.draw(in: plate, angle: 90)
    NSGraphicsContext.saveGraphicsState(); plate.addClip()
    NSGradient(colors: [glow.withAlphaComponent(0.45), glow.withAlphaComponent(0)])!
        .draw(fromCenter: NSPoint(x: 512, y: 470), radius: 0, toCenter: NSPoint(x: 512, y: 470), radius: 430, options: [])
    NSGraphicsContext.restoreGraphicsState()

    func symbol(_ name: String, size: CGFloat, in rect: NSRect, color: NSColor) {
        let cfg = NSImage.SymbolConfiguration(pointSize: size, weight: .semibold)
            .applying(.init(paletteColors: [color]))
        guard let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) else { return }
        let s = img.size, scale = min(rect.width / s.width, rect.height / s.height)
        let r = NSRect(x: rect.midX - s.width * scale / 2, y: rect.midY - s.height * scale / 2,
                       width: s.width * scale, height: s.height * scale)
        img.draw(in: r)
    }
    symbol("hifispeaker.2.fill", size: 400, in: NSRect(x: 230, y: 220, width: 520, height: 520), color: .white)

    // State badge, top-right
    let badge = NSBezierPath(ovalIn: NSRect(x: 640, y: 640, width: 230, height: 230))
    glow.setFill(); badge.fill()
    NSColor.white.withAlphaComponent(0.9).setStroke(); badge.lineWidth = 10; badge.stroke()
    symbol(bluetooth ? "dot.radiowaves.left.and.right" : "cable.connector",
           size: 120, in: NSRect(x: 685, y: 685, width: 140, height: 140), color: .white)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

try render(px: 512, bluetooth: true).write(to: out.appendingPathComponent("State_bt.png"))
try render(px: 512, bluetooth: false).write(to: out.appendingPathComponent("State_wired.png"))
let iconset = out.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for (pt, scales) in [(16, [1, 2]), (32, [1, 2]), (128, [1, 2]), (256, [1, 2]), (512, [1, 2])] {
    for s in scales {
        let name = s == 1 ? "icon_\(pt)x\(pt).png" : "icon_\(pt)x\(pt)@2x.png"
        try render(px: pt * s, bluetooth: true).write(to: iconset.appendingPathComponent(name))
    }
}
print("icons written to \(out.path)")
