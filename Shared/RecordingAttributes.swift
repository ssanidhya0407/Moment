
import ActivityKit

struct RecordingAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var isRecording: Bool
        var elapsedSeconds: Int
    }
    var title: String
}
