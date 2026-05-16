import UIKit

final class NumaPanel: UIView {
    private let card = UIView()
    private let titleLabel = UILabel()
    private let bodyLabel = UILabel()
    private let primary = UIButton(type: .system)
    private let secondary = UIButton(type: .system)

    var onPrimary: (() -> Void)?
    var onSecondary: (() -> Void)?

    init(title: String, body: String, primaryText: String, secondaryText: String?) {
        super.init(frame: .zero)
        backgroundColor = NumaPalette.Bg.mask
        translatesAutoresizingMaskIntoConstraints = false

        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = NumaPalette.Bg.panel
        card.layer.cornerRadius = NumaMetrics.cardCorner
        card.layer.borderWidth = 1
        card.layer.borderColor = NumaPalette.Accent.pink.withAlphaComponent(0.55).cgColor
        addSubview(card)

        titleLabel.text = title
        titleLabel.font = NumaTypography.shared.headline()
        titleLabel.textColor = NumaPalette.Ink.primary
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        bodyLabel.text = body
        bodyLabel.font = NumaTypography.shared.body()
        bodyLabel.textColor = NumaPalette.Ink.secondary
        bodyLabel.numberOfLines = 0
        bodyLabel.textAlignment = .center
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false

        setupButton(primary, text: primaryText, bg: NumaPalette.Accent.lime, color: .black)
        if let secondaryText {
            setupButton(secondary, text: secondaryText, bg: NumaPalette.Accent.pink, color: .white)
        }

        card.addSubview(titleLabel)
        card.addSubview(bodyLabel)
        card.addSubview(primary)
        if secondaryText != nil { card.addSubview(secondary) }

        NSLayoutConstraint.activate([
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: UIDevice.current.userInterfaceIdiom == .pad ? 560 : 460),
            card.widthAnchor.constraint(greaterThanOrEqualToConstant: UIDevice.current.userInterfaceIdiom == .pad ? 420 : 320),
            card.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 20),
            trailingAnchor.constraint(greaterThanOrEqualTo: card.trailingAnchor, constant: 20),

            titleLabel.topAnchor.constraint(equalTo: card.topAnchor, constant: 26),
            titleLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),

            bodyLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 10),
            bodyLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24),
            bodyLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),

            primary.topAnchor.constraint(equalTo: bodyLabel.bottomAnchor, constant: 22),
            primary.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24),
            primary.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),
            primary.heightAnchor.constraint(equalToConstant: 52),
            primary.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: secondaryText == nil ? -24 : -84)
        ])

        if secondaryText != nil {
            NSLayoutConstraint.activate([
                secondary.topAnchor.constraint(equalTo: primary.bottomAnchor, constant: 8),
                secondary.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24),
                secondary.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),
                secondary.heightAnchor.constraint(equalToConstant: 52),
                secondary.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -24)
            ])
        }

        primary.addTarget(self, action: #selector(tapPrimary), for: .touchUpInside)
        secondary.addTarget(self, action: #selector(tapSecondary), for: .touchUpInside)
        alpha = 0
        card.transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
    }

    required init?(coder: NSCoder) { nil }

    func show(in host: UIView) {
        host.addSubview(self)
        NSLayoutConstraint.activate([
            leadingAnchor.constraint(equalTo: host.leadingAnchor),
            trailingAnchor.constraint(equalTo: host.trailingAnchor),
            topAnchor.constraint(equalTo: host.topAnchor),
            bottomAnchor.constraint(equalTo: host.bottomAnchor)
        ])
        UIView.animate(withDuration: 0.25) {
            self.alpha = 1
            self.card.transform = .identity
        }
    }

    func hide() {
        UIView.animate(withDuration: 0.2, animations: {
            self.alpha = 0
            self.card.transform = CGAffineTransform(scaleX: 0.94, y: 0.94)
        }, completion: { _ in
            self.removeFromSuperview()
        })
    }

    private func setupButton(_ button: UIButton, text: String, bg: UIColor, color: UIColor) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(text, for: .normal)
        button.titleLabel?.font = NumaTypography.shared.body()
        button.setTitleColor(color, for: .normal)
        button.backgroundColor = bg
        button.layer.cornerRadius = 14
    }

    @objc private func tapPrimary() { onPrimary?() }
    @objc private func tapSecondary() { onSecondary?() }
}
