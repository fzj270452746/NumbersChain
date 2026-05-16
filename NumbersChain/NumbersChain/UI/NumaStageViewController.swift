import UIKit

final class NumaStageViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate {
    private let store: NumaStore
    private let audio: NumaAudio
    private var progress: NumaProgress
    private var stages: [NumaStage] = []
    private var list: UICollectionView!
    private let topBar = UIView()
    private let backButton = UIButton(type: .system)
    private let titleLabel = UILabel()

    init(store: NumaStore, audio: NumaAudio) {
        self.store = store
        self.audio = audio
        self.progress = store.loadProgress()
        super.init(nibName: nil, bundle: nil)
        for id in 1...30 {
            let target = 2200 + id * 220
            let moves = max(8, 24 - id / 2)
            stages.append(NumaStage(id: id, title: "Stage \(id)", target: target, moves: moves))
        }
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = NumaPalette.Bg.bottom
        navigationController?.setNavigationBarHidden(true, animated: false)
        buildTopBar()
        buildList()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
        progress = store.loadProgress()
        list.reloadData()
    }

    private func buildTopBar() {
        topBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topBar)

        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.setTitle("‹", for: .normal)
        backButton.titleLabel?.font = UIFont.systemFont(ofSize: 32, weight: .medium)
        backButton.setTitleColor(NumaPalette.Ink.primary, for: .normal)
        backButton.addTarget(self, action: #selector(onBack), for: .touchUpInside)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "Stages"
        titleLabel.font = NumaTypography.shared.headline()
        titleLabel.textColor = NumaPalette.Ink.primary
        titleLabel.textAlignment = .center

        topBar.addSubview(backButton)
        topBar.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 52),

            backButton.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 14),
            backButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 44),
            backButton.heightAnchor.constraint(equalToConstant: 44),

            titleLabel.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: backButton.trailingAnchor, constant: 10)
        ])
    }

    private func buildList() {
        let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .fractionalWidth(1.0), heightDimension: .absolute(74)))
        let group = NSCollectionLayoutGroup.vertical(layoutSize: .init(widthDimension: .fractionalWidth(1.0), heightDimension: .absolute(74)), subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = 10
        section.contentInsets = .init(top: 16, leading: 16, bottom: 22, trailing: 16)
        let layout = UICollectionViewCompositionalLayout(section: section)

        list = UICollectionView(frame: .zero, collectionViewLayout: layout)
        list.translatesAutoresizingMaskIntoConstraints = false
        list.backgroundColor = .clear
        list.dataSource = self
        list.delegate = self
        list.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        view.addSubview(list)

        NSLayoutConstraint.activate([
            list.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            list.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 4),
            list.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    @objc private func onBack() {
        navigationController?.popViewController(animated: true)
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { stages.count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath)
        let stage = stages[indexPath.item]
        let unlocked = stage.id <= progress.unlockedStage
        cell.contentView.subviews.forEach { $0.removeFromSuperview() }
        cell.contentView.backgroundColor = unlocked ? NumaPalette.Bg.panel : UIColor(white: 1, alpha: 0.08)
        cell.contentView.layer.cornerRadius = 14
        cell.contentView.layer.borderWidth = 1
        cell.contentView.layer.borderColor = (unlocked ? NumaPalette.Accent.lime : UIColor.white.withAlphaComponent(0.12)).cgColor

        let title = UILabel(frame: CGRect(x: 14, y: 10, width: cell.bounds.width - 28, height: 22))
        title.autoresizingMask = [.flexibleWidth]
        title.textColor = NumaPalette.Ink.primary
        title.font = NumaTypography.shared.body()
        title.text = "\(stage.title)  •  Target \(stage.target)"
        cell.contentView.addSubview(title)

        let sub = UILabel(frame: CGRect(x: 14, y: 38, width: cell.bounds.width - 28, height: 18))
        sub.autoresizingMask = [.flexibleWidth]
        sub.textColor = NumaPalette.Ink.secondary
        sub.font = NumaTypography.shared.caption()
        let best = progress.bestByStage[stage.id] ?? 0
        sub.text = unlocked ? "Moves: \(stage.moves)   Best: \(best)" : "Locked"
        cell.contentView.addSubview(sub)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let stage = stages[indexPath.item]
        guard stage.id <= progress.unlockedStage else { return }
        audio.play(.tap)
        navigationController?.pushViewController(NumaGameViewController(mode: .stage, stage: stage, store: store, audio: audio), animated: true)
    }
}
