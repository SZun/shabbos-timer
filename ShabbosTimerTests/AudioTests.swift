import XCTest
import AVFoundation
@testable import ShabbosTimer

final class AudioTests: XCTestCase {
    @MainActor func testThirtySecondPreview() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "Shalom", withExtension: "wav"))
        let file = try AVAudioFile(forReading: url)
        XCTAssertEqual(Double(file.length)/file.fileFormat.sampleRate, 30, accuracy: 0.001)
        let preview = Preview()
        try preview.play()
        XCTAssertTrue(preview.isPlaying)
        XCTAssertEqual(AVAudioSession.sharedInstance().category, .playback)
        preview.stop()
        XCTAssertFalse(preview.isPlaying)
    }
}
