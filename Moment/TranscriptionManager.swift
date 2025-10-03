import Foundation
import Speech
import AVFoundation

protocol TranscriptionManagerDelegate: AnyObject {
    func transcriptionManager(_ manager: TranscriptionManager, didUpdatePartial text: String)
    func transcriptionManager(_ manager: TranscriptionManager, didFinishFinal text: String)
    func transcriptionManager(_ manager: TranscriptionManager, didFail error: Error)
    func transcriptionManagerDidChangeAvailability(_ manager: TranscriptionManager, available: Bool)
}

final class TranscriptionManager: NSObject, SFSpeechRecognizerDelegate {
    
    enum InternalState {
        case idle, starting, running, finishing, finished, canceled, failed
    }
    
    weak var delegate: TranscriptionManagerDelegate?
    
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    
    private(set) var state: InternalState = .idle
    private var sessionConfigured = false
    
    // MARK: Permissions
    static func requestPermissions(_ completion: @escaping (Bool)->Void) {
        AVAudioSession.sharedInstance().requestRecordPermission { mic in
            guard mic else { completion(false); return }
            SFSpeechRecognizer.requestAuthorization { auth in
                DispatchQueue.main.async { completion(auth == .authorized) }
            }
        }
    }
    
    // MARK: Start
    func start() {
        guard state == .idle || state == .finished || state == .canceled else { return }
        state = .starting
        tearDownRecognition()
        
        do {
            try configureSessionIfNeeded()
        } catch {
            state = .failed
            delegate?.transcriptionManager(self, didFail: error)
            return
        }
        
        request = SFSpeechAudioBufferRecognitionRequest()
        request?.shouldReportPartialResults = true
        request?.requiresOnDeviceRecognition = false
        
        guard let recognizer, recognizer.isAvailable, let request else {
            state = .failed
            delegate?.transcriptionManager(self,
                                           didFail: NSError(domain: "Transcription",
                                                            code: -100,
                                                            userInfo: [NSLocalizedDescriptionKey: "Recognizer unavailable"]))
            return
        }
        
        let input = audioEngine.inputNode
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: nil) { [weak self] buffer, _ in
            self?.request?.append(buffer)
        }
        
        audioEngine.prepare()
        do { try audioEngine.start() } catch {
            state = .failed
            delegate?.transcriptionManager(self, didFail: error)
            input.removeTap(onBus: 0)
            return
        }
        
        state = .running
        
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            if let result {
                let text = result.bestTranscription.formattedString
                if result.isFinal {
                    self.state = .finished
                    self.delegate?.transcriptionManager(self, didFinishFinal: text)
                    self.cleanStop()
                } else {
                    self.delegate?.transcriptionManager(self, didUpdatePartial: text)
                }
            } else if let error {
                if self.state != .canceled {
                    self.state = .failed
                    self.delegate?.transcriptionManager(self, didFail: error)
                }
                self.cleanStop()
            }
        }
    }
    
    // Graceful finish (wait briefly for final)
    func finish() {
        guard state == .running else { return }
        state = .finishing
        request?.endAudio()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self else { return }
            if self.state == .finishing {
                self.state = .finished
                self.cleanStop()
            }
        }
    }
    
    func cancel() {
        guard state == .running || state == .finishing || state == .starting else { return }
        state = .canceled
        request?.endAudio()
        task?.cancel()
        cleanStop()
    }
    
    private func cleanStop() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request = nil
        task = nil
    }
    
    private func tearDownRecognition() {
        task?.cancel()
        cleanStop()
        state = .idle
    }
    
    private func configureSessionIfNeeded() throws {
        guard !sessionConfigured else { return }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord,
                                mode: .measurement,
                                options: [.duckOthers, .allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker])
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        sessionConfigured = true
    }
    
    // MARK: Availability
    func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        delegate?.transcriptionManagerDidChangeAvailability(self, available: available)
    }
}
