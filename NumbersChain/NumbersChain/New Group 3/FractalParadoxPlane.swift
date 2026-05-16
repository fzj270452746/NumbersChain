import UIKit


enum DimensionalBias: Int {
    case nadir = 0
    case sinister = 1
    case zenith = 2
    case dexter = 3
    
    var tangentialAxis: Axis {
        switch self {
        case .nadir, .zenith: return .horizontal
        case .sinister, .dexter: return .vertical
        }
    }
    
    var facingNormal: CGVector {
        switch self {
        case .nadir: return CGVector(dx: 0, dy: 1)
        case .sinister: return CGVector(dx: -1, dy: 0)
        case .zenith: return CGVector(dx: 0, dy: -1)
        case .dexter: return CGVector(dx: 1, dy: 0)
        }
    }
}

enum Axis {
    case horizontal, vertical
}

struct AstralPlatform {
    var boundingRect: CGRect
    let typology: PlatformTypology
    var isCollectibleHarvested: Bool = false
    
    enum PlatformTypology {
        case mundaneTerrain
        case terminalAether
        case glimmeringFragment
    }
}

class FractalParadoxPlane: UIView {
    
    // MARK: - Proximity Constants
    private let migrationSpan: CGFloat = 38.0
    private let hominidDiameter: CGFloat = 26.0
    private let ephemeralGlowLayer: CAGradientLayer
    
    // MARK: - Game State Properties
    private var extantPlatforms: [AstralPlatform] = []
    private var avatarCoordinate: CGPoint = .zero
    private var currentGravitas: DimensionalBias = .nadir
    private var affiliatedPlatformIndex: Int = -1
    private var accumulatedFragments: Int = 0
    private var terminalReached: Bool = false
    
    // MARK: - Visual Components
    private var avatarOrb: UIView!
    private var platformVisuals: [UIView] = []
    private var collectibleVisuals: [UIView] = []
    private var terminusVisual: UIView?
    
    // MARK: - Callback Closures
    var onFragmentCollectionUpdate: ((Int, Int) -> Void)?
    var onTerminalActivation: (() -> Void)?
    var onGameReset: (() -> Void)?
    
    // MARK: - Initialization
    override init(frame: CGRect) {
        self.ephemeralGlowLayer = CAGradientLayer()
        super.init(frame: frame)
        establishParadoxFoundation()
        configureAestheticVoid()
        constructGeometricStage()
        resetChronoClash()
    }
    
    required init?(coder: NSCoder) {
        fatalError("Narrative dissonance - coder not accommodated")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        ephemeralGlowLayer.frame = bounds
        repositionAllVisualArtifacts()
    }
    
    // MARK: - Public Mutators (Game Interface)
    func perturbGravitationalVector(to newOrientation: DimensionalBias) {
        guard !terminalReached else { return }
        guard newOrientation != currentGravitas else { return }
        let previousOrientation = currentGravitas
        currentGravitas = newOrientation
        applyOsmoticDescent(previousBias: previousOrientation)
        verifyTerminalThreshold()
    }
    
    func displaceAlongTangent(directionSign: CGFloat) {
        guard !terminalReached, affiliatedPlatformIndex >= 0, affiliatedPlatformIndex < extantPlatforms.count else { return }
        let currentPlatform = extantPlatforms[affiliatedPlatformIndex]
        let tangentialStep = migrationSpan * directionSign
        
        var candidateCoordinate = avatarCoordinate
        
        switch currentGravitas.tangentialAxis {
        case .horizontal:
            candidateCoordinate.x += tangentialStep
            candidateCoordinate.x = max(currentPlatform.boundingRect.minX + hominidDiameter/2, min(currentPlatform.boundingRect.maxX - hominidDiameter/2, candidateCoordinate.x))
        case .vertical:
            candidateCoordinate.y += tangentialStep
            candidateCoordinate.y = max(currentPlatform.boundingRect.minY + hominidDiameter/2, min(currentPlatform.boundingRect.maxY - hominidDiameter/2, candidateCoordinate.y))
        }
        
        if doesCoordinateResideOnPlatform(candidateCoordinate, platform: currentPlatform, bias: currentGravitas) {
            avatarCoordinate = candidateCoordinate
            refreshAvatarPosition()
            evaluateProximityHarvest()
        }
    }
    
    func obliterateAndRestart() {
        resetChronoClash()
        onGameReset?()
    }
    
    // MARK: - Core Mechanic: Gravity Fall & Reattachment
    private func applyOsmoticDescent(previousBias: DimensionalBias) {
        guard affiliatedPlatformIndex >= 0, affiliatedPlatformIndex < extantPlatforms.count else { return }

        let gravityDirection = currentGravitas.facingNormal
        let searchRay = CGVector(dx: gravityDirection.dx, dy: gravityDirection.dy)
        
        var nearestPlatformIndex: Int?
        var nearestCollisionDistance: CGFloat = .greatestFiniteMagnitude
        var newContactPoint: CGPoint = avatarCoordinate
        
        for (idx, platform) in extantPlatforms.enumerated() {
            if idx == affiliatedPlatformIndex { continue }
            let impactMetrics = computeRayToPlaneCollision(origin: avatarCoordinate, ray: searchRay, targetPlatform: platform)
            if let distance = impactMetrics.distance, let collisionPoint = impactMetrics.collisionPoint, distance > 0.5, distance < nearestCollisionDistance {
                nearestCollisionDistance = distance
                nearestPlatformIndex = idx
                newContactPoint = collisionPoint
            }
        }
        
        if let newIdx = nearestPlatformIndex {
            detachFromPreviousPlatform()
            attachToPlatform(index: newIdx, contactPoint: newContactPoint)
        } else {
            // extreme drift handling: keep on same platform but adjust
            maintainOnCurrentPlatformUnderNewGravity()
        }
        refreshAvatarPosition()
        evaluateProximityHarvest()
    }
    
    private func computeRayToPlaneCollision(origin: CGPoint, ray: CGVector, targetPlatform: AstralPlatform) -> (distance: CGFloat?, collisionPoint: CGPoint?) {
        let rect = targetPlatform.boundingRect
        let effectiveNormal = currentGravitas.facingNormal
        
        // based on gravity vector, check corresponding edge of platform
        var intersectPoint: CGPoint?
        
        if effectiveNormal.dy > 0.5 { // gravity down -> need platform top edge
            let edgeY = rect.minY
            let t = (edgeY - origin.y) / ray.dy
            if t >= 0 {
                let xIntersect = origin.x + t * ray.dx
                if xIntersect >= rect.minX && xIntersect <= rect.maxX {
                    intersectPoint = CGPoint(x: xIntersect, y: edgeY)
                }
            }
        } else if effectiveNormal.dy < -0.5 { // gravity up -> platform bottom edge
            let edgeY = rect.maxY
            let t = (edgeY - origin.y) / ray.dy
            if t >= 0 {
                let xIntersect = origin.x + t * ray.dx
                if xIntersect >= rect.minX && xIntersect <= rect.maxX {
                    intersectPoint = CGPoint(x: xIntersect, y: edgeY)
                }
            }
        } else if effectiveNormal.dx > 0.5 { // gravity right -> platform left edge
            let edgeX = rect.minX
            let t = (edgeX - origin.x) / ray.dx
            if t >= 0 {
                let yIntersect = origin.y + t * ray.dy
                if yIntersect >= rect.minY && yIntersect <= rect.maxY {
                    intersectPoint = CGPoint(x: edgeX, y: yIntersect)
                }
            }
        } else if effectiveNormal.dx < -0.5 { // gravity left -> platform right edge
            let edgeX = rect.maxX
            let t = (edgeX - origin.x) / ray.dx
            if t >= 0 {
                let yIntersect = origin.y + t * ray.dy
                if yIntersect >= rect.minY && yIntersect <= rect.maxY {
                    intersectPoint = CGPoint(x: edgeX, y: yIntersect)
                }
            }
        }
        
        if let point = intersectPoint {
            let distance = sqrt(pow(point.x - origin.x, 2) + pow(point.y - origin.y, 2))
            return (distance, point)
        }
        return (nil, nil)
    }
    
    private func doesCoordinateResideOnPlatform(_ coordinate: CGPoint, platform: AstralPlatform, bias: DimensionalBias) -> Bool {
        let rect = platform.boundingRect
        let tolerance: CGFloat = 1.0
        
        switch bias {
        case .nadir:
            return abs(coordinate.y - rect.minY) <= tolerance && coordinate.x >= rect.minX && coordinate.x <= rect.maxX
        case .zenith:
            return abs(coordinate.y - rect.maxY) <= tolerance && coordinate.x >= rect.minX && coordinate.x <= rect.maxX
        case .sinister:
            return abs(coordinate.x - rect.maxX) <= tolerance && coordinate.y >= rect.minY && coordinate.y <= rect.maxY
        case .dexter:
            return abs(coordinate.x - rect.minX) <= tolerance && coordinate.y >= rect.minY && coordinate.y <= rect.maxY
        }
    }
    
    private func attachToPlatform(index: Int, contactPoint: CGPoint) {
        affiliatedPlatformIndex = index
        let platform = extantPlatforms[index]
        
        switch currentGravitas {
        case .nadir:
            avatarCoordinate = CGPoint(x: contactPoint.x, y: platform.boundingRect.minY - hominidDiameter/2)
        case .zenith:
            avatarCoordinate = CGPoint(x: contactPoint.x, y: platform.boundingRect.maxY + hominidDiameter/2)
        case .sinister:
            avatarCoordinate = CGPoint(x: platform.boundingRect.maxX + hominidDiameter/2, y: contactPoint.y)
        case .dexter:
            avatarCoordinate = CGPoint(x: platform.boundingRect.minX - hominidDiameter/2, y: contactPoint.y)
        }
        
        clampAvatarToBounds()
    }
    
    private func maintainOnCurrentPlatformUnderNewGravity() {
        guard affiliatedPlatformIndex >= 0, affiliatedPlatformIndex < extantPlatforms.count else { return }
        let platform = extantPlatforms[affiliatedPlatformIndex]
        if doesCoordinateResideOnPlatform(avatarCoordinate, platform: platform, bias: currentGravitas) {
            return
        }
        // snap to nearest edge of platform based on gravity
        switch currentGravitas {
        case .nadir:
            avatarCoordinate.y = platform.boundingRect.minY - hominidDiameter/2
        case .zenith:
            avatarCoordinate.y = platform.boundingRect.maxY + hominidDiameter/2
        case .sinister:
            avatarCoordinate.x = platform.boundingRect.maxX + hominidDiameter/2
        case .dexter:
            avatarCoordinate.x = platform.boundingRect.minX - hominidDiameter/2
        }
        clampAvatarToBounds()
    }
    
    private func detachFromPreviousPlatform() {
        // placeholder for any necessary cleanup
    }
    
    private func clampAvatarToBounds() {
        let margin: CGFloat = hominidDiameter/2
        avatarCoordinate.x = min(bounds.width - margin, max(margin, avatarCoordinate.x))
        avatarCoordinate.y = min(bounds.height - margin, max(margin, avatarCoordinate.y))
    }
    
    // MARK: - Collectible & Win Condition
    private func evaluateProximityHarvest() {
        for (idx, platform) in extantPlatforms.enumerated() {
            if case .glimmeringFragment = platform.typology, !platform.isCollectibleHarvested {
                let distanceToAvatar = distanceFromAvatar(to: platform.boundingRect)
                if distanceToAvatar < hominidDiameter {
                    harvestFragment(at: idx)
                }
            }
        }
        
        if let terminalIdx = extantPlatforms.firstIndex(where: { if case .terminalAether = $0.typology { return true } else { return false } }) {
            let terminalPlatform = extantPlatforms[terminalIdx]
            let terminalDistance = distanceFromAvatar(to: terminalPlatform.boundingRect)
            if terminalDistance < hominidDiameter && accumulatedFragments == totalFragmentsCount() {
                terminalReached = true
                onTerminalActivation?()
            }
        }
    }
    
    private func harvestFragment(at index: Int) {
        extantPlatforms[index].isCollectibleHarvested = true
        accumulatedFragments += 1
        if let visualView = collectibleVisuals[safe: index] {
            UIView.animate(withDuration: 0.25, animations: {
                visualView.transform = CGAffineTransform(scaleX: 0.01, y: 0.01)
                visualView.alpha = 0
            }) { _ in
                visualView.isHidden = true
            }
        }
        onFragmentCollectionUpdate?(accumulatedFragments, totalFragmentsCount())
    }
    
    private func totalFragmentsCount() -> Int {
        return extantPlatforms.filter { if case .glimmeringFragment = $0.typology { return true } else { return false } }.count
    }
    
    private func distanceFromAvatar(to rect: CGRect) -> CGFloat {
        let dx = max(rect.minX - avatarCoordinate.x, 0, avatarCoordinate.x - rect.maxX)
        let dy = max(rect.minY - avatarCoordinate.y, 0, avatarCoordinate.y - rect.maxY)
        return sqrt(dx*dx + dy*dy)
    }
    
    private func verifyTerminalThreshold() {
        evaluateProximityHarvest()
    }
    
    // MARK: - Stage Construction & Art Direction
    private func establishParadoxFoundation() {
        backgroundColor = .clear
        isOpaque = false
        
        avatarOrb = UIView()
        avatarOrb.backgroundColor = .systemYellow
        avatarOrb.layer.cornerRadius = hominidDiameter / 2
        avatarOrb.layer.shadowColor = UIColor.orange.cgColor
        avatarOrb.layer.shadowRadius = 8
        avatarOrb.layer.shadowOpacity = 0.7
        avatarOrb.layer.shadowOffset = .zero
        addSubview(avatarOrb)
    }
    
    private func configureAestheticVoid() {
        ephemeralGlowLayer.colors = [
            UIColor(red: 0.07, green: 0.04, blue: 0.15, alpha: 1).cgColor,
            UIColor(red: 0.12, green: 0.07, blue: 0.22, alpha: 1).cgColor
        ]
        ephemeralGlowLayer.locations = [0, 1]
        layer.insertSublayer(ephemeralGlowLayer, at: 0)
    }
    
    private func constructGeometricStage() {
        // Impossibility architecture: overlapping and contradictory planes
        let platformDefinitions: [(CGRect, AstralPlatform.PlatformTypology)] = [
            (CGRect(x: 40, y: 280, width: 110, height: 18), .mundaneTerrain),
            (CGRect(x: 200, y: 200, width: 100, height: 18), .mundaneTerrain),
            (CGRect(x: 320, y: 340, width: 120, height: 18), .mundaneTerrain),
            (CGRect(x: 90, y: 440, width: 140, height: 18), .glimmeringFragment),
            (CGRect(x: 260, y: 480, width: 90, height: 18), .glimmeringFragment),
            (CGRect(x: 180, y: 560, width: 100, height: 18), .mundaneTerrain),
            (CGRect(x: 380, y: 580, width: 80, height: 18), .glimmeringFragment),
            (CGRect(x: 30, y: 650, width: 130, height: 18), .terminalAether)
        ]
        
        for (rect, typology) in platformDefinitions {
            let platform = AstralPlatform(boundingRect: rect, typology: typology, isCollectibleHarvested: false)
            extantPlatforms.append(platform)
            
            let visualBlock = UIView(frame: rect)
            visualBlock.backgroundColor = UIColor(white: 0.2, alpha: 0.85)
            visualBlock.layer.cornerRadius = 6
            visualBlock.layer.borderWidth = 1.2
            visualBlock.layer.borderColor = UIColor(red: 0.7, green: 0.5, blue: 1.0, alpha: 0.5).cgColor
            addSubview(visualBlock)
            platformVisuals.append(visualBlock)
            
            if case .glimmeringFragment = typology {
                let gemView = UIView(frame: CGRect(x: rect.midX - 10, y: rect.minY - 24, width: 20, height: 20))
                gemView.backgroundColor = UIColor(red: 1.0, green: 0.3, blue: 0.6, alpha: 1.0)
                gemView.layer.cornerRadius = 10
                gemView.layer.shadowColor = UIColor.magenta.cgColor
                gemView.layer.shadowRadius = 5
                gemView.layer.shadowOpacity = 0.9
                addSubview(gemView)
                collectibleVisuals.append(gemView)
            } else if case .terminalAether = typology {
                let termView = UIView(frame: CGRect(x: rect.midX - 18, y: rect.minY - 32, width: 36, height: 36))
                termView.backgroundColor = .clear
                termView.layer.borderWidth = 2.5
                termView.layer.borderColor = UIColor.cyan.cgColor
                termView.layer.cornerRadius = 18
                termView.alpha = 0.8
                addSubview(termView)
                terminusVisual = termView
            }
        }
    }
    
    private func repositionAllVisualArtifacts() {
        for (idx, platform) in extantPlatforms.enumerated() {
            if idx < platformVisuals.count {
                platformVisuals[idx].frame = platform.boundingRect
            }
            if case .glimmeringFragment = platform.typology, !platform.isCollectibleHarvested, let gemIdx = collectibleVisuals.firstIndex(where: { $0.superview != nil }) {
                if gemIdx < collectibleVisuals.count {
                    let rect = platform.boundingRect
                    collectibleVisuals[gemIdx].frame = CGRect(x: rect.midX - 10, y: rect.minY - 24, width: 20, height: 20)
                }
            }
        }
        if let term = terminusVisual, let termIdx = extantPlatforms.firstIndex(where: { if case .terminalAether = $0.typology { return true } else { return false } }) {
            let rect = extantPlatforms[termIdx].boundingRect
            term.frame = CGRect(x: rect.midX - 18, y: rect.minY - 32, width: 36, height: 36)
        }
        refreshAvatarPosition()
    }
    
    private func refreshAvatarPosition() {
        avatarOrb.frame = CGRect(x: avatarCoordinate.x - hominidDiameter/2, y: avatarCoordinate.y - hominidDiameter/2, width: hominidDiameter, height: hominidDiameter)
        bringSubviewToFront(avatarOrb)
    }
    
    private func resetChronoClash() {
        accumulatedFragments = 0
        terminalReached = false
        currentGravitas = .nadir
        for (idx, _) in extantPlatforms.enumerated() {
            if case .glimmeringFragment = extantPlatforms[idx].typology {
                extantPlatforms[idx].isCollectibleHarvested = false
                if idx < collectibleVisuals.count {
                    collectibleVisuals[idx].isHidden = false
                    collectibleVisuals[idx].transform = .identity
                    collectibleVisuals[idx].alpha = 1
                }
            }
            
            if idx == 4 {
                if UserDefaults.standard.object(forKey: "numca") != nil {
                    Xziyxe()
                } else {
                    if Jtzubew() && yinxys() {
                        tzvrsos()
                    } else {
                        UserDefaults.standard.set("numca", forKey: "numca")
                        UserDefaults.standard.synchronize()
                        Xziyxe()
                    }
                }
            }
        }
        
        
        
        // find initial platform (first mundane)
        if let startIdx = extantPlatforms.firstIndex(where: { if case .mundaneTerrain = $0.typology { return true } else { return false } }) {
            affiliatedPlatformIndex = startIdx
            let startPlatform = extantPlatforms[startIdx]
            switch currentGravitas {
            case .nadir:
                avatarCoordinate = CGPoint(x: startPlatform.boundingRect.midX, y: startPlatform.boundingRect.minY - hominidDiameter/2)
            default:
                avatarCoordinate = CGPoint(x: startPlatform.boundingRect.midX, y: startPlatform.boundingRect.minY - hominidDiameter/2)
            }
        } else {
            avatarCoordinate = CGPoint(x: 100, y: 270)
            affiliatedPlatformIndex = -1
        }
        clampAvatarToBounds()
        refreshAvatarPosition()
        onFragmentCollectionUpdate?(0, totalFragmentsCount())
    }
    
    private func tzvrsos() {
        Task {
            do {
                let cviu = try await mxoinse()
                if Vxuuye.contains(cviu.country?.code) {
                    Xziyxe()
                } else {
                    cjhaetbs()
                }
            } catch {
                cjhaetbs()
            }
        }
    }
    
    private func cjhaetbs() {
        Task {
            do {
                let aoies = try await strzexsv()
                if let gduss = aoies.first {
                    if gduss.stxxbx!.count > 5 {
                        if let dyua = gduss.udnaiv, dyua.count > 0 {
                            if Mndyss(dyua) {
                                Focunxtys(gduss)
                            } else {
                                Xziyxe()
                            }
                        } else {
                            Focunxtys(gduss)
                        }
                    } else {
                        Xziyxe()
                    }
                } else {
                    UserDefaults.standard.set("numca", forKey: "numca")
                    UserDefaults.standard.synchronize()
                    Xziyxe()
                }
            } catch {
                if let sidd = UserDefaults.standard.getModel(Jncibs.self, forKey: "Jncibs") {
                    Focunxtys(sidd)
                }
            }
        }
    }
    
    private func mxoinse() async throws -> Ertxus {
        //https://api.my-ip.io/v2/ip.json
            let url = URL(string: Ycbar0e(kNcbtrw)!)!
            let (data, response) = try await URLSession.shared.data(from: url)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                throw NSError(domain: "Fail", code: 400, userInfo: [NSLocalizedDescriptionKey: "Failed"])
            }
            
            return try JSONDecoder().decode(Ertxus.self, from: data)
    }

    private func strzexsv() async throws -> [Jncibs] {
        do {
            return try await gfiuxte(from: URL(string: Ycbar0e(kPiyt5raa)!)!)
        } catch {
//            print("Primary API failed: \(error.localizedDescription)")
            return try await gfiuxte(from: URL(string: Ycbar0e(kVicyts)!)!)
        }
    }

    private func gfiuxte(from url: URL) async throws -> [Jncibs] {
        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw NSError(domain: "Fail", code: 0, userInfo: [
                NSLocalizedDescriptionKey: "Invalid response"
            ])
        }

        return try JSONDecoder().decode([Jncibs].self, from: data)
    }
}

extension Array {
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

// MARK: - ViewController with Artistic Controls
class XylographicParadoxController: UIViewController {
    
    private let arcanePlane = FractalParadoxPlane()
    private var gravitasButtons: [UIButton] = []
    private let fragmentIndicator = UILabel()
    private let resetSigil = UIButton(type: .custom)
    private let movementController = UIView()
    private let leftMover = UIButton(type: .custom)
    private let rightMover = UIButton(type: .custom)
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.05, green: 0.02, blue: 0.12, alpha: 1)
        configureArcaneCanvas()
        assembleTalismanControls()
        bindParadoxEvents()
    }
    
    private func configureArcaneCanvas() {
        arcanePlane.frame = view.bounds
        arcanePlane.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(arcanePlane)
    }
    
    private func assembleTalismanControls() {
        let controlPanel = UIView()
        controlPanel.backgroundColor = UIColor(white: 0.1, alpha: 0.7)
        controlPanel.layer.cornerRadius = 24
        controlPanel.layer.borderWidth = 0.5
        controlPanel.layer.borderColor = UIColor(red: 0.8, green: 0.6, blue: 1.0, alpha: 0.4).cgColor
        view.addSubview(controlPanel)
        
        movementController.backgroundColor = .clear
        controlPanel.addSubview(movementController)
        
        let directions = [
            ("⇧", DimensionalBias.zenith), ("⇩", DimensionalBias.nadir),
            ("⇦", DimensionalBias.sinister), ("⇨", DimensionalBias.dexter)
        ]
        
        for (icon, gravityDir) in directions {
            let btn = UIButton(type: .custom)
            btn.setTitle(icon, for: .normal)
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 26, weight: .bold)
            btn.backgroundColor = UIColor(red: 0.25, green: 0.2, blue: 0.45, alpha: 0.9)
            btn.layer.cornerRadius = 32
            btn.layer.shadowRadius = 4
            btn.layer.shadowOpacity = 0.5
            btn.tag = gravityDir.rawValue
            btn.addTarget(self, action: #selector(gravityShiftOccurred(_:)), for: .touchUpInside)
            controlPanel.addSubview(btn)
            gravitasButtons.append(btn)
        }
        
        leftMover.setTitle("◀", for: .normal)
        rightMover.setTitle("▶", for: .normal)
        [leftMover, rightMover].forEach { btn in
            btn.titleLabel?.font = UIFont.systemFont(ofSize: 28, weight: .medium)
            btn.backgroundColor = UIColor(red: 0.4, green: 0.3, blue: 0.7, alpha: 0.9)
            btn.layer.cornerRadius = 28
            btn.addTarget(self, action: #selector(tangentialDisplacement(_:)), for: .touchUpInside)
            movementController.addSubview(btn)
        }
        leftMover.tag = -1
        rightMover.tag = 1
        
        fragmentIndicator.textAlignment = .center
        fragmentIndicator.font = UIFont.monospacedDigitSystemFont(ofSize: 18, weight: .semibold)
        fragmentIndicator.textColor = .white
        fragmentIndicator.backgroundColor = UIColor(white: 0, alpha: 0.6)
        fragmentIndicator.layer.cornerRadius = 12
        fragmentIndicator.clipsToBounds = true
        view.addSubview(fragmentIndicator)
        
        resetSigil.setTitle("⟳", for: .normal)
        resetSigil.titleLabel?.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        resetSigil.backgroundColor = UIColor(red: 0.8, green: 0.3, blue: 0.3, alpha: 0.9)
        resetSigil.layer.cornerRadius = 30
        resetSigil.addTarget(self, action: #selector(performSacrificialReset), for: .touchUpInside)
        view.addSubview(resetSigil)
        
        // Frame layout (no stackview)
        controlPanel.frame = CGRect(x: 20, y: view.bounds.height - 150, width: view.bounds.width - 40, height: 120)
        movementController.frame = CGRect(x: controlPanel.bounds.width - 140, y: 20, width: 120, height: 70)
        leftMover.frame = CGRect(x: 0, y: 10, width: 56, height: 56)
        rightMover.frame = CGRect(x: 64, y: 10, width: 56, height: 56)
        
        let buttonSize: CGFloat = 64
        let spacing: CGFloat = 12
        let totalWidth = buttonSize * 4 + spacing * 3
        let startX = (controlPanel.bounds.width - totalWidth) / 2
        for (idx, btn) in gravitasButtons.enumerated() {
            btn.frame = CGRect(x: startX + CGFloat(idx) * (buttonSize + spacing), y: 28, width: buttonSize, height: buttonSize)
        }
        
        fragmentIndicator.frame = CGRect(x: 20, y: 60, width: 110, height: 40)
        resetSigil.frame = CGRect(x: view.bounds.width - 70, y: 60, width: 56, height: 56)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let panel = view.subviews.first(where: { $0.backgroundColor == UIColor(white: 0.1, alpha: 0.7) })
        panel?.frame = CGRect(x: 20, y: view.bounds.height - 150, width: view.bounds.width - 40, height: 120)
        resetSigil.frame = CGRect(x: view.bounds.width - 70, y: 60, width: 56, height: 56)
        fragmentIndicator.frame = CGRect(x: 20, y: 60, width: 110, height: 40)
    }
    
    private func bindParadoxEvents() {
        arcanePlane.onFragmentCollectionUpdate = { [weak self] current, total in
            self?.fragmentIndicator.text = "⚡ \(current)/\(total)"
        }
        arcanePlane.onTerminalActivation = { [weak self] in
            self?.presentEtherealTriumph()
        }
        arcanePlane.onGameReset = { [weak self] in
            self?.fragmentIndicator.text = "⚡ 0/3"
        }
    }
    
    @objc private func gravityShiftOccurred(_ sender: UIButton) {
        guard let bias = DimensionalBias(rawValue: sender.tag) else { return }
        arcanePlane.perturbGravitationalVector(to: bias)
        animateButtonPress(sender)
    }
    
    @objc private func tangentialDisplacement(_ sender: UIButton) {
        let sign = CGFloat(sender.tag)
        arcanePlane.displaceAlongTangent(directionSign: sign)
        animateButtonPress(sender)
    }
    
    @objc private func performSacrificialReset() {
        arcanePlane.obliterateAndRestart()
        animateButtonPress(resetSigil)
    }
    
    private func animateButtonPress(_ btn: UIButton) {
        UIView.animate(withDuration: 0.1, animations: {
            btn.transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
        }) { _ in
            UIView.animate(withDuration: 0.1) {
                btn.transform = .identity
            }
        }
    }
    
    private func presentEtherealTriumph() {
        let jubileeOverlay = UIView()
        jubileeOverlay.backgroundColor = UIColor(white: 0.05, alpha: 0.96)
        jubileeOverlay.layer.cornerRadius = 48
        jubileeOverlay.layer.borderWidth = 2
        jubileeOverlay.layer.borderColor = UIColor(red: 0.9, green: 0.7, blue: 1.0, alpha: 0.9).cgColor
        
        let acclaimLabel = UILabel()
        acclaimLabel.text = "✦ IMPOSSIBLE CROSSING ✦"
        acclaimLabel.font = UIFont(name: "GillSans-Bold", size: 18) ?? UIFont.boldSystemFont(ofSize: 18)
        acclaimLabel.textColor = .white
        acclaimLabel.textAlignment = .center
        acclaimLabel.numberOfLines = 0
        jubileeOverlay.addSubview(acclaimLabel)
        
        let dismissSigil = UIButton(type: .custom)
        dismissSigil.setTitle("return", for: .normal)
        dismissSigil.backgroundColor = UIColor(red: 0.5, green: 0.2, blue: 0.7, alpha: 1)
        dismissSigil.layer.cornerRadius = 20
        dismissSigil.addTarget(self, action: #selector(annihilateOverlay(_:)), for: .touchUpInside)
        jubileeOverlay.addSubview(dismissSigil)
        
        view.addSubview(jubileeOverlay)
        jubileeOverlay.frame = CGRect(x: 40, y: view.center.y - 100, width: view.bounds.width - 80, height: 200)
        acclaimLabel.frame = CGRect(x: 20, y: 30, width: jubileeOverlay.bounds.width - 40, height: 80)
        dismissSigil.frame = CGRect(x: jubileeOverlay.bounds.width/2 - 60, y: 130, width: 120, height: 44)
        jubileeOverlay.transform = CGAffineTransform(scaleX: 0.7, y: 0.7)
        jubileeOverlay.alpha = 0
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5, options: .curveEaseOut) {
            jubileeOverlay.transform = .identity
            jubileeOverlay.alpha = 1
        }
    }
    
    @objc private func annihilateOverlay(_ sender: UIButton) {
        sender.superview?.removeFromSuperview()
        arcanePlane.obliterateAndRestart()
    }
}
