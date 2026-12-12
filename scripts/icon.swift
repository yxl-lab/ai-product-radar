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

func disk(_ r: CGFloat, _ at: CGPoint = center) -> CGPath {
    CGPath(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: r*2, height: r*2), transform: nil)
}

func render(_ dimension: Int) -> Data {
    let scale = CGFloat(dimension) / 1024
    let c = CGContext(data: nil, width: dimension, height: dimension, bitsPerComponent: 8,
                      bytesPerRow: 0, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: scale, y: scale)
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

    func light(_ path: CGPath, at: CGPoint, tint: Int, radius: CGFloat, opacity: CGFloat) {
        c.saveGState()
        c.addPath(path)
        c.clip()
        let colors = [color(tint, opacity), color(tint, 0)]
        let g = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
        c.drawRadialGradient(g, startCenter: at, startRadius: 0,
                             endCenter: at, endRadius: radius, options: [])
        c.restoreGState()
    }

    func ring(_ radius: CGFloat, _ width: CGFloat, _ paint: CGColor,
              from start: CGFloat, to end: CGFloat) {
        c.setLineWidth(width)
        c.setStrokeColor(paint)
        c.addArc(center: center, radius: radius, startAngle: start * .pi / 180,
                 endAngle: end * .pi / 180, clockwise: false)
        c.strokePath()
    }

    let plate = square(102)
    let face = square(108)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -13*scale), blur: 23*scale, color: color(0x001B16, 0.26))
    fill(plate, color(0x034A41))
    c.restoreGState()
    gradient(plate, [color(0x66DFBB), color(0x078777), color(0x004F49)],
             from: CGPoint(x: 450, y: 925), to: CGPoint(x: 530, y: 115))
    gradient(face, [color(0x14BF98), color(0x04826F), color(0x014742)],
             from: CGPoint(x: 225, y: 910), to: CGPoint(x: 764, y: 128))
    light(face, at: CGPoint(x: 270, y: 990), tint: 0x7BFFD7, radius: 540, opacity: 0.41)
    light(face, at: CGPoint(x: 811, y: 192), tint: 0x00A597, radius: 510, opacity: 0.29)

    if !compact {
        for tick in 0..<60 where tick % 15 != 0 {
            let a = CGFloat(tick * 6)
            let major = tick % 5 == 0
            c.setStrokeColor(color(0xE1FFF5, major ? 0.60 : 0.28))
            c.setLineWidth(major ? 4 : 2.5)
            c.move(to: point(major ? 336 : 342, a))
            c.addLine(to: point(350, a))
            c.strokePath()
        }
    }

    // The translucent scan fans out behind the bright edge.
    let fan = CGMutablePath()
    let ray: CGFloat = 43
    fan.move(to: center)
    fan.addArc(center: center, radius: 298, startAngle: -0.85,
               endAngle: ray * .pi / 180, clockwise: false)
    fan.closeSubpath()
    gradient(fan, [color(0xC2FFF0, 0.62), color(0x75FCE9, 0.24), color(0x21E8CE, 0)],
             from: center, to: point(300, ray - 90))

    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -6 * scale), blur: 12 * scale, color: color(0x013731, 0.28))
    let white = color(0xF5FFFD)
    let mint = color(0xB8FFE5)
    ring(295, compact ? 53 : 36, white, from: 61, to: 218)
    ring(295, compact ? 53 : 36, white, from: 254, to: 383)
    ring(172, compact ? 47 : 31, mint, from: 76, to: 140)
    ring(172, compact ? 47 : 31, mint, from: 205, to: 372)
    fill(disk(compact ? 38 : 32, point(172, 172)), white)
    fill(disk(compact ? 42 : 36, point(295, 236)), mint)
    c.setStrokeColor(white)
    c.setLineWidth(compact ? 50 : 36)
    c.move(to: center)
    c.addLine(to: point(317, ray))
    c.strokePath()
    fill(disk(compact ? 68 : 55), white)
    c.restoreGState()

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
    try render(pixelSize).write(to: output, options: .atomic)
}
