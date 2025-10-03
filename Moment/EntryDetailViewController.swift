import UIKit
import CoreHaptics

/// Premium, Apple-style detail view for a single journal entry.
final class EntryDetailViewController: UIViewController {
    
    // MARK: - UI
    private let dimView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let shadowContainer = UIView()
    private let blurCard = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
    private let gradientOverlay = CAGradientLayer()
    
    // Scrollable content
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    
    private let titleLabel = UILabel()
    private let contentLabel = UILabel()
    private let timestampLabel = UILabel()
    
    private let toolbarStack = UIStackView()
    private let closeButton = UIButton(type: .system)
    private let shareButton = UIButton(type: .system)
    private let copyButton = UIButton(type: .system)
    
    // Celebration
    private var burstLayer: CAEmitterLayer?
    private var didFireCelebration = false
    
    // Haptics
    private var engine: CHHapticEngine?
    
    // Data
    private let entry: JournalEntry
    
    // Constraints
    private var minCardHeightConstraint: NSLayoutConstraint?
    
    // MARK: - Init
    init(entry: JournalEntry) {
        self.entry = entry
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = .clear
        setupHaptics()
        buildHierarchy()
        applyLayout()
        configureContent()
        animateIn()
        
        // Gestures for intuitive dismissal
        let tapToDismiss = UITapGestureRecognizer(target: self, action: #selector(handleClose))
        dimView.addGestureRecognizer(tapToDismiss)
        
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        shadowContainer.addGestureRecognizer(pan)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientOverlay.frame = blurCard.bounds
        applyCardShadow()
        // Fire celebration after layout so emitter uses correct bounds
        if !didFireCelebration {
            didFireCelebration = true
            fireCelebration()
        }
    }
    
    // MARK: - Setup
    private func buildHierarchy() {
        // Dimmed background
        dimView.translatesAutoresizingMaskIntoConstraints = false
        dimView.alpha = 0
        view.addSubview(dimView)
        
        // Card shadow container
        shadowContainer.translatesAutoresizingMaskIntoConstraints = false
        shadowContainer.backgroundColor = .clear
        view.addSubview(shadowContainer)
        
        // Blur card
        blurCard.translatesAutoresizingMaskIntoConstraints = false
        blurCard.layer.cornerRadius = 28
        blurCard.clipsToBounds = true
        shadowContainer.addSubview(blurCard)
        
        // Minimum height to avoid collapsing when text fails or is empty
        let minH: CGFloat = 320
        let minHeight = blurCard.heightAnchor.constraint(greaterThanOrEqualToConstant: minH)
        minHeight.priority = .defaultLow
        minHeight.isActive = true
        minCardHeightConstraint = minHeight
        
        // Gradient overlay to add depth
        gradientOverlay.colors = [
            UIColor.white.withAlphaComponent(0.06).cgColor,
            UIColor.clear.cgColor
        ]
        gradientOverlay.startPoint = CGPoint(x: 0, y: 0)
        gradientOverlay.endPoint = CGPoint(x: 1, y: 1)
        blurCard.layer.insertSublayer(gradientOverlay, at: 0)
        
        // Scrollable area
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true
        blurCard.contentView.addSubview(scrollView)
        
        contentStack.axis = .vertical
        contentStack.spacing = 18
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)
        
        // Labels with explicit high-contrast colors for dark UI
        titleLabel.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        titleLabel.textColor = Constants.accentColor
        titleLabel.numberOfLines = 0
        titleLabel.adjustsFontForContentSizeCategory = true
        
        contentLabel.font = UIFont.systemFont(ofSize: 18, weight: .regular)
        contentLabel.textColor = UIColor.white.withAlphaComponent(0.92)
        contentLabel.numberOfLines = 0
        contentLabel.adjustsFontForContentSizeCategory = true
        
        timestampLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        timestampLabel.textColor = UIColor.white.withAlphaComponent(0.6)
        timestampLabel.adjustsFontForContentSizeCategory = true
        
        contentStack.addArrangedSubview(titleLabel)
        contentStack.addArrangedSubview(contentLabel)
        contentStack.addArrangedSubview(timestampLabel)
        
        // Toolbar
        toolbarStack.axis = .horizontal
        toolbarStack.spacing = 18
        toolbarStack.alignment = .center
        toolbarStack.distribution = .equalCentering
        toolbarStack.translatesAutoresizingMaskIntoConstraints = false
        
        configureToolbarButton(closeButton, systemName: "xmark.circle.fill", accessibility: "Close")
        configureToolbarButton(shareButton, systemName: "square.and.arrow.up", accessibility: "Share")
        configureToolbarButton(copyButton, systemName: "doc.on.doc", accessibility: "Copy Text")
        
        closeButton.addTarget(self, action: #selector(handleClose), for: .touchUpInside)
        shareButton.addTarget(self, action: #selector(handleShare), for: .touchUpInside)
        copyButton.addTarget(self, action: #selector(handleCopy), for: .touchUpInside)
        
        blurCard.contentView.addSubview(toolbarStack)
    }
    
    private func configureToolbarButton(_ button: UIButton,
                                        systemName: String,
                                        accessibility: String) {
        let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold)
        button.setImage(UIImage(systemName: systemName, withConfiguration: config), for: .normal)
        button.tintColor = Constants.accentColor
        button.layer.cornerRadius = 14
        button.backgroundColor = UIColor.secondarySystemBackground.withAlphaComponent(0.35)
        button.accessibilityLabel = accessibility
        button.translatesAutoresizingMaskIntoConstraints = false
        button.widthAnchor.constraint(equalToConstant: 48).isActive = true
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true
        toolbarStack.addArrangedSubview(button)
    }
    
    private func applyLayout() {
        NSLayoutConstraint.activate([
            dimView.topAnchor.constraint(equalTo: view.topAnchor),
            dimView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dimView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dimView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            shadowContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            shadowContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            shadowContainer.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            shadowContainer.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            shadowContainer.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),
            
            blurCard.topAnchor.constraint(equalTo: shadowContainer.topAnchor),
            blurCard.leadingAnchor.constraint(equalTo: shadowContainer.leadingAnchor),
            blurCard.trailingAnchor.constraint(equalTo: shadowContainer.trailingAnchor),
            blurCard.bottomAnchor.constraint(equalTo: shadowContainer.bottomAnchor),
            
            // Scroll region above toolbar
            scrollView.topAnchor.constraint(equalTo: blurCard.topAnchor, constant: 22),
            scrollView.leadingAnchor.constraint(equalTo: blurCard.leadingAnchor, constant: 20),
            scrollView.trailingAnchor.constraint(equalTo: blurCard.trailingAnchor, constant: -20),
            scrollView.bottomAnchor.constraint(equalTo: toolbarStack.topAnchor, constant: -16),
            
            // Proper scroll content sizing
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            
            toolbarStack.centerXAnchor.constraint(equalTo: blurCard.centerXAnchor),
            toolbarStack.bottomAnchor.constraint(equalTo: blurCard.bottomAnchor, constant: -22)
        ])
    }
    
    private func configureContent() {
        // Defensive fallbacks in case the model carries empty strings
        let titleText = entry.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let bodyText = entry.content.trimmingCharacters(in: .whitespacesAndNewlines)
        titleLabel.text = titleText.isEmpty ? "Untitled Moment" : titleText
        contentLabel.text = bodyText.isEmpty ? "No details available for this moment." : bodyText
        timestampLabel.text = entry.longDateString
        view.accessibilityViewIsModal = true
        
        // Ensure layout picks up content before animation
        blurCard.layoutIfNeeded()
        view.layoutIfNeeded()
    }
    
    private func applyCardShadow() {
        shadowContainer.layer.shadowColor = UIColor.black.cgColor
        shadowContainer.layer.shadowOpacity = 0.22
        shadowContainer.layer.shadowRadius = 28
        shadowContainer.layer.shadowOffset = CGSize(width: 0, height: 16)
        shadowContainer.layer.masksToBounds = false
    }
    
    // MARK: - Animations
    private func animateIn() {
        blurCard.alpha = 0
        blurCard.transform = CGAffineTransform(scaleX: 0.92, y: 0.92).translatedBy(x: 0, y: 28)
        UIView.animate(withDuration: 0.55,
                       delay: 0,
                       usingSpringWithDamping: 0.82,
                       initialSpringVelocity: 0.4,
                       options: [.curveEaseOut]) {
            self.dimView.alpha = 1
            self.blurCard.alpha = 1
            self.blurCard.transform = .identity
        }
        lightHaptic()
    }
    
    private func animateOut(completion: @escaping () -> Void) {
        UIView.animate(withDuration: 0.28, delay: 0, options: [.curveEaseIn]) {
            self.dimView.alpha = 0
            self.blurCard.transform = CGAffineTransform(scaleX: 0.88, y: 0.88).translatedBy(x: 0, y: 40)
            self.blurCard.alpha = 0
        } completion: { _ in completion() }
    }
    
    private func fireCelebration() {
        // Ensure we have valid size
        blurCard.layoutIfNeeded()
        let emitter = CAEmitterLayer()
        emitter.emitterPosition = CGPoint(x: blurCard.bounds.midX, y: -10)
        emitter.emitterSize = CGSize(width: blurCard.bounds.width * 0.6, height: 2)
        emitter.emitterShape = .line
        emitter.zPosition = 5
        
        let colors: [UIColor] = [
            Constants.accentColor,
            .systemGray,
            .label.withAlphaComponent(0.8)
        ]
        var cells: [CAEmitterCell] = []
        for color in colors {
            let c = CAEmitterCell()
            c.birthRate = 3
            c.lifetime = 1.2
            c.velocity = 110
            c.velocityRange = 40
            c.emissionRange = .pi
            c.scale = 0.10
            c.scaleRange = 0.05
            c.alphaSpeed = -0.7
            c.color = color.cgColor
            c.contents = UIImage(systemName: "circle.fill")?.cgImage
            cells.append(c)
        }
        emitter.emitterCells = cells
        blurCard.layer.addSublayer(emitter)
        burstLayer = emitter
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            emitter.birthRate = 0
        }
    }
    
    // MARK: - Actions
    @objc private func handleClose() {
        mediumHaptic()
        animateOut { self.dismiss(animated: false) }
    }
    
    @objc private func handleShare() {
        lightHaptic()
        let text = "\(entry.title)\n\n\(entry.content)"
        let av = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        av.popoverPresentationController?.sourceView = shareButton
        present(av, animated: true)
    }
    
    @objc private func handleCopy() {
        UIPasteboard.general.string = "\(entry.title)\n\n\(entry.content)"
        notificationHaptic()
        showTransientToast("Copied")
    }
    
    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view)
        switch gesture.state {
        case .changed:
            let y = max(0, translation.y)
            // Subtle follow + dim reduce
            shadowContainer.transform = CGAffineTransform(translationX: 0, y: y * 0.9)
            dimView.alpha = max(0, 1 - (y / 300))
        case .ended, .cancelled:
            let velocity = gesture.velocity(in: view).y
            if translation.y > 140 || velocity > 900 {
                handleClose()
            } else {
                UIView.animate(withDuration: 0.28, delay: 0, options: [.curveEaseOut]) {
                    self.shadowContainer.transform = .identity
                    self.dimView.alpha = 1
                }
            }
        default:
            break
        }
    }
    
    // MARK: - Toast
    private func showTransientToast(_ text: String) {
        let label = PaddingLabel()
        label.text = text
        label.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        label.textColor = .white
        label.backgroundColor = UIColor.label.withAlphaComponent(0.75)
        label.layer.cornerRadius = 14
        label.clipsToBounds = true
        label.alpha = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: blurCard.centerXAnchor),
            label.bottomAnchor.constraint(equalTo: blurCard.topAnchor, constant: -18)
        ])
        UIView.animate(withDuration: 0.25) { label.alpha = 1 } completion: { _ in
            UIView.animate(withDuration: 0.4, delay: 1.0, options: [.curveEaseIn]) {
                label.alpha = 0
            } completion: { _ in label.removeFromSuperview() }
        }
    }
    
    // MARK: - Haptics
    private func setupHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        try? engine?.start()
    }
    
    private func lightHaptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    private func mediumHaptic() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    private func notificationHaptic() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

// MARK: - Padding Label
private final class PaddingLabel: UILabel {
    private let insets = UIEdgeInsets(top: 6, left: 14, bottom: 6, right: 14)
    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }
    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right,
                      height: size.height + insets.top + insets.bottom)
    }
}
