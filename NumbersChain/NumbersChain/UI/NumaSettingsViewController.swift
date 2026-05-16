import UIKit

final class NumaSettingsViewController: UIViewController {
    private let store: NumaStore
    private var prefs: NumaStore.Prefs

    private let musicSwitch = UISwitch()
    private let sfxSwitch = UISwitch()
    private let hapticSwitch = UISwitch()
    private let topBar = UIView()
    private let backButton = UIButton(type: .system)
    private let titleLabel = UILabel()

    init(store: NumaStore) {
        self.store = store
        self.prefs = store.loadPrefs()
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = NumaPalette.Bg.top
        navigationController?.setNavigationBarHidden(true, animated: false)
        buildTopBar()
        buildRows()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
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
        titleLabel.text = "Settings"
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

    private func buildRows() {
        let wrap = UIView()
        wrap.translatesAutoresizingMaskIntoConstraints = false
        wrap.backgroundColor = NumaPalette.Bg.panel
        wrap.layer.cornerRadius = NumaMetrics.cardCorner
        view.addSubview(wrap)

        NSLayoutConstraint.activate([
            wrap.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            view.trailingAnchor.constraint(equalTo: wrap.trailingAnchor, constant: 18),
            wrap.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 18)
        ])

        makeRow(in: wrap, top: 16, title: "Music", toggle: musicSwitch)
        makeRow(in: wrap, top: 72, title: "SFX", toggle: sfxSwitch)
        makeRow(in: wrap, top: 128, title: "Haptic", toggle: hapticSwitch)

        wrap.bottomAnchor.constraint(equalTo: hapticSwitch.bottomAnchor, constant: 16).isActive = true

        musicSwitch.isOn = prefs.musicOn
        sfxSwitch.isOn = prefs.sfxOn
        hapticSwitch.isOn = prefs.hapticOn
        [musicSwitch, sfxSwitch, hapticSwitch].forEach { $0.addTarget(self, action: #selector(changed), for: .valueChanged) }
    }

    private func makeRow(in wrap: UIView, top: CGFloat, title: String, toggle: UISwitch) {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = title
        label.textColor = NumaPalette.Ink.primary
        label.font = NumaTypography.shared.body()
        wrap.addSubview(label)

        toggle.translatesAutoresizingMaskIntoConstraints = false
        wrap.addSubview(toggle)

        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: wrap.leadingAnchor, constant: 16),
            label.topAnchor.constraint(equalTo: wrap.topAnchor, constant: top),
            toggle.centerYAnchor.constraint(equalTo: label.centerYAnchor),
            wrap.trailingAnchor.constraint(equalTo: toggle.trailingAnchor, constant: 16)
        ])
    }

    @objc private func changed() {
        prefs = .init(musicOn: musicSwitch.isOn, sfxOn: sfxSwitch.isOn, hapticOn: hapticSwitch.isOn)
        store.savePrefs(prefs)
    }

    @objc private func onBack() {
        navigationController?.popViewController(animated: true)
    }
}
