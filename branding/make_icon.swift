// Party Deck icon: the app's own painted sky, hill, and cream sticker with the
// name in Fredoka. Same brushstroke algorithm as PaintedSky so the icon and
// the app are recognisably one thing.
import AppKit
import CoreText

let fontURL = URL(fileURLWithPath: CommandLine.arguments[1])
CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, nil)
let out = CommandLine.arguments[2]
let S: CGFloat = 1024

struct Rng { var s: UInt64; init(_ seed: UInt64) { s = seed &* 0x9E3779B97F4A7C15 }
    mutating func next() -> CGFloat { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return CGFloat(s % 10_000) / 10_000 } }

let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(red: r, green: g, blue: b, alpha: a) }

// Sky gradient (CG y is up: top of image is y=S).
let stops: [(CGFloat, CGColor)] = [(1.0, rgb(0.27, 0.40, 0.68)), (0.55, rgb(0.42, 0.56, 0.80)), (0.30, rgb(0.66, 0.76, 0.90)), (0.20, rgb(0.93, 0.86, 0.78))]
let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: stops.map { $0.1 } as CFArray, locations: stops.map { 1 - $0.0 })!
ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: S), end: CGPoint(x: 0, y: 0), options: [.drawsAfterEndLocation, .drawsBeforeStartLocation])

// Brushstrokes swirling around a point up-right.
var rng = Rng(7)
let cx = S * 0.72, cy = S * 0.72
ctx.setLineCap(.round)
for _ in 0..<520 {
    let x = rng.next() * S, y = S * 0.22 + rng.next() * S * 0.78
    let dx = x - cx, dy = y - cy
    let r = max(30, (dx*dx + dy*dy).squareRoot())
    let a0 = atan2(dy, dx), sweep = 0.06 + rng.next() * 0.16
    let t = 1 - (y - S * 0.22) / (S * 0.78)
    let light = 0.25 + t * 0.55 + rng.next() * 0.25
    let dark = rng.next() < 0.45
    let col = dark ? rgb(0.30 + 0.10 * light, 0.42 + 0.12 * light, 0.72 + 0.10 * light, 0.22 + rng.next() * 0.16)
                   : rgb(0.66 + 0.20 * light, 0.74 + 0.16 * light, 0.90 + 0.08 * light, 0.22 + rng.next() * 0.16)
    ctx.setStrokeColor(col); ctx.setLineWidth(5 + rng.next() * 11)
    ctx.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: a0, endAngle: a0 + sweep, clockwise: false)
    ctx.strokePath()
}

// Sea and hill.
ctx.setFillColor(rgb(0.22, 0.40, 0.66)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S * 0.20))
let hill = CGMutablePath()
hill.move(to: CGPoint(x: 0, y: 0)); hill.addLine(to: CGPoint(x: 0, y: S * 0.10))
hill.addQuadCurve(to: CGPoint(x: S, y: S * 0.24), control: CGPoint(x: S * 0.55, y: S * 0.12))
hill.addLine(to: CGPoint(x: S, y: 0)); hill.closeSubpath()
ctx.addPath(hill); ctx.setFillColor(rgb(0.30, 0.49, 0.27)); ctx.fillPath()

// Sticker, tilted.
ctx.saveGState()
ctx.translateBy(x: S / 2, y: S * 0.60); ctx.rotate(by: -4 * .pi / 180)
let sw: CGFloat = 720, sh: CGFloat = 470
let sticker = CGPath(roundedRect: CGRect(x: -sw / 2, y: -sh / 2, width: sw, height: sh), cornerWidth: 64, cornerHeight: 64, transform: nil)
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: rgb(0, 0, 0, 0.25))
ctx.addPath(sticker); ctx.setFillColor(rgb(0.97, 0.94, 0.87)); ctx.fillPath()
ctx.setShadow(offset: .zero, blur: 0, color: nil)
ctx.addPath(sticker); ctx.setStrokeColor(rgb(0.18, 0.33, 0.72, 0.6)); ctx.setLineWidth(8); ctx.strokePath()

// Lettering.
let font = NSFont(name: "Fredoka-Bold", size: 190) ?? NSFont(descriptor: NSFontDescriptor(name: "Fredoka", size: 190)
    .addingAttributes([.variation: [2003265652: 700]]), size: 190) ?? NSFont.boldSystemFont(ofSize: 190)
let ink = NSColor(red: 0.18, green: 0.33, blue: 0.72, alpha: 1)
let para = NSMutableParagraphStyle(); para.alignment = .center
let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink, .paragraphStyle: para]
let ns = NSGraphicsContext(cgContext: ctx, flipped: false)
NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = ns
("PARTY" as NSString).draw(in: NSRect(x: -sw / 2, y: 10, width: sw, height: 210), withAttributes: attrs)
("DECK" as NSString).draw(in: NSRect(x: -sw / 2 + 40, y: -190, width: sw, height: 210), withAttributes: attrs)
NSGraphicsContext.restoreGraphicsState()
ctx.restoreGState()

try! NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("font used:", font.fontName)
