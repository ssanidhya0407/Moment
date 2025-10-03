

import UIKit

struct Constants {
    static let appName = "Moment"
    static let accentColor = UIColor(named: "AccentColor") ?? UIColor.systemIndigo
    static let cardCornerRadius: CGFloat = 20
    static let shadowRadius: CGFloat = 12
    static let onboardingGradient = [UIColor.systemIndigo, UIColor.systemPurple]
}
extension UIColor {
    static let accent = Constants.accentColor
}
