// Renders share/update-ios-dev-apps/AppIcon.png (1024x1024): a white gear with an
// "update pending" badge on a gray rounded square.
//   swift tools/render-icon.swift share/update-ios-dev-apps/AppIcon.png

import AppKit
let px = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
  samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)
let bg = NSGradient(starting: NSColor(srgbRed: 0.62, green: 0.62, blue: 0.65, alpha: 1),
                    ending: NSColor(srgbRed: 0.49, green: 0.49, blue: 0.52, alpha: 1))!
func fillBG(_ p: NSBezierPath) { bg.draw(in: p, angle: -90) }

// tile with soft drop shadow
ctx.saveGState()
let sh = NSShadow(); sh.shadowBlurRadius = 22; sh.shadowOffset = NSSize(width: 0, height: -8)
sh.shadowColor = NSColor.black.withAlphaComponent(0.3); sh.set()
NSColor.gray.setFill(); tilePath.fill()
ctx.restoreGState()
fillBG(tilePath)

let c = NSPoint(x: 512, y: 512)
let white = NSColor.white
white.setStroke(); white.setFill()

// rim
let rimR: CGFloat = 250
let rim = NSBezierPath(ovalIn: NSRect(x: c.x - rimR, y: c.y - rimR, width: rimR * 2, height: rimR * 2))
rim.lineWidth = 26; rim.stroke()

let b = NSPoint(x: c.x + 190, y: c.y + 200)
let badgeR: CGFloat = 88, gap: CGFloat = 38

// teeth (skip any the badge gap would cut into slivers)
let teeth = 30
for i in 0..<teeth {
  let a = CGFloat(i) / CGFloat(teeth) * 2 * .pi
  let mid = NSPoint(x: c.x + cos(a) * (rimR + 29), y: c.y + sin(a) * (rimR + 29))
  if hypot(mid.x - b.x, mid.y - b.y) < badgeR + gap + 45 { continue }
  ctx.saveGState()
  ctx.translateBy(x: c.x, y: c.y); ctx.rotate(by: a)
  let t = NSBezierPath(rect: NSRect(x: rimR, y: -11, width: 58, height: 22))
  t.fill()
  ctx.restoreGState()
}

// three spokes (0°, 120°, 240°) and hub
for deg in [0.0, 120.0, 240.0] {
  let a = CGFloat(deg) * .pi / 180
  let s = NSBezierPath()
  s.move(to: c); s.line(to: NSPoint(x: c.x + cos(a) * rimR, y: c.y + sin(a) * rimR))
  s.lineWidth = 22; s.lineCapStyle = .round; s.stroke()
}

// knock out a gap around the badge, then the badge
let knock = NSBezierPath(ovalIn: NSRect(x: b.x - badgeR - gap, y: b.y - badgeR - gap,
                                        width: (badgeR + gap) * 2, height: (badgeR + gap) * 2))
ctx.saveGState(); knock.addClip(); fillBG(tilePath); ctx.restoreGState()
NSBezierPath(ovalIn: NSRect(x: b.x - badgeR, y: b.y - badgeR, width: badgeR * 2, height: badgeR * 2)).fill()

NSGraphicsContext.restoreGraphicsState()
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
