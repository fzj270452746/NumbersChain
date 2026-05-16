import UIKit

struct NumaPalette {
    struct Bg {
        static let top = UIColor(red: 0.08, green: 0.04, blue: 0.12, alpha: 1)
        static let bottom = UIColor(red: 0.16, green: 0.06, blue: 0.20, alpha: 1)
        static let panel = UIColor(red: 0.13, green: 0.08, blue: 0.18, alpha: 0.92)
        static let mask = UIColor(white: 0.0, alpha: 0.45)
    }

    struct Ink {
        static let primary = UIColor(red: 0.97, green: 0.93, blue: 1.0, alpha: 1)
        static let secondary = UIColor(red: 0.88, green: 0.76, blue: 0.93, alpha: 1)
    }

    struct Accent {
        static let pink = UIColor(red: 1.0, green: 0.31, blue: 0.85, alpha: 1)
        static let lime = UIColor(red: 0.72, green: 1.0, blue: 0.24, alpha: 1)
        static let gold = UIColor(red: 1.0, green: 0.72, blue: 0.3, alpha: 1)
        static let cyan = UIColor(red: 0.42, green: 0.96, blue: 1.0, alpha: 1)
    }
}

final class NumaTypography {
    static let shared = NumaTypography()
    private init() {}

    func display() -> UIFont { UIFont.systemFont(ofSize: 34, weight: .heavy) }
    func headline() -> UIFont { UIFont.systemFont(ofSize: 22, weight: .bold) }
    func body() -> UIFont { UIFont.systemFont(ofSize: 16, weight: .medium) }
    func caption() -> UIFont { UIFont.systemFont(ofSize: 12, weight: .regular) }
}

struct NumaMetrics {
    static let corner: CGFloat = 18
    static let cardCorner: CGFloat = 22
    static let boardMaxWidth: CGFloat = 560
}

