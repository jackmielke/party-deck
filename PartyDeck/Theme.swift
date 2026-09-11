import AVFoundation
import SwiftUI
import UIKit

/// Loud on purpose. This is a party app: the stage is dark so the word reads
/// across a room, and the accents are the two colours a crowd can shout.
enum Theme {
    static let stage = Color(red: 0.08, green: 0.07, blue: 0.14)
    static let card  = Color(red: 0.13, green: 0.12, blue: 0.21)
    static let go    = Color(red: 0.16, green: 0.78, blue: 0.47)   // correct
    static let hot   = Color(red: 0.98, green: 0.36, blue: 0.30)   // pass / time
    static let sun   = Color(red: 1.00, green: 0.80, blue: 0.25)   // accent
    static let ink   = Color.white
    static let muted = Color.white.opacity(0.55)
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
