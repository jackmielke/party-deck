import AVFoundation
import SwiftUI
import UIKit

/// The look: a painted evening sky, a cream sticker with chunky hand-cut
/// letters, a green hill at the bottom. Warm and a little scrappy, like a
/// zine cover, not a dashboard. Fredoka carries the lettering (SIL OFL, in
/// Fonts/); it is a variable font so weights come from the wght axis.
enum Theme {
    // Sky, from zenith to horizon.
    static let skyDeep   = Color(red: 0.27, green: 0.40, blue: 0.68)
    static let sky       = Color(red: 0.42, green: 0.56, blue: 0.80)
    static let skyLight  = Color(red: 0.66, green: 0.76, blue: 0.90)
    static let horizon   = Color(red: 0.93, green: 0.86, blue: 0.78)
    static let sea       = Color(red: 0.22, green: 0.40, blue: 0.66)
    static let hill      = Color(red: 0.26, green: 0.44, blue: 0.24)
    static let hillLight = Color(red: 0.36, green: 0.56, blue: 0.30)

    // Sticker + ink.
    static let cream     = Color(red: 0.97, green: 0.94, blue: 0.87)
    static let ink       = Color(red: 0.18, green: 0.33, blue: 0.72)
    static let inkDeep   = Color(red: 0.12, green: 0.22, blue: 0.52)
    static let go        = Color(red: 0.24, green: 0.62, blue: 0.36)
    static let hot       = Color(red: 0.90, green: 0.36, blue: 0.30)

    static func display(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        Font.custom("Fredoka", size: size).weight(weight)
    }
    static func body(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        Font.custom("Fredoka", size: size).weight(weight)
    }
}

/// Painted sky: hundreds of short curved brushstrokes in nearby blues over a
/// vertical gradient, swirling around a point up and to the right like the
/// reference. Drawn once into a layer; seeded so it is the same sky every
/// launch rather than a new one per redraw.
struct PaintedSky: View {
    var horizonAt: CGFloat = 0.78   // fraction of height where sea begins
    var showGround = true

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                LinearGradient(stops: [
                    .init(color: Theme.skyDeep, location: 0),
                    .init(color: Theme.sky, location: 0.45),
                    .init(color: Theme.skyLight, location: 0.72),
                    .init(color: Theme.horizon, location: horizonAt),
                ], startPoint: .top, endPoint: .bottom)

                Canvas { ctx, size in
                    var rng = SeededRandom(seed: 7)
                    let cx = size.width * 0.72, cy = size.height * 0.28
                    for _ in 0..<300 {
                        let x = CGFloat(rng.next()) * size.width
                        let y = CGFloat(rng.next()) * size.height * horizonAt
                        // Strokes follow arcs around the swirl centre.
                        let dx = x - cx, dy = y - cy
                        let r = max(30, (dx*dx + dy*dy).squareRoot())
                        let a0 = atan2(dy, dx)
                        let sweep = CGFloat(0.06 + rng.next() * 0.16)
                        var p = Path()
                        p.addArc(center: CGPoint(x: cx, y: cy), radius: r,
                                 startAngle: .radians(a0), endAngle: .radians(a0 + sweep), clockwise: false)
                        let t = y / (size.height * horizonAt)   // 0 top, 1 horizon
                        let light = 0.25 + t * 0.55 + CGFloat(rng.next()) * 0.25
                        // Brush colour sits between the gradient's own blues and a
                        // paler tint, so strokes read as paint on paint rather
                        // than light on dark.
                        let dark = rng.next() < 0.45
                        let col = dark
                            ? Color(red: 0.30 + 0.10 * light, green: 0.42 + 0.12 * light, blue: 0.72 + 0.10 * light)
                            : Color(red: 0.66 + 0.20 * light, green: 0.74 + 0.16 * light, blue: 0.90 + 0.08 * light)
                        ctx.stroke(p, with: .color(col.opacity(0.22 + CGFloat(rng.next()) * 0.16)),
                                   style: StrokeStyle(lineWidth: 2.5 + CGFloat(rng.next()) * 5, lineCap: .round))
                    }
                }

                if showGround {
                    // Sea, then a hill that rises to the right.
                    Rectangle().fill(Theme.sea)
                        .frame(height: h * (1 - horizonAt))
                        .frame(maxHeight: .infinity, alignment: .bottom)
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: h))
                        p.addLine(to: CGPoint(x: 0, y: h * 0.93))
                        p.addQuadCurve(to: CGPoint(x: w, y: h * 0.80), control: CGPoint(x: w * 0.55, y: h * 0.90))
                        p.addLine(to: CGPoint(x: w, y: h))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [Theme.hillLight, Theme.hill], startPoint: .top, endPoint: .bottom))
                }
            }
            .drawingGroup()
        }
        .ignoresSafeArea()
    }
}

/// The cream sticker with a blue edge that the reference letters sit on.
struct Sticker<Content: View>: View {
    var tilt: Double = -2
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.horizontal, padding + 6)
            .padding(.vertical, padding)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Theme.cream)
                    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Theme.ink.opacity(0.55), lineWidth: 2.5))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 6)
            )
            .rotationEffect(.degrees(tilt))
    }
}

/// A translucent cream panel for lists and cards on top of the sky.
struct Panel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Theme.cream.opacity(0.92), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.ink.opacity(0.25), lineWidth: 1.5))
    }
}
extension View { func panel() -> some View { modifier(Panel()) } }

/// Deterministic random so the painted sky is the same sky every time.
struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 }
    mutating func next() -> Double {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return Double(state % 10_000) / 10_000
    }
}

/// Feedback the whole room hears. System sounds, no bundled audio, no
/// permissions - just enough to make a correct guess feel like a point.
enum Sound {
    static func tick()    { AudioServicesPlaySystemSound(1104) }
    static func go()      { AudioServicesPlaySystemSound(1113); Haptics.heavy() }
    static func correct() { AudioServicesPlaySystemSound(1054); Haptics.success() }
    static func pass()    { AudioServicesPlaySystemSound(1053); Haptics.light() }
    static func end()     { AudioServicesPlaySystemSound(1025); Haptics.heavy() }
}

enum Haptics {
    static func light()   { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func heavy()   { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}
