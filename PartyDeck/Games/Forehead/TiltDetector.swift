import CoreMotion
import Foundation

/// Reads the phone held against a forehead in landscape and turns tilts into
/// "correct" (tilt face-down) and "pass" (tilt face-up).
///
/// Uses the device-motion gravity vector rather than raw acceleration: gravity
/// is already low-passed, so a player's walk or laugh does not register as a
/// tilt. No permission prompt is involved - CoreMotion's motion data is not
/// gated the way Motion & Fitness activity is.
///
/// The interesting part is the hysteresis. A tilt fires once when gravity
/// passes the trigger threshold, and nothing else fires until the phone comes
/// back near level. Without that, holding the phone slightly down would count
/// every card as correct the instant it appeared.
@MainActor
final class TiltDetector: ObservableObject {
    enum Tilt { case correct, pass }

    @Published private(set) var isLevel = true
    var onTilt: ((Tilt) -> Void)?

    private let manager = CMMotionManager()
    /// Armed while the phone is near level; disarmed after a tilt until it
    /// returns. Starts disarmed so raising the phone to the forehead does not
    /// fire a pass on the way up.
    private var armed = false

    private let trigger = 0.55   // |gravity.z| beyond this = a tilt
    private let rearm = 0.30     // back inside this = level again

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let g = motion?.gravity else { return }
            // Landscape on the forehead: the screen faces away from the player.
            // Tipping the top of the phone toward the floor makes gravity.z go
            // positive (screen faces down); tipping it back toward the ceiling
            // makes it go negative.
            let z = g.z
            if self.armed {
                if z > self.trigger {
                    self.armed = false
                    self.isLevel = false
                    self.onTilt?(.correct)
                } else if z < -self.trigger {
                    self.armed = false
                    self.isLevel = false
                    self.onTilt?(.pass)
                }
            } else if abs(z) < self.rearm {
                self.armed = true
                self.isLevel = true
            }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        armed = false
    }
}
