import UIKit

final class NumaTileCell: UICollectionViewCell {
    static let id = "NumaTileCell"

    private let imageView = UIImageView()
    private let glow = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .clear

        glow.translatesAutoresizingMaskIntoConstraints = false
        glow.backgroundColor = NumaPalette.Accent.cyan.withAlphaComponent(0.2)
        glow.layer.cornerRadius = 10
        glow.isHidden = true
        contentView.addSubview(glow)

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        contentView.addSubview(imageView)

        NSLayoutConstraint.activate([
            glow.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 2),
            glow.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -2),
            glow.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 2),
            glow.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -2),

            imageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 3),
            imageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -3),
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 3),
            imageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -3)
        ])
    }

    required init?(coder: NSCoder) { nil }

    func bind(tile: NumaTile?, selected: Bool) {
        imageView.image = tile.flatMap { UIImage(named: $0.assetName) }
        glow.isHidden = !selected
    }
}

