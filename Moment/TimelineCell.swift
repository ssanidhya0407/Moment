import UIKit

final class TimelineCell: UICollectionViewCell {
    static let reuseIdentifier = "TimelineCell"

    private let containerView = UIView()
    private let titleLabel = UILabel()
    private let contentSnippetLabel = UILabel()
    private let dateLabel = UILabel()
    private let visualEffectView = UIVisualEffectView(effect: UIBlurEffect(style: .dark))

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        contentView.clipsToBounds = false
        contentView.layer.shadowColor = UIColor.black.cgColor
        contentView.layer.shadowOpacity = 0.4
        contentView.layer.shadowRadius = 12
        contentView.layer.shadowOffset = CGSize(width: 0, height: 8)

        containerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.layer.cornerRadius = 24
        containerView.clipsToBounds = true
        contentView.addSubview(containerView)

        visualEffectView.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(visualEffectView)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 22, weight: .bold)
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2
        containerView.addSubview(titleLabel)

        contentSnippetLabel.translatesAutoresizingMaskIntoConstraints = false
        contentSnippetLabel.font = .systemFont(ofSize: 16, weight: .regular)
        contentSnippetLabel.textColor = .white.withAlphaComponent(0.7)
        contentSnippetLabel.numberOfLines = 4
        containerView.addSubview(contentSnippetLabel)
        
        dateLabel.translatesAutoresizingMaskIntoConstraints = false
        dateLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        dateLabel.textColor = .white.withAlphaComponent(0.5)
        containerView.addSubview(dateLabel)

        NSLayoutConstraint.activate([
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            visualEffectView.topAnchor.constraint(equalTo: containerView.topAnchor),
            visualEffectView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            visualEffectView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            visualEffectView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
            
            dateLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 20),
            dateLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 22),
            dateLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -22),

            titleLabel.topAnchor.constraint(equalTo: dateLabel.bottomAnchor, constant: 8),
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 22),
            titleLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -22),

            contentSnippetLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 10),
            contentSnippetLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 22),
            contentSnippetLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -22),
            contentSnippetLabel.bottomAnchor.constraint(lessThanOrEqualTo: containerView.bottomAnchor, constant: -20)
        ])
    }
    
    func configure(with entry: JournalEntry) {
        titleLabel.text = entry.title
        contentSnippetLabel.text = entry.content
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        dateLabel.text = formatter.string(from: entry.timestamp).uppercased()
    }
}
