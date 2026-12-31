import AVFoundation

/// Short effects that mix with the user's own music and respect the silent switch.
enum Sounds {
    enum Effect: String, CaseIterable { case snap, finish }

    private static var players: [Effect: AVAudioPlayer] = [:]

    static func prepare() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for effect in Effect.allCases where players[effect] == nil {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") else { continue }
            players[effect] = try? AVAudioPlayer(contentsOf: url)
            players[effect]?.prepareToPlay()
        }
    }

    static func play(_ effect: Effect) {
        guard UserDefaults.standard.bool(forKey: "sounds"), let player = players[effect] else { return }
        player.currentTime = 0
        player.play()
    }
}
