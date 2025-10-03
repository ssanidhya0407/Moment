import UIKit
import QuartzCore



final class TimelineViewController: UIViewController {
    
    // MARK: - UI
    private var collectionView: UICollectionView!
    private let headerView = UIView()
    private let titleLabel = UILabel()
    private let greetingLabel = UILabel()
    private let searchButton = UIButton(type: .system)
    private let addButton = UIButton(type: .system)
    private let emptyStateView = UIView()
    private let headerBlur = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let headerGradient = CAGradientLayer()
    
    // Search overlay
    private let dimView = UIView()
    private let searchOverlay = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterialDark))
    private let searchBar = UISearchBar(frame: .zero)
    
    // MARK: - Data
    private let viewModel = TimelineViewModel()
    private var dataSource: UICollectionViewDiffableDataSource<Int, JournalEntry.ID>!
    private var isSearching = false
    private var filteredIDs: [JournalEntry.ID] = []
    private var shouldScrollToTopOnNextUpdate = false
    
    // Celebration cache
    private var headerEmitter: CAEmitterLayer?
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = UIColor(red: 0.05, green: 0.03, blue: 0.1, alpha: 1.0)
        
        configureCollectionView()
        configureDataSource()
        configureHeader()
        configureAddButton()
        configureEmptyState()
        configureSearchOverlay()
        observeNewEntry()
        
        bindViewModel()
        viewModel.fetchEntries()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self, name: .NewEntrySaved, object: nil)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        headerGradient.frame = headerView.bounds
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
    
    // MARK: - Configuration
    private func configureCollectionView() {
        let layout = createLayout()
        collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .clear
        collectionView.delegate = self
        // Adjust insets to account for header and add button
        collectionView.contentInset = UIEdgeInsets(top: 108, left: 0, bottom: 108, right: 0)
        collectionView.scrollIndicatorInsets = collectionView.contentInset
        view.addSubview(collectionView)
        
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    private func createLayout() -> UICollectionViewLayout {
        let layout = UICollectionViewCompositionalLayout { (_, _) -> NSCollectionLayoutSection? in
            let itemSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0),
                                                  heightDimension: .estimated(210))
            let item = NSCollectionLayoutItem(layoutSize: itemSize)
            item.contentInsets = .init(top: 0, leading: 0, bottom: 0, trailing: 0)
            
            let groupSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0),
                                                   heightDimension: .estimated(210))
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: groupSize, subitem: item, count: 2)
            group.interItemSpacing = .fixed(16)
            
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 16
            section.contentInsets = .init(top: 16, leading: 16, bottom: 16, trailing: 16)
            return section
        }
        return layout
    }

    private func configureHeader() {
        headerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(headerView)
        
        // Gradient behind blur for richness
        headerGradient.colors = [
            UIColor.white.withAlphaComponent(0.04).cgColor,
            UIColor.clear.cgColor
        ]
        headerGradient.startPoint = CGPoint(x: 0.0, y: 0.0)
        headerGradient.endPoint = CGPoint(x: 1.0, y: 1.0)
        headerView.layer.addSublayer(headerGradient)
        
        headerBlur.translatesAutoresizingMaskIntoConstraints = false
        headerBlur.alpha = 0.6
        headerView.addSubview(headerBlur)
        
        greetingLabel.translatesAutoresizingMaskIntoConstraints = false
        greetingLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        greetingLabel.textColor = .white.withAlphaComponent(0.7)
        greetingLabel.text = greetingLine()
        headerView.addSubview(greetingLabel)
        
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "Your Moments"
        titleLabel.font = .systemFont(ofSize: 32, weight: .heavy)
        titleLabel.textColor = .white
        headerView.addSubview(titleLabel)
        
        searchButton.translatesAutoresizingMaskIntoConstraints = false
        searchButton.tintColor = .white
        let magnify = UIImage(systemName: "magnifyingglass")
        searchButton.setImage(magnify, for: .normal)
        searchButton.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        searchButton.layer.cornerRadius = 18
        searchButton.layer.shadowColor = UIColor.black.cgColor
        searchButton.layer.shadowOpacity = 0.25
        searchButton.layer.shadowRadius = 10
        searchButton.layer.shadowOffset = CGSize(width: 0, height: 6)
        searchButton.addTarget(self, action: #selector(openSearch), for: .touchUpInside)
        headerView.addSubview(searchButton)
        
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: view.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            
            headerBlur.topAnchor.constraint(equalTo: headerView.topAnchor),
            headerBlur.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            headerBlur.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            headerBlur.bottomAnchor.constraint(equalTo: headerView.bottomAnchor),

            greetingLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 6),
            greetingLabel.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 20),

            titleLabel.topAnchor.constraint(equalTo: greetingLabel.bottomAnchor, constant: 2),
            titleLabel.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 20),
            titleLabel.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -14),
            
            searchButton.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -20),
            searchButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            searchButton.widthAnchor.constraint(equalToConstant: 36),
            searchButton.heightAnchor.constraint(equalToConstant: 36)
        ])
    }

    private func configureAddButton() {
        addButton.translatesAutoresizingMaskIntoConstraints = false
        addButton.setTitle("New Moment", for: .normal)
        addButton.setImage(UIImage(systemName: "mic.fill"), for: .normal)
        addButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        addButton.tintColor = .white
        addButton.backgroundColor = .systemIndigo
        addButton.layer.cornerRadius = 28
        addButton.layer.shadowColor = UIColor.systemIndigo.cgColor
        addButton.layer.shadowOpacity = 0.45
        addButton.layer.shadowRadius = 18
        addButton.layer.shadowOffset = CGSize(width: 0, height: 8)
        addButton.imageEdgeInsets = UIEdgeInsets(top: 0, left: -8, bottom: 0, right: 0)
        addButton.addTarget(self, action: #selector(didTapAdd), for: .touchUpInside)
        view.addSubview(addButton)
        
        NSLayoutConstraint.activate([
            addButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            addButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            addButton.heightAnchor.constraint(equalToConstant: 56),
            addButton.widthAnchor.constraint(equalToConstant: 180)
        ])
    }
    
    private func configureEmptyState() {
        emptyStateView.translatesAutoresizingMaskIntoConstraints = false
        emptyStateView.isHidden = true
        view.addSubview(emptyStateView)
        
        let aura = AuraView()
        aura.translatesAutoresizingMaskIntoConstraints = false
        aura.applyState(.idle)
        
        let emptyTitle = UILabel()
        emptyTitle.translatesAutoresizingMaskIntoConstraints = false
        emptyTitle.text = "Your first moment awaits."
        emptyTitle.font = .systemFont(ofSize: 22, weight: .medium)
        emptyTitle.textColor = .white.withAlphaComponent(0.7)
        
        emptyStateView.addSubview(aura)
        emptyStateView.addSubview(emptyTitle)
        
        NSLayoutConstraint.activate([
            emptyStateView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyStateView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            
            aura.topAnchor.constraint(equalTo: emptyStateView.topAnchor),
            aura.centerXAnchor.constraint(equalTo: emptyStateView.centerXAnchor),
            aura.widthAnchor.constraint(equalToConstant: 200),
            aura.heightAnchor.constraint(equalToConstant: 200),
            
            emptyTitle.topAnchor.constraint(equalTo: aura.bottomAnchor, constant: 20),
            emptyTitle.centerXAnchor.constraint(equalTo: emptyStateView.centerXAnchor),
            emptyTitle.bottomAnchor.constraint(equalTo: emptyStateView.bottomAnchor)
        ])
    }
    
    private func configureSearchOverlay() {
        // Backdrop dim
        dimView.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        dimView.alpha = 0
        dimView.translatesAutoresizingMaskIntoConstraints = false
        dimView.isHidden = true
        let tapDim = UITapGestureRecognizer(target: self, action: #selector(closeSearchOverlay))
        dimView.addGestureRecognizer(tapDim)
        view.addSubview(dimView)
        
        // Overlay with search bar
        searchOverlay.translatesAutoresizingMaskIntoConstraints = false
        searchOverlay.alpha = 0
        searchOverlay.layer.cornerRadius = 18
        searchOverlay.clipsToBounds = true
        searchOverlay.isHidden = true
        view.addSubview(searchOverlay)
        
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.searchBarStyle = .minimal
        searchBar.placeholder = "Search moments"
        searchBar.tintColor = .white
        searchBar.barStyle = .black
        searchBar.showsCancelButton = true
        searchBar.delegate = self
        searchOverlay.contentView.addSubview(searchBar)
        
        NSLayoutConstraint.activate([
            dimView.topAnchor.constraint(equalTo: view.topAnchor),
            dimView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dimView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dimView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            searchOverlay.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 8),
            searchOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            searchOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            
            searchBar.topAnchor.constraint(equalTo: searchOverlay.topAnchor, constant: 6),
            searchBar.leadingAnchor.constraint(equalTo: searchOverlay.leadingAnchor, constant: 8),
            searchBar.trailingAnchor.constraint(equalTo: searchOverlay.trailingAnchor, constant: -8),
            searchBar.bottomAnchor.constraint(equalTo: searchOverlay.bottomAnchor, constant: -6),
            searchOverlay.heightAnchor.constraint(equalToConstant: 56)
        ])
    }
    
    private func observeNewEntry() {
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(handleNewEntrySaved(_:)),
                                               name: .NewEntrySaved,
                                               object: nil)
    }

    // MARK: - Data
    private func configureDataSource() {
        let cellRegistration = UICollectionView.CellRegistration<TimelineCell, JournalEntry.ID> { [weak self] (cell, _, entryId) in
            guard let self = self, let entry = self.viewModel.entry(for: entryId) else { return }
            cell.configure(with: entry)
        }
        
        dataSource = UICollectionViewDiffableDataSource<Int, JournalEntry.ID>(collectionView: collectionView) {
            (collectionView, indexPath, entryId) -> UICollectionViewCell? in
            return collectionView.dequeueConfiguredReusableCell(using: cellRegistration, for: indexPath, item: entryId)
        }
    }
    
    private func bindViewModel() {
        viewModel.didUpdate = { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                self.applySnapshot()
                self.updateEmptyState()
                if self.shouldScrollToTopOnNextUpdate {
                    self.shouldScrollToTopOnNextUpdate = false
                    self.scrollToTop()
                }
            }
        }
    }
    
    private func applySnapshot() {
        var snapshot = NSDiffableDataSourceSnapshot<Int, JournalEntry.ID>()
        snapshot.appendSections([0])
        let ids: [JournalEntry.ID]
        if isSearching {
            ids = filteredIDs
        } else {
            ids = viewModel.entries.map { $0.id }
        }
        snapshot.appendItems(ids)
        dataSource.apply(snapshot, animatingDifferences: true)
    }
    
    private func updateEmptyState() {
        let isEmpty = (isSearching ? filteredIDs.isEmpty : viewModel.entries.isEmpty)
        emptyStateView.isHidden = !isEmpty
    }

    private func scrollToTop() {
        let topY = -collectionView.adjustedContentInset.top
        collectionView.setContentOffset(CGPoint(x: 0, y: topY), animated: true)
    }
    
    // MARK: - Celebration (after save)
    @objc private func handleNewEntrySaved(_ note: Notification) {
        shouldScrollToTopOnNextUpdate = true
        viewModel.fetchEntries()
        fireHeaderCelebration()
    }
    
    private func fireHeaderCelebration() {
        // Small sparkle line just under the header title.
        headerEmitter?.removeFromSuperlayer()
        
        let emitter = CAEmitterLayer()
        let originY = headerView.frame.maxY + 4
        emitter.emitterPosition = CGPoint(x: view.bounds.midX, y: originY)
        emitter.emitterSize = CGSize(width: view.bounds.width * 0.55, height: 2)
        emitter.emitterShape = .line
        emitter.zPosition = 20
        
        func cell(_ color: UIColor) -> CAEmitterCell {
            let c = CAEmitterCell()
            c.birthRate = 6
            c.lifetime = 1.1
            c.velocity = 130
            c.velocityRange = 40
            c.emissionRange = .pi
            c.scale = 0.10
            c.scaleRange = 0.06
            c.alphaSpeed = -0.8
            c.color = color.cgColor
            c.contents = UIImage(systemName: "circle.fill")?.cgImage
            return c
        }
        emitter.emitterCells = [
            cell(.systemIndigo),
            cell(.systemPurple),
            cell(.white.withAlphaComponent(0.8))
        ]
        view.layer.addSublayer(emitter)
        headerEmitter = emitter
        
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            emitter.birthRate = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                emitter.removeFromSuperlayer()
            }
        }
    }
    
    // MARK: - Actions & Helpers
    @objc private func didTapAdd() {
        let vc = VoiceCaptureViewController()
        vc.modalPresentationStyle = .fullScreen
        vc.modalTransitionStyle = .coverVertical
        present(vc, animated: true)
    }
    
    @objc private func openSearch() {
        // Show overlay
        dimView.isHidden = false
        searchOverlay.isHidden = false
        searchOverlay.transform = CGAffineTransform(translationX: 0, y: -8).scaledBy(x: 0.98, y: 0.98)
        UIView.animate(withDuration: 0.22) {
            self.dimView.alpha = 1
            self.searchOverlay.alpha = 1
            self.searchOverlay.transform = .identity
        } completion: { _ in
            self.searchBar.becomeFirstResponder()
        }
    }
    
    @objc private func closeSearchOverlay() {
        view.endEditing(true)
        UIView.animate(withDuration: 0.22, animations: {
            self.dimView.alpha = 0
            self.searchOverlay.alpha = 0
            self.searchOverlay.transform = CGAffineTransform(translationX: 0, y: -8).scaledBy(x: 0.98, y: 0.98)
        }, completion: { _ in
            self.dimView.isHidden = true
            self.searchOverlay.isHidden = true
            self.searchOverlay.transform = .identity
        })
    }

    private func greetingLine() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Welcome back"
        }
    }
}

// MARK: - UISearchBarDelegate
extension TimelineViewController: UISearchBarDelegate {
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        isSearching = true
        applySnapshot()
    }
    
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            filteredIDs = viewModel.entries.map { $0.id }
        } else {
            let results = viewModel.entries.filter {
                $0.title.localizedCaseInsensitiveContains(query) ||
                $0.content.localizedCaseInsensitiveContains(query)
            }
            filteredIDs = results.map { $0.id }
        }
        applySnapshot()
        updateEmptyState()
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        isSearching = false
        filteredIDs.removeAll()
        searchBar.resignFirstResponder()
        searchBar.text = nil
        applySnapshot()
        updateEmptyState()
        closeSearchOverlay()
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}

// MARK: - UICollectionViewDelegate
extension TimelineViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        // Haptic tap
        UISelectionFeedbackGenerator().selectionChanged()
        
        // Resolve the entry for this index
        guard let entryId = dataSource.itemIdentifier(for: indexPath),
              let entry = viewModel.entry(for: entryId) else { return }
        
        // If the search overlay is open, close it so it doesn’t cover the detail
        if !searchOverlay.isHidden || !dimView.isHidden {
            closeSearchOverlay()
        }
        
        // Present the premium detail view (dark, over-fullscreen with cross-dissolve)
        DispatchQueue.main.async {
            let detailVC = EntryDetailViewController(entry: entry)
            detailVC.overrideUserInterfaceStyle = .dark
            detailVC.modalPresentationStyle = .overFullScreen
            detailVC.modalTransitionStyle = .crossDissolve
            self.present(detailVC, animated: true)
        }
    }
    
    // Long‑press context menu for Delete / Share / Copy
    func collectionView(_ collectionView: UICollectionView,
                        contextMenuConfigurationForItemAt indexPath: IndexPath,
                        point: CGPoint) -> UIContextMenuConfiguration? {
        guard let entryId = dataSource.itemIdentifier(for: indexPath),
              let entry = viewModel.entry(for: entryId) else { return nil }
        
        return UIContextMenuConfiguration(identifier: entryId as NSCopying, previewProvider: nil) { _ in
            let delete = UIAction(title: "Delete",
                                  image: UIImage(systemName: "trash"),
                                  attributes: .destructive) { [weak self] _ in
                self?.confirmDelete(entry: entry)
            }
            let share = UIAction(title: "Share",
                                 image: UIImage(systemName: "square.and.arrow.up")) { [weak self] _ in
                self?.share(entry: entry)
            }
            let copy = UIAction(title: "Copy Text",
                                image: UIImage(systemName: "doc.on.doc")) { _ in
                UIPasteboard.general.string = "\(entry.title)\n\n\(entry.content)"
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            return UIMenu(children: [delete, share, copy])
        }
    }
}

// MARK: - Delete / Share helpers
private extension TimelineViewController {
    func confirmDelete(entry: JournalEntry) {
        let alert = UIAlertController(title: "Delete Moment?",
                                      message: "This will remove the moment from your timeline.",
                                      preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            guard let self else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            self.viewModel.deleteEntry(entry) // Assumes your ViewModel exposes this
            // ViewModel.didUpdate will refresh the snapshot
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        // iPad popover anchor fallback
        if let pop = alert.popoverPresentationController, let view = self.view {
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        }
        present(alert, animated: true)
    }
    
    func share(entry: JournalEntry) {
        let text = "\(entry.title)\n\n\(entry.content)"
        let av = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        av.popoverPresentationController?.sourceView = self.view
        present(av, animated: true)
    }
}
