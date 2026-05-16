import UIKit

final class NumaGameViewController: UIViewController, UICollectionViewDataSource, UICollectionViewDelegate {
    enum Mode {
        case stage
        case endless(NumaEndlessRule)
    }

    private let mode: Mode
    private let stage: NumaStage?
    private let store: NumaStore
    private let audio: NumaAudio
    private var engine: NumaEngine!
    private var state: NumaRoundState?
    private var progress: NumaProgress

    private var board: UICollectionView!
    private let boardWrap = UIView()
    private let scoreLabel = UILabel()
    private let targetLabel = UILabel()
    private let movesLabel = UILabel()
    private let chainLabel = UILabel()
    private let feverBar = UIProgressView(progressViewStyle: .default)
    private let pathLayer = CAShapeLayer()
    private let topBar = UIView()
    private let stageLabel = UILabel()
    private let backButton = UIButton(type: .system)
    private let pauseButton = UIButton(type: .system)
    private let hudWrap = UIView()
    private let bottomBar = UIView()
    private let hintButton = UIButton(type: .system)
    private let reshuffleButton = UIButton(type: .system)
    private let restartButton = UIButton(type: .system)
    private let tutorialDock = UIView()
    private var hintOverlay: UIView?
    private var selected = [Int]()
    private var isResolving = false
    private var tutorialStep = 0
    private let tutorialLabel = UILabel()

    init(mode: Mode, stage: NumaStage?, store: NumaStore, audio: NumaAudio) {
        self.mode = mode
        self.stage = stage
        self.store = store
        self.audio = audio
        self.progress = store.loadProgress()
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = NumaPalette.Bg.top
        navigationController?.setNavigationBarHidden(true, animated: false)
        setupTopBar()
        setupHUD()
        setupBottomBar()
        setupBoard()
        setupEngine()
        setupTutorial()
    }

    private func setupTopBar() {
        topBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topBar)

        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.setTitle("‹", for: .normal)
        backButton.titleLabel?.font = UIFont.systemFont(ofSize: 32, weight: .medium)
        backButton.setTitleColor(NumaPalette.Ink.primary, for: .normal)
        backButton.addTarget(self, action: #selector(onBack), for: .touchUpInside)

        pauseButton.translatesAutoresizingMaskIntoConstraints = false
        pauseButton.setTitle("Pause", for: .normal)
        pauseButton.titleLabel?.font = NumaTypography.shared.body()
        pauseButton.titleLabel?.lineBreakMode = .byClipping
        pauseButton.setTitleColor(NumaPalette.Ink.primary, for: .normal)
        pauseButton.backgroundColor = UIColor.white.withAlphaComponent(0.1)
        pauseButton.layer.cornerRadius = 18
        pauseButton.contentEdgeInsets = UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14)
        pauseButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        pauseButton.setContentHuggingPriority(.required, for: .horizontal)
        pauseButton.addTarget(self, action: #selector(onPause), for: .touchUpInside)

        stageLabel.translatesAutoresizingMaskIntoConstraints = false
        switch mode {
        case .stage:
            stageLabel.text = stage?.title ?? "Stage"
        case .endless(let rule):
            stageLabel.text = "Endless · \(rule.title)"
        }
        stageLabel.font = NumaTypography.shared.headline()
        stageLabel.textColor = NumaPalette.Ink.primary
        stageLabel.textAlignment = .center
        stageLabel.lineBreakMode = .byTruncatingTail
        stageLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        stageLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        topBar.addSubview(backButton)
        topBar.addSubview(stageLabel)
        topBar.addSubview(pauseButton)

        NSLayoutConstraint.activate([
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 52),

            backButton.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 14),
            backButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 44),
            backButton.heightAnchor.constraint(equalToConstant: 44),

            pauseButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -14),
            pauseButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            pauseButton.heightAnchor.constraint(equalToConstant: 36),

            stageLabel.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            stageLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            stageLabel.leadingAnchor.constraint(greaterThanOrEqualTo: backButton.trailingAnchor, constant: 10),
            pauseButton.leadingAnchor.constraint(greaterThanOrEqualTo: stageLabel.trailingAnchor, constant: 10)
        ])
    }

    private func setupEngine() {
        let target = stage?.target ?? 999_999
        let moves = stage?.moves ?? 999
        let endlessRule: NumaEndlessRule?
        if case .endless(let rule) = mode {
            endlessRule = rule
        } else {
            endlessRule = nil
        }
        engine = NumaEngine(rows: 8, cols: 8, target: target, moves: moves, endlessRule: endlessRule)
        Task { @MainActor in
            state = await engine.snapshot()
            board.reloadData()
            refreshHUD()
        }
    }

    private func setupHUD() {
        hudWrap.translatesAutoresizingMaskIntoConstraints = false
        hudWrap.backgroundColor = UIColor.white.withAlphaComponent(0.04)
        hudWrap.layer.cornerRadius = 14
        view.addSubview(hudWrap)

        [scoreLabel, targetLabel, movesLabel, chainLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            $0.textColor = NumaPalette.Ink.primary
            $0.font = NumaTypography.shared.body()
            $0.textAlignment = .center
            hudWrap.addSubview($0)
        }
        feverBar.translatesAutoresizingMaskIntoConstraints = false
        feverBar.trackTintColor = UIColor.white.withAlphaComponent(0.15)
        feverBar.progressTintColor = NumaPalette.Accent.pink
        feverBar.layer.cornerRadius = 3
        feverBar.clipsToBounds = true
        hudWrap.addSubview(feverBar)

        let pad = traitCollection.userInterfaceIdiom == .pad ? 120.0 : 18.0
        NSLayoutConstraint.activate([
            hudWrap.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: pad),
            view.trailingAnchor.constraint(equalTo: hudWrap.trailingAnchor, constant: pad),
            hudWrap.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 8),

            scoreLabel.leadingAnchor.constraint(equalTo: hudWrap.leadingAnchor, constant: 8),
            scoreLabel.topAnchor.constraint(equalTo: hudWrap.topAnchor, constant: 10),
            scoreLabel.widthAnchor.constraint(equalTo: hudWrap.widthAnchor, multiplier: 0.31),

            targetLabel.centerXAnchor.constraint(equalTo: hudWrap.centerXAnchor),
            targetLabel.centerYAnchor.constraint(equalTo: scoreLabel.centerYAnchor),
            targetLabel.widthAnchor.constraint(equalTo: hudWrap.widthAnchor, multiplier: 0.31),

            movesLabel.trailingAnchor.constraint(equalTo: hudWrap.trailingAnchor, constant: -8),
            movesLabel.centerYAnchor.constraint(equalTo: scoreLabel.centerYAnchor),
            movesLabel.widthAnchor.constraint(equalTo: hudWrap.widthAnchor, multiplier: 0.31),

            chainLabel.leadingAnchor.constraint(equalTo: hudWrap.leadingAnchor, constant: 10),
            chainLabel.topAnchor.constraint(equalTo: scoreLabel.bottomAnchor, constant: 6),
            chainLabel.bottomAnchor.constraint(equalTo: hudWrap.bottomAnchor, constant: -10),

            feverBar.leadingAnchor.constraint(equalTo: chainLabel.trailingAnchor, constant: 12),
            feverBar.trailingAnchor.constraint(equalTo: hudWrap.trailingAnchor, constant: -10),
            feverBar.centerYAnchor.constraint(equalTo: chainLabel.centerYAnchor),
            feverBar.heightAnchor.constraint(equalToConstant: 6)
        ])
    }

    private func setupBottomBar() {
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.backgroundColor = UIColor.white.withAlphaComponent(0.06)
        bottomBar.layer.cornerRadius = 16
        bottomBar.layer.borderWidth = 1
        bottomBar.layer.borderColor = UIColor.white.withAlphaComponent(0.14).cgColor
        view.addSubview(bottomBar)

        styleActionButton(hintButton, title: "Hint", action: #selector(onHint))
        styleActionButton(reshuffleButton, title: "Shuffle", action: #selector(onShuffle))
        styleActionButton(restartButton, title: "Restart", action: #selector(onRestart))

        [hintButton, reshuffleButton, restartButton].forEach { bottomBar.addSubview($0) }

        let pad = traitCollection.userInterfaceIdiom == .pad ? 120.0 : 18.0
        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: pad),
            view.trailingAnchor.constraint(equalTo: bottomBar.trailingAnchor, constant: pad),
            bottomBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            bottomBar.heightAnchor.constraint(equalToConstant: 70),

            hintButton.leadingAnchor.constraint(equalTo: bottomBar.leadingAnchor, constant: 10),
            hintButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            hintButton.heightAnchor.constraint(equalToConstant: 46),

            reshuffleButton.centerXAnchor.constraint(equalTo: bottomBar.centerXAnchor),
            reshuffleButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            reshuffleButton.heightAnchor.constraint(equalToConstant: 46),

            restartButton.trailingAnchor.constraint(equalTo: bottomBar.trailingAnchor, constant: -10),
            restartButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            restartButton.heightAnchor.constraint(equalToConstant: 46),

            hintButton.widthAnchor.constraint(equalTo: reshuffleButton.widthAnchor),
            restartButton.widthAnchor.constraint(equalTo: reshuffleButton.widthAnchor)
        ])
    }

    private func styleActionButton(_ button: UIButton, title: String, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        button.setTitleColor(NumaPalette.Ink.primary, for: .normal)
        let image: UIImage?
        switch title {
        case "Hint": image = UIImage(systemName: "lightbulb.fill")
        case "Shuffle": image = UIImage(systemName: "arrow.triangle.2.circlepath")
        default: image = UIImage(systemName: "gobackward")
        }
        button.setImage(image, for: .normal)
        button.tintColor = NumaPalette.Ink.primary
        button.imageView?.contentMode = .scaleAspectFit
        button.semanticContentAttribute = .forceLeftToRight
        button.titleEdgeInsets = UIEdgeInsets(top: 0, left: 6, bottom: 0, right: -6)
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        button.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        button.layer.cornerRadius = 12
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.white.withAlphaComponent(0.2).cgColor
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.18
        button.layer.shadowRadius = 6
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        if title == "Hint" {
            button.layer.borderColor = NumaPalette.Accent.cyan.withAlphaComponent(0.65).cgColor
        } else if title == "Shuffle" {
            button.layer.borderColor = NumaPalette.Accent.gold.withAlphaComponent(0.65).cgColor
        } else {
            button.layer.borderColor = NumaPalette.Accent.pink.withAlphaComponent(0.65).cgColor
        }
        button.addTarget(self, action: action, for: .touchUpInside)
        button.addTarget(self, action: #selector(touchDown(_:)), for: .touchDown)
        button.addTarget(self, action: #selector(touchUp(_:)), for: [.touchUpInside, .touchDragExit, .touchCancel])
    }

    @objc private func touchDown(_ sender: UIButton) {
        UIView.animate(withDuration: 0.12) {
            sender.transform = CGAffineTransform(scaleX: 0.97, y: 0.97)
            sender.alpha = 0.9
        }
    }

    @objc private func touchUp(_ sender: UIButton) {
        UIView.animate(withDuration: 0.14) {
            sender.transform = .identity
            sender.alpha = 1
        }
    }

    private func setupBoard() {
        let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .fractionalWidth(1.0), heightDimension: .fractionalHeight(1.0)))
        item.contentInsets = .init(top: 2, leading: 2, bottom: 2, trailing: 2)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: .init(widthDimension: .fractionalWidth(1.0), heightDimension: .fractionalWidth(1.0 / 8.0)), subitem: item, count: 8)
        let section = NSCollectionLayoutSection(group: group)
        let layout = UICollectionViewCompositionalLayout(section: section)

        boardWrap.translatesAutoresizingMaskIntoConstraints = false
        boardWrap.backgroundColor = NumaPalette.Bg.panel
        boardWrap.layer.cornerRadius = NumaMetrics.cardCorner
        boardWrap.layer.borderWidth = 1
        boardWrap.layer.borderColor = NumaPalette.Accent.pink.withAlphaComponent(0.35).cgColor
        view.addSubview(boardWrap)

        board = UICollectionView(frame: .zero, collectionViewLayout: layout)
        board.translatesAutoresizingMaskIntoConstraints = false
        board.backgroundColor = .clear
        board.dataSource = self
        board.delegate = self
        board.register(NumaTileCell.self, forCellWithReuseIdentifier: NumaTileCell.id)
        boardWrap.addSubview(board)

        pathLayer.strokeColor = NumaPalette.Accent.cyan.cgColor
        pathLayer.fillColor = UIColor.clear.cgColor
        pathLayer.lineWidth = 6
        pathLayer.lineCap = .round
        pathLayer.shadowColor = NumaPalette.Accent.cyan.cgColor
        pathLayer.shadowOpacity = 0.8
        pathLayer.shadowRadius = 7
        boardWrap.layer.addSublayer(pathLayer)

        let side = traitCollection.userInterfaceIdiom == .pad ? 130.0 : 14.0
        let maxW = boardWrap.widthAnchor.constraint(lessThanOrEqualToConstant: NumaMetrics.boardMaxWidth)
        maxW.priority = .required
        NSLayoutConstraint.activate([
            boardWrap.topAnchor.constraint(equalTo: hudWrap.bottomAnchor, constant: 12),
            boardWrap.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: side),
            view.trailingAnchor.constraint(equalTo: boardWrap.trailingAnchor, constant: side),
            boardWrap.heightAnchor.constraint(equalTo: boardWrap.widthAnchor),
            boardWrap.bottomAnchor.constraint(lessThanOrEqualTo: bottomBar.topAnchor, constant: -12),
            maxW
        ])

        NSLayoutConstraint.activate([
            board.leadingAnchor.constraint(equalTo: boardWrap.leadingAnchor, constant: 10),
            board.trailingAnchor.constraint(equalTo: boardWrap.trailingAnchor, constant: -10),
            board.topAnchor.constraint(equalTo: boardWrap.topAnchor, constant: 10),
            board.bottomAnchor.constraint(equalTo: boardWrap.bottomAnchor, constant: -10)
        ])

        let pan = UIPanGestureRecognizer(target: self, action: #selector(onDrag(_:)))
        board.addGestureRecognizer(pan)
    }

    private func refreshHUD() {
        guard let state else { return }
        scoreLabel.text = "Score: \(state.score)"
        switch mode {
        case .stage:
            targetLabel.text = "Target: \(state.target)"
        case .endless(let rule):
            targetLabel.text = rule.title
        }
        switch mode {
        case .stage:
            movesLabel.text = "Moves: \(state.movesLeft)"
        case .endless:
            movesLabel.text = "Best: \(progress.endlessBest)"
        }
        chainLabel.text = "Combo x\(max(1, state.combo))"
        feverBar.progress = Float(state.fever) / 100
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { 64 }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: NumaTileCell.id, for: indexPath) as! NumaTileCell
        if let state {
            let row = indexPath.item / state.board.cols
            let col = indexPath.item % state.board.cols
            cell.bind(tile: state.board.grid[row][col], selected: selected.contains(indexPath.item))
        } else {
            cell.bind(tile: nil, selected: false)
        }
        return cell
    }

    @objc private func onDrag(_ pan: UIPanGestureRecognizer) {
        guard let state, !isResolving else { return }
        let p = pan.location(in: board)
        guard let idx = board.indexPathForItem(at: p)?.item else {
            if pan.state == .ended { commit() }
            return
        }
        if pan.state == .began {
            if canStartChain(at: idx, state: state) {
                selected = [idx]
            } else {
                selected = []
            }
            board.reloadData()
            drawPath()
        } else if pan.state == .changed {
            if selected.last != idx && !selected.contains(idx) {
                let last = selected.last ?? idx
                let lr = last / state.board.cols
                let lc = last % state.board.cols
                let nr = idx / state.board.cols
                let nc = idx % state.board.cols
                if abs(lr - nr) <= 1 && abs(lc - nc) <= 1 {
                    if canAppend(next: idx, from: last, state: state) {
                        selected.append(idx)
                        audio.haptic()
                        board.reloadData()
                        drawPath()
                    }
                }
            }
        } else if pan.state == .ended {
            commit()
        }
    }

    private func commit() {
        guard !selected.isEmpty else { return }
        isResolving = true
        let path = selected
        selected.removeAll()
        drawPath()
        Task { @MainActor in
            let result = await engine.apply(path: path)
            state = await engine.snapshot()
            board.reloadData()
            refreshHUD()
            isResolving = false
            advanceTutorial(valid: result.valid)
            if result.valid {
                audio.play(result.removed >= 6 ? .blast : .chain)
                flashChainText(result.removed, gain: result.scoreGain)
            } else {
                audio.play(.tap)
                invalidPulse()
            }
            if result.deadlock {
                let panel = NumaPanel(title: "No More Chain", body: "Board is deadlocked. Reshuffle now?", primaryText: "Reshuffle", secondaryText: "Give Up")
                panel.onPrimary = { [weak self, weak panel] in
                    guard let self else { return }
                    Task { @MainActor in
                        await self.engine.reshuffle()
                        self.state = await self.engine.snapshot()
                        self.board.reloadData()
                        panel?.hide()
                    }
                }
                panel.onSecondary = { [weak self, weak panel] in
                    panel?.hide()
                    self?.finish(forceLose: true)
                }
                panel.show(in: view)
            }
            if result.ended { finish(forceLose: false) }
        }
    }

    private func drawPath() {
        let line = UIBezierPath()
        for (offset, idx) in selected.enumerated() {
            let ip = IndexPath(item: idx, section: 0)
            guard let attr = board.layoutAttributesForItem(at: ip) else { continue }
            let p = board.convert(CGPoint(x: attr.frame.midX, y: attr.frame.midY), to: boardWrap)
            if offset == 0 { line.move(to: p) } else { line.addLine(to: p) }
        }
        pathLayer.path = line.cgPath
    }

    private func invalidPulse() {
        boardWrap.layer.borderColor = UIColor.systemRed.cgColor
        UIView.animate(withDuration: 0.2, animations: {
            self.boardWrap.transform = CGAffineTransform(scaleX: 0.985, y: 0.985)
        }, completion: { _ in
            self.boardWrap.transform = .identity
            self.boardWrap.layer.borderColor = NumaPalette.Accent.pink.withAlphaComponent(0.35).cgColor
        })
    }

    private func flashChainText(_ removed: Int, gain: Int) {
        let tip = UILabel()
        tip.translatesAutoresizingMaskIntoConstraints = false
        tip.text = "Chain \(removed)  +\(gain)"
        tip.font = NumaTypography.shared.headline()
        tip.textColor = NumaPalette.Accent.lime
        view.addSubview(tip)
        NSLayoutConstraint.activate([
            tip.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            tip.bottomAnchor.constraint(equalTo: boardWrap.topAnchor, constant: -8)
        ])
        tip.alpha = 0
        UIView.animate(withDuration: 0.18, animations: {
            tip.alpha = 1
            tip.transform = CGAffineTransform(translationX: 0, y: -10)
        }, completion: { _ in
            UIView.animate(withDuration: 0.22, delay: 0.18, animations: {
                tip.alpha = 0
            }, completion: { _ in
                tip.removeFromSuperview()
            })
        })
    }

    private func setupTutorial() {
        tutorialDock.translatesAutoresizingMaskIntoConstraints = false
        tutorialDock.backgroundColor = UIColor.white.withAlphaComponent(0.05)
        tutorialDock.layer.cornerRadius = 12
        tutorialDock.layer.borderWidth = 1
        tutorialDock.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        view.addSubview(tutorialDock)

        tutorialLabel.translatesAutoresizingMaskIntoConstraints = false
        tutorialLabel.backgroundColor = .clear
        tutorialLabel.textAlignment = .center
        tutorialLabel.font = NumaTypography.shared.caption()
        tutorialLabel.textColor = NumaPalette.Ink.primary
        tutorialLabel.numberOfLines = 0
        tutorialLabel.text = "Step 1/3: Drag from a tile to the next number (1→2→3)."
        tutorialDock.addSubview(tutorialLabel)
        tutorialLabel.alpha = 0.95
        let pad = traitCollection.userInterfaceIdiom == .pad ? 120.0 : 18.0
        NSLayoutConstraint.activate([
            tutorialDock.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: pad),
            view.trailingAnchor.constraint(equalTo: tutorialDock.trailingAnchor, constant: pad),
            tutorialDock.topAnchor.constraint(equalTo: boardWrap.bottomAnchor, constant: 10),
            tutorialDock.bottomAnchor.constraint(equalTo: bottomBar.topAnchor, constant: -10),

            tutorialLabel.leadingAnchor.constraint(equalTo: tutorialDock.leadingAnchor, constant: 10),
            tutorialDock.trailingAnchor.constraint(equalTo: tutorialLabel.trailingAnchor, constant: 10),
            tutorialLabel.topAnchor.constraint(equalTo: tutorialDock.topAnchor, constant: 8),
            tutorialDock.bottomAnchor.constraint(equalTo: tutorialLabel.bottomAnchor, constant: 8)
        ])
    }

    private func advanceTutorial(valid: Bool) {
        guard tutorialStep < 3 else { return }
        if tutorialStep == 0 { tutorialStep = 1 }
        if tutorialStep == 1 && valid { tutorialStep = 2 }
        if tutorialStep == 2 && valid {
            tutorialStep = 3
            UIView.animate(withDuration: 0.25, animations: {
                self.tutorialDock.alpha = 0
                self.tutorialLabel.alpha = 0
            })
            return
        }
        switch tutorialStep {
        case 1: tutorialLabel.text = "Step 2/3: Release to clear (length ≥ 3)."
        case 2: tutorialLabel.text = "Step 3/3: Build longer chains for combo & fever."
        default: break
        }
    }

    @objc private func onPause() {
        let panel = NumaPanel(title: "Paused", body: "Take a breath. Continue or restart this round.", primaryText: "Continue", secondaryText: "Restart")
        panel.onPrimary = { [weak panel] in panel?.hide() }
        panel.onSecondary = { [weak self, weak panel] in
            panel?.hide()
            self?.setupEngine()
        }
        panel.show(in: view)
    }

    @objc private func onBack() {
        navigationController?.popViewController(animated: true)
    }

    @objc private func onRestart() {
        setupEngine()
    }

    @objc private func onShuffle() {
        Task { @MainActor in
            await engine.reshuffle()
            state = await engine.snapshot()
            board.reloadData()
        }
    }

    @objc private func onHint() {
        guard let state else { return }
        Task { @MainActor in
            let hint = await engine.hintPath(minLength: 3)
            showHint(path: hint, state: state)
        }
    }

    private func showHint(path: [Int], state: NumaRoundState) {
        hintOverlay?.removeFromSuperview()
        guard !path.isEmpty else {
            flashChainText(0, gain: 0)
            return
        }

        let overlay = UIView(frame: board.bounds)
        overlay.isUserInteractionEnabled = false
        overlay.backgroundColor = .clear

        for (order, idx) in path.enumerated() {
            let ip = IndexPath(item: idx, section: 0)
            guard let attr = board.layoutAttributesForItem(at: ip) else { continue }
            let mark = UIView(frame: attr.frame.insetBy(dx: 7, dy: 7))
            mark.layer.cornerRadius = 8
            mark.backgroundColor = NumaPalette.Accent.cyan.withAlphaComponent(0.25)
            mark.layer.borderWidth = 2
            mark.layer.borderColor = NumaPalette.Accent.lime.withAlphaComponent(0.9).cgColor

            let num = UILabel(frame: CGRect(x: 0, y: 0, width: mark.bounds.width, height: mark.bounds.height))
            num.textAlignment = .center
            num.font = UIFont.systemFont(ofSize: 11, weight: .bold)
            num.textColor = NumaPalette.Ink.primary
            num.text = "\(order + 1)"
            mark.addSubview(num)
            overlay.addSubview(mark)
        }

        board.addSubview(overlay)
        hintOverlay = overlay
        flashChainText(path.count, gain: 0)

        UIView.animate(withDuration: 0.2, animations: {
            overlay.alpha = 1
        }, completion: { _ in
            UIView.animate(withDuration: 0.25, delay: 1.1, animations: {
                overlay.alpha = 0
            }, completion: { _ in
                overlay.removeFromSuperview()
                if self.hintOverlay === overlay { self.hintOverlay = nil }
            })
        })
    }

    private func canAppend(next: Int, from current: Int, state: NumaRoundState) -> Bool {
        guard let a = tile(at: current, in: state), let b = tile(at: next, in: state) else { return false }
        if case .stage = mode {
            if a.isFa || b.isFa { return false }
            return b.value == a.value + 1
        }
        if abs((current / state.board.cols) - (next / state.board.cols)) > 1 || abs((current % state.board.cols) - (next % state.board.cols)) > 1 {
            return false
        }
        let candidate = selected + [next]
        return isValidEndlessPrefix(candidate, state: state)
    }

    private func canStartChain(at idx: Int, state: NumaRoundState) -> Bool {
        guard let first = tile(at: idx, in: state) else { return false }
        switch mode {
        case .stage:
            return !first.isFa
        case .endless:
            return true
        }
    }

    private func isValidEndlessPrefix(_ path: [Int], state: NumaRoundState) -> Bool {
        guard case .endless(let rule) = mode else { return true }
        let tiles = path.compactMap { tile(at: $0, in: state) }
        guard tiles.count == path.count else { return false }

        if tiles.contains(where: { $0.isFa }) {
            return true
        }

        switch rule {
        case .tripletOnly:
            return prefixTriplet(tiles, allowFa: false)
        case .sameSuitSeqOrTriplet:
            return prefixTriplet(tiles, allowFa: false) || prefixSequence(tiles, allowFa: false)
        case .wildFaSeqOrTriplet:
            return prefixTriplet(tiles, allowFa: true) || prefixSequence(tiles, allowFa: true)
        }
    }

    private func prefixTriplet(_ tiles: [NumaTile], allowFa: Bool) -> Bool {
        let nonFa = tiles.filter { !$0.isFa }
        if nonFa.isEmpty { return allowFa }
        let first = nonFa[0]
        for tile in nonFa where tile.suit != first.suit || tile.value != first.value {
            return false
        }
        return allowFa || nonFa.count == tiles.count
    }

    private func prefixSequence(_ tiles: [NumaTile], allowFa: Bool) -> Bool {
        let nonFa = tiles.filter { !$0.isFa }
        if nonFa.isEmpty { return allowFa }
        let suit = nonFa[0].suit
        if nonFa.contains(where: { $0.suit != suit }) { return false }

        var values = nonFa.map { $0.value }
        values.sort()

        var need = 0
        for i in 1..<values.count {
            let diff = values[i] - values[i - 1]
            if diff == 0 { return false }
            if diff > 1 { need += diff - 1 }
        }

        let wild = tiles.count - nonFa.count
        if !allowFa && wild > 0 { return false }
        return need <= wild
    }

    private func tile(at idx: Int, in state: NumaRoundState) -> NumaTile? {
        let r = idx / state.board.cols
        let c = idx % state.board.cols
        guard r >= 0, r < state.board.rows, c >= 0, c < state.board.cols else { return nil }
        return state.board.grid[r][c]
    }

    private func finish(forceLose: Bool) {
        guard let state else { return }
        let won = !forceLose && state.won
        if case .stage = mode, let stage {
            if won {
                progress.bestByStage[stage.id] = max(progress.bestByStage[stage.id] ?? 0, state.score)
                progress.unlockedStage = max(progress.unlockedStage, stage.id + 1)
            }
        } else if case .endless = mode {
            progress.endlessBest = max(progress.endlessBest, state.score)
        }
        store.saveProgress(progress)

        let panel = NumaPanel(title: won ? "You Win" : "Round Over", body: "Score: \(state.score)\nBest Chain: \(state.bestChain)", primaryText: "Play Again", secondaryText: "Back")
        panel.onPrimary = { [weak self, weak panel] in
            panel?.hide()
            self?.setupEngine()
        }
        panel.onSecondary = { [weak self, weak panel] in
            panel?.hide()
            self?.navigationController?.popViewController(animated: true)
        }
        panel.show(in: view)
    }
}
