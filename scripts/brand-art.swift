import AppKit

// Render the two README headers and the social sharing image. No remote fonts
// or services are used. Run scripts/brand.sh from a Mac to rebuild the artwork.
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let assets = URL(fileURLWithPath: "docs/assets", isDirectory: true)
let icon = NSImage(contentsOf: assets.appendingPathComponent("icon.png"))!

func tint(_ value: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(value >> 16) / 255, green: CGFloat(value >> 8 & 255) / 255,
            blue: CGFloat(value & 255) / 255, alpha: alpha)
}

func card(_ file: String, zh: Bool = false, social: Bool = false) throws {
    let w: CGFloat = social ? 1200 : 1680
    let h: CGFloat = social ? 630 : 496
    let c = CGContext(data: nil, width: Int(w), height: Int(h), bitsPerComponent: 8, bytesPerRow: 0,
                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
    let mid = CGPoint(x: social ? 973 : 1332, y: social ? h * 0.49 : h * 0.46)
    let size: CGFloat = social ? 0.97 : 1
    func point(_ radius: CGFloat, _ degrees: CGFloat) -> CGPoint {
        let delta = degrees * .pi / 180
        return CGPoint(x: mid.x + size*radius*cos(delta), y: mid.y + size*radius*sin(delta))
    }
    func segment(_ a: CGPoint, _ b: CGPoint, _ color: NSColor, _ thickness: CGFloat = 1) {
        c.setLineWidth(thickness)
        c.setStrokeColor(color.cgColor)
        c.move(to: a)
        c.addLine(to: b)
        c.strokePath()
    }
    func dot(_ p: CGPoint, _ r: CGFloat, _ color: NSColor) {
        c.setFillColor(color.cgColor)
        c.fillEllipse(in: CGRect(x: p.x-r, y: p.y-r, width: r*2, height: r*2))
    }
    func arc(_ p: CGPoint, _ r: CGFloat, _ color: NSColor, _ thickness: CGFloat = 1.25,
             _ start: CGFloat = 0, _ end: CGFloat = 360) {
        c.setLineWidth(thickness)
        c.setStrokeColor(color.cgColor)
        c.addArc(center: p, radius: r, startAngle: start * .pi / 180, endAngle: end * .pi / 180, clockwise: false)
        c.strokePath()
    }
    func glow(_ p: CGPoint, _ radius: CGFloat, _ color: Int, _ alpha: CGFloat) {
        let colors = [tint(color,alpha).cgColor, tint(color,alpha*0.36).cgColor, tint(color,0).cgColor]
        let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
        c.drawRadialGradient(gradient, startCenter: p, startRadius: 0, endCenter: p, endRadius: radius, options: [])
    }
    func text(_ value: String, x: CGFloat, y: CGFloat, font: NSFont, color: NSColor, kern: CGFloat = 0) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .kern: kern]
        let width = (value as NSString).size(withAttributes: attributes).width
        precondition(width + x < mid.x - 114, "Brand text too wide: \(value)")
        (value as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: attributes)
    }
    let coral = 0xFF5E28, ember = 0xF64E19
    c.setFillColor(tint(0xFBF9F6).cgColor)
    c.fill(CGRect(x:0, y:0, width:w, height:h))
    glow(CGPoint(x: -50,y: h+94), 1030, 0xFFF2E1, 0.88)
    glow(point(142,310), 645, 0xFF9586, 0.62)
    glow(mid, 440, 0xFFE1C4, 0.92)
    glow(point(280, 47), 300, 0xFFBC4F, 0.66)

    dot(mid, 278*size, tint(0xFFFCF7, 0.55))
    arc(mid, 280*size, tint(0xFFFFFF, 0.70), 4.5)
    arc(mid, 274*size, tint(0xFFFFFF, 0.44), 3)
    glow(point(212, 119), 254, 0xFFFFFF, 0.70)

    // Variable-density dots and measuring ticks refer to the instrument in the icon.
    for i in -30...25 {
        for j in -18...18 {
            let x = mid.x + CGFloat(i)*21, y = mid.y + CGFloat(j)*21
            let strength = min(1, max(0, (x-mid.x+566) / 354))
            if strength > 0 { dot(CGPoint(x:x, y:y), 1.15, tint(0xBE5F36, 0.23*strength)) }
        }
    }
    for d in stride(from: 0, to: 360, by: 30) {
        segment(mid,point(420,CGFloat(d)),tint(0xA44328,0.16))
    }
    for r in [76,144,210,280,350,420] {
        arc(mid, CGFloat(r)*size, tint(0xB94D21, r <= 210 ? 0.34 : 0.16))
    }
    for i in 0..<180 {
        let d = CGFloat(i*2)
        let major = i%5 == 0
        segment(point(major ? 289 : 295,d),point(300,d),tint(0x973F1E,major ? 0.65 : 0.28),major ? 2 : 1.3)
    }
    for i in 0..<120 {
        let d = CGFloat(i*3)
        segment(point(197,d),point(202,d),tint(0xA34719,0.36),1.25)
    }
    arc(mid,351*size,tint(0xB65F45,0.40),2,152,176)
    arc(mid,211*size,tint(0xB75E41,0.52),2,184,250)
    let angle: CGFloat = 40
    c.saveGState()
    c.move(to: mid)
    c.addArc(center: mid,radius: 280*size,startAngle: -0.94,endAngle: angle * .pi/180,clockwise:false)
    c.closePath()
    c.clip()
    let colors = [tint(0xFF5728,0.88).cgColor,tint(0xFF873D,0.53).cgColor,tint(coral,0).cgColor]
    let beam = CGGradient(colorsSpace:space,colors:colors as CFArray,locations:nil)!
    c.drawLinearGradient(beam,start:mid,end:point(272,angle-90),options:[.drawsBeforeStartLocation])
    c.restoreGState()
    c.setLineCap(.round)
    segment(mid,point(300,angle),tint(ember,0.24),12)
    segment(mid,point(300,angle),tint(0xFF521E),3.6)
    glow(mid,46,0xFFFFFF,0.8)
    dot(mid,13,tint(0xFFFFFF))
    dot(mid,6,tint(coral))
    for (r,d,s) in [(144,139,8),(210,207,10),(280,151,6),(144,4,10),(210,314,7),(280,40,8),(76,250,5),(350,186,5)] {
        if social && d == 186 { continue }
        let p = point(CGFloat(r),CGFloat(d))
        let bright = s >= 8
        let color = bright ? ember : 0xF88421
        glow(p,bright ? 55 : 28,color,bright ? 0.40 : 0.27)
        if bright {
            arc(p,24,tint(color,0.43),1.5)
            arc(p,36,tint(color,0.18),1.5)
        }
        dot(p,CGFloat(s)+3,tint(0xFFFFFF,0.90))
        dot(p,CGFloat(s),tint(color))
    }
    let left: CGFloat = social ? 68 : 94
    let top: CGFloat = social ? 407 : 325
    let iconSize: CGFloat = social ? 90 : 78
    icon.draw(in: CGRect(x:left, y:top, width:iconSize, height:iconSize))
    text(zh ? "AI PRODUCT RADAR" : "OPEN SOURCE  /  macOS", x:left+iconSize+24,
         y:top+iconSize/2-16, font:.monospacedSystemFont(ofSize:24,weight:.medium),
         color:tint(0xA43813),kern:2.7)
    text(zh ? "AI 产品雷达" : "AI Product Radar", x:left-5, y:social ? 282 : 167,
         font:.systemFont(ofSize:social ? 88 : 109,weight:.bold), color:tint(0x252322),kern:zh ? -1.8 : -3.7)
    if social {
        text("Track AI coding and productivity tools.", x:left,y:213,
             font:.systemFont(ofSize:35,weight:.medium),color:tint(0x4B403B),kern: -0.45)
        text("AI 产品雷达   /   全球 AI 编程与办公产品监测台", x:left,y:138,
             font:.systemFont(ofSize:25,weight:.medium),color:tint(0x706059))
    } else {
        text(zh ? "全球 AI 编程与办公产品动态，一处掌握。" : "Track AI coding and productivity tools in one place.",
             x:left, y:95, font:.systemFont(ofSize:zh ? 40 : 37,weight:.medium),color:tint(0x554E49),kern: -0.45)
    }
    let data = NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!
    try data.write(to: assets.appendingPathComponent(file), options:.atomic)
}

try card("banner-en.png")
try card("banner-zh.png", zh:true)
try card("og.png", social:true)
