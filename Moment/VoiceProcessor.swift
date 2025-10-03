import Foundation
import AVFoundation

protocol VoiceProcessorDelegate: AnyObject {
    func voiceProcessorDidStart(_ processor: VoiceProcessor)
    func voiceProcessor(_ processor: VoiceProcessor, didFinishRecording url: URL)
    func voiceProcessor(_ processor: VoiceProcessor, didFail error: Error)
    func voiceProcessorDetectedSilence(_ processor: VoiceProcessor)
    func voiceProcessor(_ processor: VoiceProcessor, didUpdatePower linearLevel: CGFloat)
}

final class VoiceProcessor: NSObject, AVAudioRecorderDelegate {
    weak var delegate: VoiceProcessorDelegate?
    
    private var recorder: AVAudioRecorder?
    private var fileURL: URL?
    private var meterTimer: Timer?
    private var silenceWindowStart: Date?
    
    private let silenceThresholdDB: Float = -50
    private let silenceDuration: TimeInterval = 2.0
    private let meterInterval: TimeInterval = 0.18
    
    func start() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .allowBluetooth])
            try session.setActive(true, options: [])
        } catch {
            delegate?.voiceProcessor(self, didFail: error)
            return
        }
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16_000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + ".m4a")
        do {
            recorder = try AVAudioRecorder(url: fileURL!, settings: settings)
            recorder?.delegate = self
            recorder?.isMeteringEnabled = true
            recorder?.record()
            startMetering()
            delegate?.voiceProcessorDidStart(self)
        } catch {
            delegate?.voiceProcessor(self, didFail: error)
        }
    }
    
    func stop() {
        guard let r = recorder else { cleanup(); return }
        r.stop()
        cleanup()
    }
    
    func cancel() {
        recorder?.stop()
        if let url = fileURL { try? FileManager.default.removeItem(at: url) }
        cleanup()
    }
    
    private func startMetering() {
        cleanup()
        meterTimer = Timer.scheduledTimer(withTimeInterval: meterInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }
    
    private func tick() {
        guard let r = recorder else { return }
        r.updateMeters()
        let avg = r.averagePower(forChannel: 0)
        let linear = pow(10, avg / 20)
        delegate?.voiceProcessor(self, didUpdatePower: CGFloat(max(0, min(1, linear))))
        
        if avg < silenceThresholdDB {
            if silenceWindowStart == nil {
                silenceWindowStart = Date()
            } else if let start = silenceWindowStart,
                      Date().timeIntervalSince(start) > silenceDuration {
                // Let the controller decide when to stop to avoid double-stop races.
                delegate?.voiceProcessorDetectedSilence(self)
                silenceWindowStart = nil
            }
        } else {
            silenceWindowStart = nil
        }
    }
    
    private func cleanup() {
        meterTimer?.invalidate()
        meterTimer = nil
        silenceWindowStart = nil
    }
    
    // MARK: Delegate
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if flag, let url = fileURL {
            delegate?.voiceProcessor(self, didFinishRecording: url)
        }
    }
}
