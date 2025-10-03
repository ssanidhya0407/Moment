import UIKit

// MARK: - OnboardingViewController4 (Dark)
// Premium, HIG‑aligned onboarding flow in DARK mode to match the rest of the app.
// Tap Skip or Get Started -> transitions to TimelineViewController with a cross‑fade.

final class OnboardingViewController: UIViewController {
    
    // MARK: Public API
    var onFinished: (() -> Void)?
    private let appName: String
    private let pages: [OnboardingPage]
    
    // MARK: Theme
    private let accent = UIColor.systemIndigo
    
    // MARK: UI
    private let backgroundView = PastelBackgroundView()
    private let brandStack = UIStackView()
    private let brandIcon = UIImageView()
    private let brandLabel = UILabel()
    
    private let scrollView = UIScrollView()
    private let pagesStack = UIStackView()
    private let pageControl = UIPageControl()
    
    private let primaryButton = UIButton(type: .system)
    private let skipButton = UIButton(type: .system)
    
    // Constraints cache
    private var pageViews: [OnboardingCardView] = []
    
    // MARK: Init
    init(
        appName: String = "Moment",
        pages: [OnboardingPage]? = nil,
        onFinished: (() -> Void)? = nil
    ) {
        self.appName = appName
        self.onFinished = onFinished
        
        if let pages {
            self.pages = pages
        } else {
            // Default pages (tune copy for your product)
            self.pages = [
                OnboardingPage(
                    symbolName: "person.3.fill",
                    tint: UIColor.systemBlue,
                    title: "Capture Thoughts Together",
                    subtitle: "Set shared intentions with your future self."
                ),
                OnboardingPage(
                    symbolName: "hand.raised.fill",
                    tint: UIColor.systemGreen,
                    title: "Clarity, Effortlessly",
                    subtitle: "On‑device processing cleans and suggests context—so you focus on speaking."
                ),
                OnboardingPage(
                    symbolName: "sparkles",
                    tint: UIColor.systemPurple,
                    title: "Celebrate Every Win",
                    subtitle: "Save moments that matter."
                )
            ]
        }
        
        super.init(nibName: nil, bundle: nil)
        modalPresentationCapturesStatusBarAppearance = true
    }
    
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    
    // MARK: Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = UIColor(red: 0.05, green: 0.03, blue: 0.10, alpha: 1.0)
        
        buildUI()
        layoutUI()
        configurePages()
        updateCTA(for: 0, animate: false)
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    
    // MARK: Build
    private func buildUI() {
        // Background
        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backgroundView)
        
        // Header (brand)
        brandStack.axis = .horizontal
        brandStack.alignment = .center
        brandStack.spacing = 8
        brandStack.translatesAutoresizingMaskIntoConstraints = false
        
        brandIcon.image = UIImage(systemName: "circle.grid.3x3.fill")
        brandIcon.tintColor = accent
        brandIcon.setContentHuggingPriority(.required, for: .horizontal)
        brandIcon.setContentCompressionResistancePriority(.required, for: .horizontal)
        
        brandLabel.text = appName
        brandLabel.font = UIFont.systemFont(ofSize: 26, weight: .semibold)
        brandLabel.textColor = accent
        
        brandStack.addArrangedSubview(brandIcon)
        brandStack.addArrangedSubview(brandLabel)
        view.addSubview(brandStack)
        
        // Skip button
        skipButton.setTitle("Skip", for: .normal)
        skipButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        skipButton.tintColor = accent
        skipButton.addTarget(self, action: #selector(finishTapped), for: .touchUpInside)
        skipButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(skipButton)
        
        // Scroll (paging)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.isPagingEnabled = true
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.delegate = self
        scrollView.contentInsetAdjustmentBehavior = .never
        view.addSubview(scrollView)
        
        pagesStack.axis = .horizontal
        pagesStack.alignment = .center
        pagesStack.spacing = 0
        pagesStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(pagesStack)
        
        // Page control
        pageControl.numberOfPages = pages.count
        pageControl.currentPageIndicatorTintColor = accent
        pageControl.pageIndicatorTintColor = UIColor.white.withAlphaComponent(0.25)
        pageControl.translatesAutoresizingMaskIntoConstraints = false
        pageControl.addTarget(self, action: #selector(pageControlChanged), for: .valueChanged)
        view.addSubview(pageControl)
        
        // Primary button (accent on dark)
        primaryButton.setTitle("Get Started", for: .normal)
        primaryButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        primaryButton.backgroundColor = accent.withAlphaComponent(0.22)
        primaryButton.setTitleColor(accent, for: .normal)
        primaryButton.layer.cornerRadius = 20
        primaryButton.contentEdgeInsets = UIEdgeInsets(top: 14, left: 24, bottom: 14, right: 24)
        primaryButton.addTarget(self, action: #selector(finishTapped), for: .touchUpInside)
        primaryButton.alpha = 0
        primaryButton.isHidden = true
        primaryButton.translatesAutoresizingMaskIntoConstraints = false
        // subtle shadow for depth
        primaryButton.layer.shadowColor = accent.cgColor
        primaryButton.layer.shadowOpacity = 0.35
        primaryButton.layer.shadowRadius = 14
        primaryButton.layer.shadowOffset = CGSize(width: 0, height: 8)
        view.addSubview(primaryButton)
    }
    
    private func layoutUI() {
        NSLayoutConstraint.activate([
            // Background
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            // Brand header
            brandStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            brandStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            
            // Skip button
            skipButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            skipButton.centerYAnchor.constraint(equalTo: brandStack.centerYAnchor),
            
            // Scroll
            scrollView.topAnchor.constraint(equalTo: brandStack.bottomAnchor, constant: 12),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            
            // Page control + CTA region
            pageControl.bottomAnchor.constraint(equalTo: primaryButton.topAnchor, constant: -18),
            pageControl.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            
            primaryButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -18),
            primaryButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            primaryButton.heightAnchor.constraint(equalToConstant: 56),
            primaryButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 200),
            
            scrollView.bottomAnchor.constraint(equalTo: pageControl.topAnchor, constant: -18),
            
            // Pages stack inside scroll
            pagesStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            pagesStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            pagesStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            pagesStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            pagesStack.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor)
        ])
    }
    
    private func configurePages() {
        for (idx, model) in pages.enumerated() {
            let card = OnboardingCardView(isDark: true)
            card.translatesAutoresizingMaskIntoConstraints = false
            card.configure(model)
            pageViews.append(card)
            
            let container = UIView()
            container.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(card)
            
            NSLayoutConstraint.activate([
                card.centerXAnchor.constraint(equalTo: container.centerXAnchor),
                card.centerYAnchor.constraint(equalTo: container.centerYAnchor),
                card.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 24),
                card.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -24),
                card.widthAnchor.constraint(lessThanOrEqualTo: container.widthAnchor, constant: -48),
                card.heightAnchor.constraint(lessThanOrEqualTo: container.heightAnchor, multiplier: 0.78)
            ])
            
            pagesStack.addArrangedSubview(container)
            container.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor).isActive = true
            
            if idx == 0 { card.pulseAccent() }
        }
        
        pageControl.numberOfPages = pages.count
        pageControl.currentPage = 0
    }
    
    // MARK: - Actions
    @objc private func pageControlChanged() {
        let index = pageControl.currentPage
        let offset = CGFloat(index) * scrollView.bounds.width
        scrollView.setContentOffset(CGPoint(x: offset, y: 0), animated: true)
        updateCTA(for: index, animate: true)
        pageViews[safe: index]?.pulseAccent()
    }
    
    @objc private func finishTapped() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        UserDefaults.standard.set(true, forKey: "hasSeenOnboarding")
        
        if let onFinished {
            onFinished()
        } else {
            goToTimeline()
        }
    }
    
    // MARK: - Helpers
    private func updateCTA(for page: Int, animate: Bool) {
        let isLast = page == pages.count - 1
        let updates = {
            self.primaryButton.alpha = isLast ? 1 : 0
            self.primaryButton.isHidden = !isLast
        }
        if animate {
            UIView.animate(withDuration: 0.28, animations: updates)
        } else {
            updates()
        }
    }
    
    // Replace root with TimelineViewController using a cross‑dissolve.
    private func goToTimeline() {
        let timeline = TimelineViewController()
        timeline.overrideUserInterfaceStyle = .dark
        
        let nav = UINavigationController(rootViewController: timeline)
        nav.setNavigationBarHidden(true, animated: false)
        nav.modalPresentationStyle = .fullScreen
        
        if let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
           let keyWindow = windowScene.windows.first(where: { $0.isKeyWindow }) {
            
            UIView.transition(with: keyWindow, duration: 0.35, options: [.transitionCrossDissolve], animations: {
                keyWindow.rootViewController = nav
            }, completion: nil)
        } else {
            present(nav, animated: true)
        }
    }
}

// MARK: - Scroll Delegate
extension OnboardingViewController: UIScrollViewDelegate {
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        let page = Int(round(scrollView.contentOffset.x / max(scrollView.bounds.width, 1)))
        pageControl.currentPage = page
        updateCTA(for: page, animate: true)
        pageViews[safe: page]?.pulseAccent()
    }
    
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        let page = Int(round(scrollView.contentOffset.x / max(scrollView.bounds.width, 1)))
        pageViews[safe: page]?.pulseAccent()
    }
}

// MARK: - Models
struct OnboardingPage {
    let symbolName: String
    let tint: UIColor
    let title: String
    let subtitle: String
}

// MARK: - OnboardingCardView
private final class OnboardingCardView: UIView {
    private let container = UIView()
    private let blur: UIVisualEffectView
    private let ringView = UIView()
    private let symbolView = UIImageView()
    private let baselineBar = UIView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    
    private var accent: UIColor = .systemIndigo
    
    init(isDark: Bool) {
        self.blur = UIVisualEffectView(effect: UIBlurEffect(style: isDark ? .systemUltraThinMaterialDark : .systemUltraThinMaterialLight))
        super.init(frame: .zero)
        build(isDark: isDark)
        layoutUI()
    }
    
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    
    func configure(_ model: OnboardingPage) {
        accent = model.tint
        symbolView.image = UIImage(systemName: model.symbolName)
        symbolView.tintColor = accent
        ringView.layer.borderColor = accent.withAlphaComponent(0.55).cgColor
        baselineBar.backgroundColor = accent.withAlphaComponent(0.3)
        titleLabel.text = model.title
        subtitleLabel.text = model.subtitle
    }
    
    func pulseAccent() {
        let anim = CABasicAnimation(keyPath: "transform.scale")
        anim.fromValue = 0.96
        anim.toValue = 1.0
        anim.duration = 0.35
        ringView.layer.add(anim, forKey: "pulse")
        baselineBar.layer.add(anim, forKey: "pulse")
    }
    
    private func build(isDark: Bool) {
        container.backgroundColor = (isDark ? UIColor.secondarySystemBackground.withAlphaComponent(0.35)
                                            : UIColor.secondarySystemBackground.withAlphaComponent(0.65))
        container.layer.cornerRadius = 32
        container.layer.masksToBounds = true
        container.translatesAutoresizingMaskIntoConstraints = false
        addSubview(container)
        
        blur.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(blur)
        
        ringView.layer.cornerRadius = 88
        ringView.layer.borderWidth = 10
        ringView.backgroundColor = UIColor.clear
        ringView.translatesAutoresizingMaskIntoConstraints = false
        
        symbolView.contentMode = .scaleAspectFit
        symbolView.translatesAutoresizingMaskIntoConstraints = false
        
        baselineBar.layer.cornerRadius = 3
        baselineBar.translatesAutoresizingMaskIntoConstraints = false
        
        titleLabel.font = UIFont.systemFont(ofSize: 30, weight: .heavy)
        titleLabel.textColor = isDark ? UIColor.white : UIColor.label
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 2
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        
        subtitleLabel.font = UIFont.systemFont(ofSize: 17, weight: .regular)
        subtitleLabel.textColor = isDark ? UIColor.white.withAlphaComponent(0.75) : UIColor.secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        
        container.addSubview(ringView)
        container.addSubview(symbolView)
        container.addSubview(baselineBar)
        container.addSubview(titleLabel)
        container.addSubview(subtitleLabel)
    }
    
    private func layoutUI() {
        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: topAnchor),
            container.leadingAnchor.constraint(equalTo: leadingAnchor),
            container.trailingAnchor.constraint(equalTo: trailingAnchor),
            container.bottomAnchor.constraint(equalTo: bottomAnchor),
            
            blur.topAnchor.constraint(equalTo: container.topAnchor),
            blur.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            blur.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            blur.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            
            ringView.topAnchor.constraint(equalTo: container.topAnchor, constant: 26),
            ringView.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            ringView.widthAnchor.constraint(equalToConstant: 176),
            ringView.heightAnchor.constraint(equalToConstant: 176),
            
            symbolView.centerXAnchor.constraint(equalTo: ringView.centerXAnchor),
            symbolView.centerYAnchor.constraint(equalTo: ringView.centerYAnchor),
            symbolView.widthAnchor.constraint(equalToConstant: 84),
            symbolView.heightAnchor.constraint(equalToConstant: 84),
            
            baselineBar.topAnchor.constraint(equalTo: ringView.bottomAnchor, constant: 12),
            baselineBar.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            baselineBar.widthAnchor.constraint(equalToConstant: 60),
            baselineBar.heightAnchor.constraint(equalToConstant: 6),
            
            titleLabel.topAnchor.constraint(equalTo: baselineBar.bottomAnchor, constant: 16),
            titleLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -24),
            
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            subtitleLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 24),
            subtitleLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -24),
            subtitleLabel.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -26)
        ])
    }
}

// MARK: - Pastel Background (Dark)
private final class PastelBackgroundView: UIView {
    private let blob1 = UIView()
    private let blob2 = UIView()
    private let blob3 = UIView()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.05, green: 0.03, blue: 0.10, alpha: 1.0)
        build()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    
    private func build() {
        [blob1, blob2, blob3].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            addSubview($0)
        }
        blob1.backgroundColor = UIColor.systemIndigo.withAlphaComponent(0.13)
        blob2.backgroundColor = UIColor.systemPurple.withAlphaComponent(0.10)
        blob3.backgroundColor = UIColor.systemTeal.withAlphaComponent(0.10)
        
        blob1.layer.cornerRadius = 160
        blob2.layer.cornerRadius = 180
        blob3.layer.cornerRadius = 140
        
        NSLayoutConstraint.activate([
            blob1.widthAnchor.constraint(equalToConstant: 320),
            blob1.heightAnchor.constraint(equalTo: blob1.widthAnchor),
            blob1.topAnchor.constraint(equalTo: topAnchor, constant: -120),
            blob1.leadingAnchor.constraint(equalTo: leadingAnchor, constant: -60),
            
            blob2.widthAnchor.constraint(equalToConstant: 360),
            blob2.heightAnchor.constraint(equalTo: blob2.widthAnchor),
            blob2.bottomAnchor.constraint(equalTo: bottomAnchor, constant: 140),
            blob2.trailingAnchor.constraint(equalTo: trailingAnchor, constant: 80),
            
            blob3.widthAnchor.constraint(equalToConstant: 280),
            blob3.heightAnchor.constraint(equalTo: blob3.widthAnchor),
            blob3.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -40),
            blob3.leadingAnchor.constraint(equalTo: leadingAnchor, constant: -80)
        ])
    }
}

// MARK: - Safety subscript
private extension Array {
    subscript (safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
