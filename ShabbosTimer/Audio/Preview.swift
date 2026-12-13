import AVFoundation

@MainActor final class Preview: NSObject, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    var isPlaying: Bool { player?.isPlaying == true }

    func play() throws {
        guard let url = Bundle.main.url(forResource: "Shalom", withExtension: "wav") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let sound = try AVAudioPlayer(contentsOf: url)
        sound.delegate = self
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
        try session.setActive(true)
        guard sound.play() else {
            try? session.setActive(false)
            throw CocoaError(.fileReadUnknown)
        }
        player = sound
    }

    func stop() {
        guard let player else { return }
        player.stop()
        self.player = nil
        try? AVAudioSession.sharedInstance().setActive(false)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finished = ObjectIdentifier(player)
        Task { @MainActor in
            if let current = self.player, ObjectIdentifier(current) == finished { self.stop() }
        }
    }
}
