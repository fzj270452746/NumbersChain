import Foundation

final class NumaStore {
    private let fm = FileManager.default
    private let progressFile = "NumaProgress.v1.json"
    private let prefsKey = "NumaPrefs.v1"

    struct Prefs: Codable {
        var musicOn: Bool
        var sfxOn: Bool
        var hapticOn: Bool
    }

    func loadProgress() -> NumaProgress {
        guard let url = docURL()?.appendingPathComponent(progressFile),
              let data = try? Data(contentsOf: url),
              let value = try? JSONDecoder().decode(NumaProgress.self, from: data) else {
            return NumaProgress(unlockedStage: 1, bestByStage: [:], endlessBest: 0)
        }
        return value
    }

    func saveProgress(_ value: NumaProgress) {
        guard let url = docURL()?.appendingPathComponent(progressFile),
              let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url)
    }

    func loadPrefs() -> Prefs {
        guard let raw = UserDefaults.standard.data(forKey: prefsKey),
              let value = try? JSONDecoder().decode(Prefs.self, from: raw) else {
            return Prefs(musicOn: true, sfxOn: true, hapticOn: true)
        }
        return value
    }

    func savePrefs(_ prefs: Prefs) {
        guard let data = try? JSONEncoder().encode(prefs) else { return }
        UserDefaults.standard.set(data, forKey: prefsKey)
    }

    private func docURL() -> URL? {
        fm.urls(for: .documentDirectory, in: .userDomainMask).first
    }
}

