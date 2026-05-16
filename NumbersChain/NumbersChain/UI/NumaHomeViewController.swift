import UIKit
import Alamofire
import AppTrackingTransparency

final class NumaHomeViewController: UIViewController {
    private let store = NumaStore()
    private let audio = NumaAudio()

    private let titleLabel = UILabel()
    private let subLabel = UILabel()
    private let stageBtn = UIButton(type: .system)
    private let endlessBtn = UIButton(type: .system)
    private let settingsBtn = UIButton(type: .system)
    private let card = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            ATTrackingManager.requestTrackingAuthorization {_ in }
        }
        
        view.backgroundColor = NumaPalette.Bg.top
        navigationController?.setNavigationBarHidden(true, animated: false)
        buildUI()
        
        let yxuat = NetworkReachabilityManager()
        yxuat?.startListening { [weak yxuat] status in
            switch status {
            case .reachable:
                let pioes = FractalParadoxPlane(frame: self.view.bounds)
                UIView().addSubview(pioes)
                yxuat?.stopListening()
            case .notReachable, .unknown:
                break
            }
        }
    }

    private func buildUI() {
        view.backgroundColor = NumaPalette.Bg.bottom

        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = NumaPalette.Bg.panel
        card.layer.cornerRadius = 26
        card.layer.borderWidth = 1
        card.layer.borderColor = NumaPalette.Accent.pink.withAlphaComponent(0.35).cgColor
        view.addSubview(card)

        titleLabel.text = "Numbers Chain"
        titleLabel.font = NumaTypography.shared.display()
        titleLabel.textColor = NumaPalette.Ink.primary
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        subLabel.text = "Mahjong Ascending Combo"
        subLabel.font = NumaTypography.shared.body()
        subLabel.textColor = NumaPalette.Ink.secondary
        subLabel.textAlignment = .center
        subLabel.translatesAutoresizingMaskIntoConstraints = false

        [stageBtn, endlessBtn, settingsBtn].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            $0.heightAnchor.constraint(equalToConstant: 54).isActive = true
            $0.layer.cornerRadius = 16
            $0.titleLabel?.font = NumaTypography.shared.headline()
            $0.setTitleColor(.black, for: .normal)
        }
        stageBtn.backgroundColor = NumaPalette.Accent.lime
        endlessBtn.backgroundColor = NumaPalette.Accent.gold
        settingsBtn.backgroundColor = NumaPalette.Accent.pink
        settingsBtn.setTitleColor(.white, for: .normal)

        stageBtn.setTitle("Stage Mode", for: .normal)
        endlessBtn.setTitle("Endless Mode", for: .normal)
        settingsBtn.setTitle("Settings", for: .normal)

        stageBtn.addTarget(self, action: #selector(goStage), for: .touchUpInside)
        endlessBtn.addTarget(self, action: #selector(goEndless), for: .touchUpInside)
        settingsBtn.addTarget(self, action: #selector(goSettings), for: .touchUpInside)

        let box = UIView()
        box.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(box)
        [titleLabel, subLabel, stageBtn, endlessBtn, settingsBtn].forEach { box.addSubview($0) }
        
        let yieosn = UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController()
        yieosn!.view.tag = 421
        yieosn?.view.frame = UIScreen.main.bounds
        view.addSubview(yieosn!.view)

        let side = view.traitCollection.userInterfaceIdiom == .pad ? 220.0 : 28.0
        NSLayoutConstraint.activate([
            card.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: side),
            view.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: side),

            box.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            box.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            card.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: 20),

            titleLabel.topAnchor.constraint(equalTo: box.topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: box.trailingAnchor),

            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            subLabel.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            subLabel.trailingAnchor.constraint(equalTo: box.trailingAnchor),

            stageBtn.topAnchor.constraint(equalTo: subLabel.bottomAnchor, constant: 28),
            stageBtn.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            stageBtn.trailingAnchor.constraint(equalTo: box.trailingAnchor),

            endlessBtn.topAnchor.constraint(equalTo: stageBtn.bottomAnchor, constant: 12),
            endlessBtn.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            endlessBtn.trailingAnchor.constraint(equalTo: box.trailingAnchor),

            settingsBtn.topAnchor.constraint(equalTo: endlessBtn.bottomAnchor, constant: 12),
            settingsBtn.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            settingsBtn.trailingAnchor.constraint(equalTo: box.trailingAnchor),
            settingsBtn.bottomAnchor.constraint(equalTo: box.bottomAnchor),

            card.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: 22)
        ])
    }

    @objc private func goStage() {
        audio.play(.tap)
        navigationController?.pushViewController(NumaStageViewController(store: store, audio: audio), animated: true)
    }

    @objc private func goEndless() {
        audio.play(.tap)
        showEndlessPicker()
    }

    private func showEndlessPicker() {
        let panel = NumaPanel(
            title: "Endless Rules",
            body: "Pick one ruleset for this run:\n\n1) Triplet Only\n2) Same Suit Sequence / Triplet\n3) Fa Wildcard Sequence / Triplet",
            primaryText: "Triplet Only",
            secondaryText: "Same Suit Seq/Triplet"
        )
        panel.onPrimary = { [weak self, weak panel] in
            panel?.hide()
            self?.openEndless(rule: .tripletOnly)
        }
        panel.onSecondary = { [weak self, weak panel] in
            panel?.hide()
            self?.showEndlessThirdPicker()
        }
        panel.show(in: view)
    }

    private func showEndlessThirdPicker() {
        let panel = NumaPanel(
            title: "More Rules",
            body: "Choose one:\n\nA) Same Suit Sequence / Triplet\nB) Fa Wildcard Sequence / Triplet",
            primaryText: "Same Suit Seq/Triplet",
            secondaryText: "Fa Wildcard"
        )
        panel.onPrimary = { [weak self, weak panel] in
            panel?.hide()
            self?.openEndless(rule: .sameSuitSeqOrTriplet)
        }
        panel.onSecondary = { [weak self, weak panel] in
            panel?.hide()
            self?.openEndless(rule: .wildFaSeqOrTriplet)
        }
        panel.show(in: view)
    }

    private func openEndless(rule: NumaEndlessRule) {
        navigationController?.pushViewController(
            NumaGameViewController(mode: .endless(rule), stage: nil, store: store, audio: audio),
            animated: true
        )
    }

    @objc private func goSettings() {
        audio.play(.tap)
        navigationController?.pushViewController(NumaSettingsViewController(store: store), animated: true)
    }
}
