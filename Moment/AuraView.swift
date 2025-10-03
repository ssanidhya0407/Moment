

import UIKit

final class AuraView: UIView {

    enum State {
        case idle
        case recording(amplitude: CGFloat)
        case finishing
    }

    private let gradientLayer = CAGradientLayer()
    private var breathAnimation: CABasicAnimation?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        setupGradient()
        applyState(.idle)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = bounds.width / 2
    }

    private func setupGradient() {
        gradientLayer.type = .radial
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.5)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.addSublayer(gradientLayer)
    }

    func applyState(_ state: State) {
        switch state {
        case .idle:
            updateGradient(colors: idleColors(), animated: true)
            startBreathing()
        case .recording(let amplitude):
            stopBreathing()
            let colors = recordingColors(for: amplitude)
            updateGradient(colors: colors, animated: false) // Live update, no animation
        case .finishing:
            stopBreathing()
            updateGradient(colors: finishingColors(), animated: true)
        }
    }

    private func updateGradient(colors: [CGColor], animated: Bool) {
        if animated {
            let animation = CABasicAnimation(keyPath: "colors")
            animation.fromValue = gradientLayer.presentation()?.colors
            animation.toValue = colors
            animation.duration = 1.2
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            gradientLayer.add(animation, forKey: "colorChange")
        }
        gradientLayer.colors = colors
    }

    private func startBreathing() {
        guard breathAnimation == nil, !UIAccessibility.isReduceMotionEnabled else { return }
        transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
        UIView.animate(withDuration: 4.0, delay: 0, options: [.curveEaseInOut, .autoreverse, .repeat, .allowUserInteraction]) {
            self.transform = CGAffineTransform(scaleX: 1.0, y: 1.0)
            self.alpha = 0.85
        }
    }

    private func stopBreathing() {
        layer.removeAllAnimations()
        UIView.animate(withDuration: 0.5) {
            self.transform = .identity
            self.alpha = 1.0
        }
    }

    // MARK: Color Palettes

    private func idleColors() -> [CGColor] {
        return [
            UIColor.systemIndigo.withAlphaComponent(0.6).cgColor,
            UIColor.systemIndigo.withAlphaComponent(0.2).cgColor,
            UIColor.clear.cgColor
        ]
    }

    private func recordingColors(for amplitude: CGFloat) -> [CGColor] {
        // Interpolate between cool (indigo) and warm (magenta/orange)
        let warmColor = UIColor(red: 1.0, green: 0.2, blue: 0.4, alpha: 0.7) // Magenta
        let coolColor = UIColor.systemIndigo
        
        let interpolatedColor = coolColor.interpolate(to: warmColor, amount: amplitude)
        
        return [
            interpolatedColor.cgColor,
            interpolatedColor.withAlphaComponent(0.3).cgColor,
            UIColor.clear.cgColor
        ]
    }

    private func finishingColors() -> [CGColor] {
        return [
            UIColor.systemYellow.withAlphaComponent(0.7).cgColor,
            UIColor.systemYellow.withAlphaComponent(0.3).cgColor,
            UIColor.clear.cgColor
        ]
    }
}

// Helper to interpolate between two colors
extension UIColor {
    func interpolate(to color: UIColor, amount: CGFloat) -> UIColor {
        let a = amount.clamped(to: 0...1)
        
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        self.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        color.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        
        let r = r1 + (r2 - r1) * a
        let g = g1 + (g2 - g1) * a
        let b = b1 + (b2 - b1) * a
        let alpha = a1 + (a2 - a1) * a
        
        return UIColor(red: r, green: g, blue: b, alpha: alpha)
    }
}

extension Comparable {
    func clamped(to limits: ClosedRange<Self>) -> Self {
        return min(max(self, limits.lowerBound), limits.upperBound)
    }
}
