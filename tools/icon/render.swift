// Renders the MacGMR5X app icon layers (1024 x 1024 PNG) for App/AppIcon.icon.
// Run: swift tools/icon/render.swift App/AppIcon.icon/Assets
// Sibling of MacSDS using the same bigjim.tv console.css palette:
// near-black olive #0b0d09, phosphor green #86f08f / #3c9a5a, pale phosphor #d5ffd9,
// amber #ffbf3c / #f2c230.
import AppKit
import CoreGraphics

let size = 1024.0
let center = CGPoint(x: size / 2, y: size / 2)
let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
try! FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ alpha: Double = 1) -> CGColor {
    CGColor(srgbRed: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255, alpha: alpha)
}

func render(_ name: String, _ draw: (CGContext) -> Void) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let context = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    draw(context)
    let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent(name))
    print("wrote", name)
}

let faceRadius = 345.0

// Inner console face: dark CRT gradient, subtle GMRS frequency grid, radiating amber RF arcs,
// and a crisp rugged handheld radio silhouette.
render("radio.png") { c in
    // Clipped CRT circular face
    c.saveGState()
    c.addEllipse(in: CGRect(x: center.x - faceRadius, y: center.y - faceRadius, width: faceRadius * 2, height: faceRadius * 2))
    c.clip()

    let face = CGGradient(
        colorsSpace: nil,
        colors: [color(0x16301c), color(0x0b140c), color(0x060906)] as CFArray,
        locations: [0, 0.72, 1]
    )!
    c.drawRadialGradient(face, startCenter: center, startRadius: 0, endCenter: center, endRadius: faceRadius, options: [])

    // Subtle phosphor grid lines (like a channel analyzer backdrop)
    c.setStrokeColor(color(0x2f7d48, 0.35))
    c.setLineWidth(3)
    for step in stride(from: -240.0, through: 240.0, by: 80.0) {
        c.move(to: CGPoint(x: center.x - faceRadius, y: center.y + step))
        c.addLine(to: CGPoint(x: center.x + faceRadius, y: center.y + step))
        c.move(to: CGPoint(x: center.x + step, y: center.y - faceRadius))
        c.addLine(to: CGPoint(x: center.x + step, y: center.y + faceRadius))
    }
    c.strokePath()

    // Radiating amber RF signal arcs from antenna tip
    let tip = CGPoint(x: center.x - 62, y: center.y + 190)
    for (r, lw, alpha) in [(62.0, 10.0, 0.95), (112.0, 9.0, 0.65), (162.0, 8.0, 0.38)] {
        c.saveGState()
        c.setShadow(offset: .zero, blur: 20, color: color(0xffbf3c, alpha * 0.85))
        c.setStrokeColor(color(0xf2c230, alpha))
        c.setLineWidth(lw)
        c.setLineCap(.round)
        c.addArc(center: tip, radius: r, startAngle: 20 * .pi / 180, endAngle: 155 * .pi / 180, clockwise: false)
        c.strokePath()
        c.restoreGState()
    }

    // Handheld radio body (slightly offset right/down so antenna waves sit centered nicely)
    let bodyRect = CGRect(x: center.x - 115, y: center.y - 235, width: 230, height: 345)

    // Rugged side bumpers / PTT bump
    let pttRect = CGRect(x: bodyRect.minX - 18, y: bodyRect.minY + 170, width: 26, height: 105)
    c.setFillColor(color(0xffbf3c, 0.95))
    c.addPath(CGPath(roundedRect: pttRect, cornerWidth: 10, cornerHeight: 10, transform: nil))
    c.fillPath()

    // Antenna shaft
    let antPath = CGMutablePath()
    antPath.move(to: CGPoint(x: bodyRect.minX + 36, y: bodyRect.maxY - 6))
    antPath.addLine(to: CGPoint(x: bodyRect.minX + 70, y: bodyRect.maxY - 6))
    antPath.addLine(to: CGPoint(x: bodyRect.minX + 60, y: bodyRect.maxY + 112))
    antPath.addLine(to: CGPoint(x: bodyRect.minX + 46, y: bodyRect.maxY + 112))
    antPath.closeSubpath()
    c.setFillColor(color(0x86f08f, 0.92))
    c.addPath(antPath)
    c.fillPath()

    // Channel/volume knob on top right
    let knobRect = CGRect(x: bodyRect.maxX - 78, y: bodyRect.maxY - 6, width: 46, height: 36)
    c.setFillColor(color(0x3c9a5a, 0.95))
    c.addPath(CGPath(roundedRect: knobRect, cornerWidth: 8, cornerHeight: 8, transform: nil))
    c.fillPath()

    // Main chassis with soft phosphor glow
    c.saveGState()
    c.setShadow(offset: .zero, blur: 24, color: color(0x86f08f, 0.35))
    let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: 38, cornerHeight: 38, transform: nil)
    c.setFillColor(color(0x1b3a24, 1.0))
    c.addPath(bodyPath)
    c.fillPath()
    c.setStrokeColor(color(0x86f08f, 0.95))
    c.setLineWidth(10)
    c.addPath(bodyPath)
    c.strokePath()
    c.restoreGState()

    // Lit amber LCD screen
    let screenRect = CGRect(x: bodyRect.minX + 32, y: bodyRect.maxY - 122, width: bodyRect.width - 64, height: 84)
    let screenPath = CGPath(roundedRect: screenRect, cornerWidth: 14, cornerHeight: 14, transform: nil)
    c.saveGState()
    c.setShadow(offset: .zero, blur: 22, color: color(0xffbf3c, 0.85))
    c.setFillColor(color(0xf2c230, 0.95))
    c.addPath(screenPath)
    c.fillPath()
    c.restoreGState()

    // Channel bars inside LCD
    c.setFillColor(color(0x0b0d09, 0.82))
    let barRects = [
        CGRect(x: screenRect.minX + 18, y: screenRect.minY + 18, width: 16, height: 18),
        CGRect(x: screenRect.minX + 42, y: screenRect.minY + 18, width: 16, height: 30),
        CGRect(x: screenRect.minX + 66, y: screenRect.minY + 18, width: 16, height: 42),
        CGRect(x: screenRect.minX + 98, y: screenRect.minY + 34, width: 52, height: 12),
        CGRect(x: screenRect.minX + 98, y: screenRect.minY + 18, width: 36, height: 10),
    ]
    for br in barRects {
        c.addPath(CGPath(roundedRect: br, cornerWidth: 3, cornerHeight: 3, transform: nil))
        c.fillPath()
    }

    // Speaker grille slits
    c.setFillColor(color(0x060906, 0.85))
    for i in 0..<4 {
        let y = bodyRect.minY + 150 + Double(i) * 18
        let r = CGRect(x: bodyRect.minX + 42, y: y, width: bodyRect.width - 84, height: 8)
        c.addPath(CGPath(roundedRect: r, cornerWidth: 4, cornerHeight: 4, transform: nil))
        c.fillPath()
    }

    // Phosphor keypad buttons (3 x 3)
    for row in 0..<3 {
        for col in 0..<3 {
            let bx = bodyRect.minX + 42 + Double(col) * 54
            let by = bodyRect.minY + 42 + Double(row) * 32
            let btn = CGRect(x: bx, y: by, width: 38, height: 20)
            c.setFillColor(color(0xd5ffd9, row == 2 && col == 1 ? 0.95 : 0.72))
            c.addPath(CGPath(roundedRect: btn, cornerWidth: 6, cornerHeight: 6, transform: nil))
            c.fillPath()
        }
    }

    // Glowing antenna tip dot
    c.setShadow(offset: .zero, blur: 18, color: color(0xffbf3c, 0.95))
    c.setFillColor(color(0xffdf80))
    c.fillEllipse(in: CGRect(x: tip.x - 10, y: tip.y - 10, width: 20, height: 20))

    c.restoreGState()
}

// Outer glass bezel ring matching MacSDS, with tick marks every 15 degrees.
render("bezel.png") { c in
    let outer = faceRadius + 58
    let inner = faceRadius + 6
    c.addEllipse(in: CGRect(x: center.x - outer, y: center.y - outer, width: outer * 2, height: outer * 2))
    c.addEllipse(in: CGRect(x: center.x - inner, y: center.y - inner, width: inner * 2, height: inner * 2))
    c.setFillColor(color(0x5b6650))
    c.fillPath(using: .evenOdd)

    c.setBlendMode(.clear)
    for i in 0..<24 {
        let a = Double(i) * 15 * .pi / 180
        let long = i % 3 == 0
        let r0 = inner + 12, r1 = inner + (long ? 40 : 24)
        c.setLineWidth(long ? 9 : 6)
        c.setLineCap(.round)
        c.move(to: CGPoint(x: center.x + cos(a) * r0, y: center.y + sin(a) * r0))
        c.addLine(to: CGPoint(x: center.x + cos(a) * r1, y: center.y + sin(a) * r1))
        c.strokePath()
    }
}
