import Foundation

enum NumaSuit: String, CaseIterable, Codable {
    case dots
    case bamb
    case zi
}

struct NumaTile: Codable, Hashable {
    let id: UUID
    let suit: NumaSuit
    let value: Int
    let isFa: Bool

    init(suit: NumaSuit, value: Int, isFa: Bool = false) {
        self.id = UUID()
        self.suit = suit
        self.value = value
        self.isFa = isFa
    }

    var assetName: String {
        if isFa { return "CNum-green-fa" }
        switch suit {
        case .dots: return "CNum-dots-\(value)"
        case .bamb: return "CNum-bamb-\(value)"
        case .zi: return "CNum-zi-\(value)"
        }
    }
}

struct NumaBoard: Codable {
    let rows: Int
    let cols: Int
    var grid: [[NumaTile?]]
}

struct NumaRoundState: Codable {
    var board: NumaBoard
    var score: Int
    var combo: Int
    var fever: Int
    var movesLeft: Int
    var bestChain: Int
    var target: Int
    var deadlockCount: Int
    var finished: Bool
    var won: Bool
}

struct NumaStage: Codable {
    let id: Int
    let title: String
    let target: Int
    let moves: Int
}

struct NumaProgress: Codable {
    var unlockedStage: Int
    var bestByStage: [Int: Int]
    var endlessBest: Int
}

enum NumaEndlessRule: String, Codable, CaseIterable {
    case tripletOnly
    case sameSuitSeqOrTriplet
    case wildFaSeqOrTriplet

    var title: String {
        switch self {
        case .tripletOnly: return "Triplet Only"
        case .sameSuitSeqOrTriplet: return "Same Suit Seq/Triplet"
        case .wildFaSeqOrTriplet: return "Fa Wildcard Seq/Triplet"
        }
    }

    var subtitle: String {
        switch self {
        case .tripletOnly:
            return "Only 3+ identical tiles can clear."
        case .sameSuitSeqOrTriplet:
            return "Only same-suit sequences or triplets can clear."
        case .wildFaSeqOrTriplet:
            return "Same-suit sequences/triplets, and 發 can replace any tile."
        }
    }
}
