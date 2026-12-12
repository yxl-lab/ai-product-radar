import AppKit

enum RadarBrand {
  static let site = "https://yxl-lab.github.io/ai-product-radar/"
  static let github = "https://github.com/yxl-lab/ai-product-radar"

  static func localDate() -> String {
    let format = DateFormatter()
    format.locale = Locale(identifier: "en_US_POSIX")
    format.dateFormat = "yyyy-MM-dd"
    return format.string(from: Date())
  }

  /// Monochrome template for the macOS menu bar. Draw at the requested
  /// backing scale so the orbital gaps stay open on non-Retina monitors.
  static func menuIcon() -> NSImage {
    let image = NSImage(size: NSSize(width: 19, height: 19), flipped: false) { frame in
      let center = NSPoint(x: frame.midX, y: frame.midY)
      NSColor.black.set()
      let arc = NSBezierPath()
      arc.appendArc(withCenter: center, radius: 7.4, startAngle: 77, endAngle: 373)
      arc.lineWidth = 2.1
      arc.lineCapStyle = .round
      arc.stroke()
      let pointer = NSBezierPath()
      pointer.move(to: NSPoint(x: 16.6, y: 16.6))
      pointer.appendArc(withCenter: center, radius: 2.15, startAngle: 122, endAngle: 328)
      pointer.close()
      pointer.fill()
      return true
    }
    image.isTemplate = true
    return image
  }
}
