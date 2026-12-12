import AppKit

// Draw in a 1024-unit square so the same artwork can be rendered at each
// native icon resolution. Use "swift scripts/icon.swift path/to/icon.png"
// to export a preview, or pass a path ending in .iconset for iconutil.
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let center = CGPoint(x: 512, y: 512)

func color(_ rgb: Int, _ opacity: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: space, components: [CGFloat((rgb >> 16) & 255) / 255,
        CGFloat((rgb >> 8) & 255) / 255, CGFloat(rgb & 255) / 255, opacity])!
}

func square(_ inset: CGFloat) -> CGPath {
    // A continuous curve, with horizontal and vertical tangents where the
    // corners join the straight edges.
    let p = CGMutablePath()
    let h = 512 - inset
    let bend: CGFloat = 0.67 * h
    let straight = h - bend
    p.move(to: CGPoint(x: -straight, y: h))
    for turn in 0..<4 {
        let t = CGAffineTransform(rotationAngle: -CGFloat(turn) * .pi / 2)
        p.addLine(to: CGPoint(x: straight, y: h), transform: t)
        p.addCurve(to: CGPoint(x: h, y: straight),
                   control1: CGPoint(x: straight + bend * 0.765, y: h),
                   control2: CGPoint(x: h, y: straight + bend * 0.765),
                   transform: t)
    }
    p.closeSubpath()
    var position = CGAffineTransform(translationX: 512, y: 512)
    return p.copy(using: &position)!
}

func point(_ radius: CGFloat, _ degrees: CGFloat) -> CGPoint {
    let angle = degrees * .pi / 180
    return CGPoint(x: 512 + radius * cos(angle), y: 512 + radius * sin(angle))
}

func render(_ dimension: Int, fullBleed: Bool = false) -> Data {
    let scale = CGFloat(dimension) / 1024
    let c = CGContext(data: nil, width: dimension, height: dimension, bitsPerComponent: 8,
                      bytesPerRow: 0, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: scale, y: scale)
    if fullBleed {
        let factor: CGFloat = 1.202
        c.translateBy(x: 512 * (1-factor), y: 512 * (1-factor))
        c.scaleBy(x: factor, y: factor)
    }
    c.setLineCap(.round)
    let compact = dimension <= 64

    func fill(_ path: CGPath, _ paint: CGColor) {
        c.addPath(path)
        c.setFillColor(paint)
        c.fillPath()
    }

    func gradient(_ path: CGPath, _ colors: [CGColor], from start: CGPoint, to end: CGPoint) {
        c.saveGState()
        c.addPath(path)
        c.clip()
        let g = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
        c.drawLinearGradient(g, start: start, end: end,
                             options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        c.restoreGState()
    }

    func glow(_ path: CGPath, at anchor: CGPoint, radius: CGFloat, hue: Int, alpha: CGFloat) {
        c.saveGState()
        c.addPath(path)
        c.clip()
        let colors = [color(hue, alpha), color(hue, alpha * 0.48), color(hue, 0)]
        let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
        c.drawRadialGradient(gradient, startCenter: anchor, startRadius: 0, endCenter: anchor,
                             endRadius: radius, options: [])
        c.restoreGState()
    }

    // A continuous apricot-to-coral tile. The thin rim and the highlights on
    // the two foreground shapes disappear gracefully at menu and favicon sizes.
    let plate = square(100)
    let face = square(compact ? 100 : 106)
    if !fullBleed {
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: -12 * scale), blur: 19 * scale,
                    color: color(0x69230C, 0.27))
        fill(plate, color(0xEC512A))
        c.restoreGState()
    }
    gradient(plate, [color(0xFFF1D3),color(0xFFBB82),color(0xFE7043),color(0xFF8E8E)],
             from: point(410, 96), to: point(418, -84))
    gradient(face, [color(0xFFB34E),color(0xFF7725),color(0xFF4D1C),color(0xFB274B)],
             from: CGPoint(x: 330, y: 953), to: CGPoint(x: 705, y: 114))
    glow(face, at: CGPoint(x: 210, y: 956), radius: 483, hue: 0xFFF2A6, alpha: 0.74)
    glow(face, at: CGPoint(x: 824, y: 770), radius: 425, hue: 0xFF5F35, alpha: 0.77)
    glow(face, at: CGPoint(x: 110, y: 187), radius: 495, hue: 0xFFAE19, alpha: 0.59)
    glow(face, at: CGPoint(x: 906, y: 136), radius: 397, hue: 0xFF7782, alpha: 0.66)

    if !compact {
        // Soft edge reflections on the plate, not extra strokes in the mark.
        glow(face, at: CGPoint(x: 478, y: 960), radius: 162, hue: 0xFFF0AF, alpha: 0.36)
        glow(face, at: CGPoint(x: 923, y: 682), radius: 173, hue: 0xFFD9A2, alpha: 0.26)
        glow(face, at: CGPoint(x: 120, y: 337), radius: 170, hue: 0xFFE58D, alpha: 0.26)
        glow(face, at: CGPoint(x: 710, y: 54), radius: 256, hue: 0xFFAB99, alpha: 0.40)
    }

    // The hole between the ends of the orbit points Northeast.
    let curve = CGMutablePath()
    curve.addArc(center: center, radius: 264, startAngle: 77 * .pi / 180, endAngle: 373 * .pi / 180, clockwise: false)
    let orbit = curve.copy(strokingWithWidth: compact ? 92 : 78, lineCap: .round,
                           lineJoin: .round, miterLimit: 2)
    let pointer = CGMutablePath()
    let axis: CGFloat = 45
    pointer.move(to: point(354,axis))
    pointer.addArc(center: center, radius: 79, startAngle: (axis+77) * .pi/180,
                   endAngle: (axis+283) * .pi/180, clockwise: false)
    pointer.closeSubpath()

    for glyph in [orbit, pointer] {
        c.saveGState()
        c.setShadow(offset: CGSize(width: 2*scale, height: -14*scale), blur: 26*scale,
                    color: color(0xA21E0B, 0.26))
        fill(glyph, color(0xFFFFFF, compact ? 1 : 0.55))
        c.restoreGState()
        if !compact {
            gradient(glyph, [color(0xFFFFFF), color(0xFFFFFF, 0.92), color(0xFFFAEE, 0.97),
                             color(0xFFECD7,0.45), color(0xFFF6DD,0.92)],
                     from: point(285, 106), to: point(329, -69))
            c.saveGState()
            c.addPath(glyph)
            c.clip()
            c.addPath(glyph)
            c.setLineWidth(7)
            c.setStrokeColor(color(0xFFFFFF, 0.80))
            c.strokePath()
            c.restoreGState()
        }
    }

    return NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
}

let args = CommandLine.arguments
let size = args.count == 3 ? Int(args[2]) : 1024
guard (2...3).contains(args.count), let pixelSize = size, (16...1024).contains(pixelSize) else {
    fputs("Usage: swift scripts/icon.swift output.iconset|output.png [pixels]\n", stderr)
    exit(2)
}
let output = URL(fileURLWithPath: CommandLine.arguments[1])
if output.pathExtension == "iconset" {
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    for size in [16, 32, 128, 256, 512] {
        for density in [1, 2] {
            let suffix = density == 2 ? "@2x" : ""
            let file = output.appendingPathComponent("icon_\(size)x\(size)\(suffix).png")
            try render(size * density).write(to: file, options: .atomic)
        }
    }
} else {
    try render(pixelSize, fullBleed: true).write(to: output, options: .atomic)
}
