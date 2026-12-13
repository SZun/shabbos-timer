import AVFoundation

@MainActor final class Preview {
    private var player: AVAudioPlayer?
    var isPlaying: Bool { player?.isPlaying == true }

    func play() throws {
        guard let url = Bundle.main.url(forResource: "Shalom", withExtension: "wav") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let sound = try AVAudioPlayer(contentsOf: url)
        guard sound.play() else { throw CocoaError(.fileReadUnknown) }
        player = sound
    }

    func stop() {
        player?.stop()
        player = nil
    }
}
