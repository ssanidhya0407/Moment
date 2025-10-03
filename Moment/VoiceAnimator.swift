import UIKit

final class VoiceAnimator {
    private weak var orb: UIView?
    private var last: CGFloat = 1
    
    init(orbView: UIView) { self.orb = orbView }
    
    func update(withAmplitude amp: CGFloat) {
        let target = 1 + 0.12 * amp
        let smooth = last + (target - last) * 0.35
        last = smooth
        UIView.animate(withDuration: 0.12, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
            self.orb?.transform = CGAffineTransform(scaleX: smooth, y: smooth)
            self.orb?.layer.shadowOpacity = Float(0.18 + 0.25 * amp)
            self.orb?.layer.shadowRadius = 24 + 10 * amp
        }
    }
    
    func reset() {
        UIView.animate(withDuration: 0.25) {
            self.orb?.transform = .identity
            self.orb?.layer.shadowOpacity = 0.18
        }
        last = 1
    }
}
