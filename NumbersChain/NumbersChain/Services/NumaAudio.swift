import AVFoundation
import UIKit

enum NumaSound: String, CaseIterable {
    case tap
    case chain
    case blast
    case win
    case fail
}

final class NumaAudio {
    private var players: [NumaSound: AVAudioPlayer] = [:]
    private let hit = UIImpactFeedbackGenerator(style: .light)

    init() {
        hit.prepare()
        NumaSound.allCases.forEach { sound in
            if let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav") {
                players[sound] = try? AVAudioPlayer(contentsOf: url)
                players[sound]?.prepareToPlay()
            }
        }
    }

    func play(_ sound: NumaSound) {
        guard let p = players[sound] else { return }
        p.currentTime = 0
        p.play()
    }

    func haptic() { hit.impactOccurred() }
}

