import UIKit
import AVFoundation
import QuartzCore

final class VoiceCaptureViewController: UIViewController {

    // MARK: - UI Elements
    private let auraView = AuraView()
    private let transcriptionLabel = UILabel()
    private let promptLabel = UILabel()
    private let stopButton = UIButton(type: .system)
    private let saveButton = UIButton(type: .system)
    private let discardButton = UIButton(type: .system)
    private let timeLabel = UILabel()
    private let closeButton = UIButton(type: .system)
    private let saveSpinner = UIActivityIndicatorView(style: .medium)
    
    // Subtle processing hint while finishing
    private let wrapUpStack = UIStackView()
    private let wrapUpSpinner = UIActivityIndicatorView(style: .large)
    private let wrapUpLabel = UILabel()

    // MARK: - State & Logic
    private enum State { case idle, recording(start: Date), finishing, review }
    private var state: State = .idle { didSet { updateUI(for: state, oldState: oldValue) } }
    
    private let transcriptionManager = TranscriptionManager()
    private let voiceProcessor = VoiceProcessor()
    
    private var durationTimer: Timer?
    private var finishingTimeoutTimer: Timer?
    private var averageAmplitude: CGFloat = 0.0
    private let feedbackGenerator = UIImpactFeedbackGenerator(style: .medium)
    
    private var currentTranscription: String = ""
    private var lastSilence: Date?
    private let autoSmartPause = true

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        setupDelegates()
        feedbackGenerator.prepare()
        state = .idle
    }
    
    deinit {
        durationTimer?.invalidate()
        finishingTimeoutTimer?.invalidate()
    }
    
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    private func setupDelegates() {
        transcriptionManager.delegate = self
        voiceProcessor.delegate = self
    }

    private func setupViews() {
        view.backgroundColor = UIColor(red: 0.05, green: 0.03, blue: 0.1, alpha: 1.0)

        auraView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(auraView)

        transcriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        transcriptionLabel.font = .systemFont(ofSize: 28, weight: .medium)
        transcriptionLabel.textColor = .white.withAlphaComponent(0.9)
        transcriptionLabel.textAlignment = .center
        transcriptionLabel.numberOfLines = 0
        view.addSubview(transcriptionLabel)

        promptLabel.translatesAutoresizingMaskIntoConstraints = false
        promptLabel.font = .systemFont(ofSize: 17, weight: .regular)
        promptLabel.textColor = .white.withAlphaComponent(0.5)
        promptLabel.text = "Tap anywhere to begin"
        view.addSubview(promptLabel)

        stopButton.translatesAutoresizingMaskIntoConstraints = false
        stopButton.setTitle("Stop", for: .normal)
        stopButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        stopButton.tintColor = .white
        stopButton.backgroundColor = .white.withAlphaComponent(0.15)
        stopButton.layer.cornerRadius = 22
        stopButton.addTarget(self, action: #selector(stopTapped), for: .touchUpInside)
        view.addSubview(stopButton)
        
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        timeLabel.font = .monospacedDigitSystemFont(ofSize: 15, weight: .semibold)
        timeLabel.textColor = .white.withAlphaComponent(0.6)
        view.addSubview(timeLabel)

        saveButton.translatesAutoresizingMaskIntoConstraints = false
        saveButton.setImage(UIImage(systemName: "checkmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .bold)), for: .normal)
        saveButton.tintColor = .white
        saveButton.backgroundColor = .systemGreen.withAlphaComponent(0.3)
        saveButton.layer.cornerRadius = 35
        saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        view.addSubview(saveButton)

        discardButton.translatesAutoresizingMaskIntoConstraints = false
        discardButton.setImage(UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .bold)), for: .normal)
        discardButton.tintColor = .white
        discardButton.backgroundColor = .white.withAlphaComponent(0.15)
        discardButton.layer.cornerRadius = 35
        discardButton.addTarget(self, action: #selector(discardTapped), for: .touchUpInside)
        view.addSubview(discardButton)
        
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)), for: .normal)
        closeButton.tintColor = .white.withAlphaComponent(0.4)
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        view.addSubview(closeButton)

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(backgroundTapped))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)

        // Spinner inside save button
        saveSpinner.hidesWhenStopped = true
        saveSpinner.translatesAutoresizingMaskIntoConstraints = false
        saveButton.addSubview(saveSpinner)
        
        // Wrap-up subtle processing UI
        wrapUpStack.axis = .vertical
        wrapUpStack.alignment = .center
        wrapUpStack.spacing = 10
        wrapUpStack.translatesAutoresizingMaskIntoConstraints = false
        wrapUpSpinner.hidesWhenStopped = false
        wrapUpLabel.text = "Wrapping up…"
        wrapUpLabel.textColor = .white.withAlphaComponent(0.8)
        wrapUpLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        wrapUpStack.addArrangedSubview(wrapUpSpinner)
        wrapUpStack.addArrangedSubview(wrapUpLabel)
        wrapUpStack.alpha = 0
        view.addSubview(wrapUpStack)

        NSLayoutConstraint.activate([
            auraView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            auraView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            auraView.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 1.5),
            auraView.heightAnchor.constraint(equalTo: auraView.widthAnchor),

            transcriptionLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            transcriptionLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            transcriptionLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),

            wrapUpStack.topAnchor.constraint(equalTo: transcriptionLabel.bottomAnchor, constant: 16),
            wrapUpStack.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            promptLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -40),
            promptLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            stopButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -40),
            stopButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stopButton.widthAnchor.constraint(equalToConstant: 120),
            stopButton.heightAnchor.constraint(equalToConstant: 44),
            
            timeLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            timeLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            closeButton.widthAnchor.constraint(equalToConstant: 44),
            closeButton.heightAnchor.constraint(equalToConstant: 44),

            discardButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -50),
            discardButton.trailingAnchor.constraint(equalTo: view.centerXAnchor, constant: -20),
            discardButton.widthAnchor.constraint(equalToConstant: 70),
            discardButton.heightAnchor.constraint(equalToConstant: 70),

            saveButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -50),
            saveButton.leadingAnchor.constraint(equalTo: view.centerXAnchor, constant: 20),
            saveButton.widthAnchor.constraint(equalToConstant: 70),
            saveButton.heightAnchor.constraint(equalToConstant: 70),

            saveSpinner.centerXAnchor.constraint(equalTo: saveButton.centerXAnchor),
            saveSpinner.centerYAnchor.constraint(equalTo: saveButton.centerYAnchor)
        ])
    }

    // MARK: - State Management
    private func updateUI(for state: State, oldState: State) {
        let isIdle: Bool
        let isRecording: Bool
        let isFinishing: Bool
        let isReview: Bool
        switch state {
        case .idle:      isIdle = true;  isRecording = false; isFinishing = false; isReview = false
        case .recording: isIdle = false; isRecording = true;  isFinishing = false; isReview = false
        case .finishing: isIdle = false; isRecording = false; isFinishing = true;  isReview = false
        case .review:    isIdle = false; isRecording = false; isFinishing = false; isReview = true
        }

        UIView.animate(withDuration: 0.35) {
            self.promptLabel.alpha = isIdle ? 1.0 : 0.0
            self.stopButton.alpha = isRecording ? 1.0 : 0.0
            self.timeLabel.alpha = isRecording ? 1.0 : 0.0
            
            self.saveButton.alpha = isReview ? 1.0 : 0.0
            self.discardButton.alpha = isReview ? 1.0 : 0.0
            
            self.wrapUpStack.alpha = isFinishing ? 1.0 : 0.0
        }
        
        switch state {
        case .idle:
            auraView.applyState(.idle)
            wrapUpSpinner.stopAnimating()
            transcriptionLabel.text = ""
            timeLabel.text = ""
        case .recording:
            auraView.applyState(.recording(amplitude: 0))
            wrapUpSpinner.stopAnimating()
        case .finishing:
            auraView.applyState(.finishing)
            wrapUpSpinner.startAnimating()
        case .review:
            auraView.applyState(.recording(amplitude: self.averageAmplitude))
            wrapUpSpinner.stopAnimating()
            feedbackGenerator.impactOccurred()
        }
    }

    // MARK: - Actions
    @objc private func backgroundTapped() {
        if case .idle = state {
            startCapture()
        }
    }
    
    @objc private func stopTapped() {
        if case .recording = state {
            finishCapture()
        }
    }

    private func startCapture() {
        TranscriptionManager.requestPermissions { [weak self] granted in
            guard let self = self else { return }
            DispatchQueue.main.async {
                guard granted else { self.presentPermissionAlert(); return }
                
                // Make sure the audio session is ready on the very first run.
                do {
                    let session = AVAudioSession.sharedInstance()
                    try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .allowBluetooth])
                    try session.setActive(true, options: [])
                } catch {
                    self.presentAlert(title: "Audio Error", message: "Couldn’t start the microphone. Please try again.")
                    return
                }
                
                self.currentTranscription = ""
                self.transcriptionLabel.text = ""
                self.state = .recording(start: Date())
                self.voiceProcessor.start()
                self.transcriptionManager.start()
                self.startDurationTimer()
                self.feedbackGenerator.impactOccurred()
            }
        }
    }

    private func finishCapture() {
        if case .recording = state {
            state = .finishing
            voiceProcessor.stop()               // end raw capture
            transcriptionManager.finish()       // request final transcription
            stopDurationTimer()
            feedbackGenerator.impactOccurred()
            
            // Safety net: if final text takes too long (first-run edge), force review.
            finishingTimeoutTimer?.invalidate()
            finishingTimeoutTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
                guard let self = self else { return }
                if case .finishing = self.state {
                    if self.currentTranscription.isEmpty {
                        self.currentTranscription = self.transcriptionLabel.text ?? ""
                    }
                    self.state = .review
                }
            }
        }
    }

    @objc private func saveTapped() {
        guard !currentTranscription.isEmpty else { return }
        let enriched = EntryEnrichment.enrich(text: currentTranscription)
        let cleaned = enriched.cleanedText
        
        // UI: lock, show spinner, play subtle celebration now
        saveButton.isEnabled = false
        discardButton.isEnabled = false
        saveSpinner.startAnimating()
        fireSaveCelebration()
        
        TitleGenerator.generateTitleAsync(from: cleaned, timeout: 1.2) { title in
            let finalTitle = title.isEmpty ? TitleGenerator.generateTitle(from: cleaned) : title
            let entry = JournalEntry(title: finalTitle, content: cleaned)
            
            FirebaseManager.shared.saveEntry(entry) { _ in
                NotificationCenter.default.post(name: .NewEntrySaved, object: nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
                    self.dismiss(animated: true)
                }
            }
        }
    }

    @objc private func discardTapped() { animateOutAndReset() }
    @objc private func closeTapped() { if case .recording = state { finishCapture() }; dismiss(animated: true) }
    
    private func animateOutAndReset() {
        UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.9, initialSpringVelocity: 0, options: .curveEaseIn, animations: {
            self.transcriptionLabel.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
            self.transcriptionLabel.alpha = 0
            self.auraView.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
            self.auraView.alpha = 0
        }) { _ in
            self.transcriptionLabel.transform = .identity
            self.transcriptionLabel.alpha = 1.0
            self.auraView.transform = .identity
            self.auraView.alpha = 1.0
            self.state = .idle
        }
    }
    
    private func presentPermissionAlert() {
        presentAlert(title: "Permissions Needed", message: "Enable Microphone & Speech Recognition in Settings.")
    }
    
    private func presentAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Timers
    private func startDurationTimer() {
        durationTimer?.invalidate()
        durationTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if case .recording(let startTime) = self.state {
                let elapsed = Int(Date().timeIntervalSince(startTime))
                self.timeLabel.text = String(format: "%02d:%02d", elapsed / 60, elapsed % 60)
            }
        }
    }
    private func stopDurationTimer() { durationTimer?.invalidate(); durationTimer = nil }
    
    // MARK: - Celebration
    private func fireSaveCelebration() {
        let emitter = CAEmitterLayer()
        let buttonCenter = CGPoint(x: saveButton.frame.midX, y: saveButton.frame.minY - 8)
        let converted = view.layer.convert(buttonCenter, from: saveButton.layer)
        emitter.emitterPosition = converted
        emitter.emitterShape = .point
        emitter.zPosition = 30
        
        func cell(_ color: UIColor) -> CAEmitterCell {
            let c = CAEmitterCell()
            c.birthRate = 60
            c.lifetime = 1.0
            c.velocity = 180
            c.velocityRange = 80
            c.emissionRange = .pi * 2
            c.scale = 0.10
            c.scaleRange = 0.06
            c.alphaSpeed = -1.2
            c.color = color.cgColor
            c.contents = UIImage(systemName: "circle.fill")?.cgImage
            return c
        }
        emitter.emitterCells = [cell(.systemGreen), cell(.systemIndigo), cell(.white.withAlphaComponent(0.9))]
        view.layer.addSublayer(emitter)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            emitter.birthRate = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                emitter.removeFromSuperlayer()
            }
        }
    }
}

// MARK: - Delegates
extension VoiceCaptureViewController: TranscriptionManagerDelegate {
    func transcriptionManager(_ manager: TranscriptionManager, didUpdatePartial text: String) {
        currentTranscription = text
        transcriptionLabel.text = text
        
        // If we're already finishing (silence auto-stop), promote to review quickly on meaningful text.
        if case .finishing = state, text.count > 12 {
            // Small delay to let finalization attempt happen; then ensure review anyway.
            finishingTimeoutTimer?.invalidate()
            finishingTimeoutTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: false) { [weak self] _ in
                guard let self = self, case .finishing = self.state else { return }
                self.state = .review
            }
        }
    }
    func transcriptionManager(_ manager: TranscriptionManager, didFinishFinal text: String) {
        finishingTimeoutTimer?.invalidate()
        currentTranscription = text
        transcriptionLabel.text = text
        state = .review
    }
    func transcriptionManager(_ manager: TranscriptionManager, didFail error: Error) {
        finishingTimeoutTimer?.invalidate()
        if !currentTranscription.isEmpty { state = .review } else { animateOutAndReset() }
    }
    func transcriptionManagerDidChangeAvailability(_ manager: TranscriptionManager, available: Bool) {}
}

extension VoiceCaptureViewController: VoiceProcessorDelegate {
    func voiceProcessor(_ processor: VoiceProcessor, didUpdatePower linearLevel: CGFloat) {
        let smoothing: CGFloat = 0.2
        averageAmplitude = (smoothing * linearLevel) + ((1 - smoothing) * averageAmplitude)
        if case .recording = state {
            auraView.applyState(.recording(amplitude: averageAmplitude))
        }
    }
    func voiceProcessorDidStart(_ processor: VoiceProcessor) {}
    func voiceProcessor(_ processor: VoiceProcessor, didFinishRecording url: URL) {}
    func voiceProcessor(_ processor: VoiceProcessor, didFail error: Error) { animateOutAndReset() }
    func voiceProcessorDetectedSilence(_ processor: VoiceProcessor) {
        guard autoSmartPause, case .recording = state else { return }
        finishCapture()
    }
}
