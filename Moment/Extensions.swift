import UIKit

extension UIView {
    func applyCardStyle() {
        layer.cornerRadius = Constants.cardCornerRadius
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.08
        layer.shadowOffset = CGSize(width: 0, height: 8)
        layer.shadowRadius = Constants.shadowRadius
        backgroundColor = .secondarySystemBackground
    }
}
extension Date {
    func formattedString() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: self)
    }

    func relativeFormatted() -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: self, relativeTo: Date())
    }
}
extension String {
    func truncated(_ length: Int) -> String {
        if count > length {
            return prefix(length) + "…"
        }
        return self
    }
    func trimmed() -> String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
