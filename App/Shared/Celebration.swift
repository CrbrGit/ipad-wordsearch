import SpriteKit
import SwiftUI

/// The show at the end of a game. A different one each time.
enum Celebration: String, CaseIterable {
    case confetti, balloons, fireworks, stars

    var symbol: String {
        switch self {
        case .confetti: "🎉"
        case .balloons: "🎈"
        case .fireworks: "🎆"
        case .stars: "🏆"
        }
    }

    /// Any but the last one. The tests choose with the launch argument `-celebration`.
    static func next() -> Celebration {
        let defaults = UserDefaults.standard
        if let chosen = defaults.string(forKey: "celebration").flatMap(Celebration.init) { return chosen }
        let last = defaults.string(forKey: "lastCelebration")
        let next = allCases.filter { $0.rawValue != last }.randomElement() ?? .confetti
        defaults.set(next.rawValue, forKey: "lastCelebration")
        return next
    }

    /// Built around the middle of the screen; removes itself when over.
    func make(size: CGSize) -> SKNode {
        let node = SKNode()
        node.zPosition = 20_000
        switch self {
        case .confetti: Self.addConfetti(to: node, size: size)
        case .balloons: Self.addBalloons(to: node, size: size)
        case .fireworks: Self.addFireworks(to: node, size: size)
        case .stars: Self.addStars(to: node, size: size)
        }
        node.run(.sequence([.wait(forDuration: 15), .removeFromParent()]))
        return node
    }

    private static let colors: [UIColor] = [.systemRed, .systemYellow, .systemGreen, .systemBlue, .systemPink, .systemOrange]

    // MARK: Confetti

    private static func addConfetti(to node: SKNode, size: CGSize) {
        for color in colors {
            let rain = paper(color)
            rain.position = CGPoint(x: 0, y: size.height / 2 + 20)
            rain.particlePositionRange = CGVector(dx: size.width, dy: 0)
            rain.particleBirthRate = 25
            rain.numParticlesToEmit = 130
            rain.particleLifetime = 7
            rain.emissionAngle = -.pi / 2
            rain.emissionAngleRange = .pi / 4
            rain.particleSpeed = 190
            rain.particleSpeedRange = 90
            rain.yAcceleration = -60
            node.addChild(rain)
            // Two cannons shoot from the lower corners.
            for side in [-1.0, 1.0] {
                let cannon = paper(color)
                cannon.position = CGPoint(x: side * size.width / 2, y: -size.height / 2)
                cannon.particleBirthRate = 160
                cannon.numParticlesToEmit = 30
                cannon.particleLifetime = 4
                cannon.emissionAngle = .pi / 2 + side * 0.45
                cannon.emissionAngleRange = 0.5
                cannon.particleSpeed = size.height * 1.05
                cannon.particleSpeedRange = size.height * 0.5
                cannon.yAcceleration = -size.height * 0.6
                node.addChild(cannon)
            }
        }
    }

    private static func paper(_ color: UIColor) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = paperTexture
        emitter.particleColor = color
        emitter.particleColorBlendFactor = 1
        emitter.particleRotationRange = .pi * 2
        emitter.particleRotationSpeed = 3
        emitter.particleScale = 1
        emitter.particleScaleRange = 0.6
        return emitter
    }

    private static let paperTexture = texture(CGSize(width: 10, height: 6)) { context in
        UIColor.white.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 10, height: 6))
    }

    // MARK: Balloons

    private static func addBalloons(to node: SKNode, size: CGSize) {
        let textures = colors.map(balloon)
        for i in 0..<26 {
            let balloon = SKSpriteNode(texture: textures[i % textures.count])
            balloon.setScale(.random(in: 0.7...1.25))
            balloon.zPosition = CGFloat(i)
            let height = balloon.size.height
            balloon.position = CGPoint(x: .random(in: -0.48...0.48) * size.width, y: -size.height / 2 - height)
            let rise = SKAction.moveBy(x: .random(in: -60...60), y: size.height + 2 * height, duration: .random(in: 5...8))
            let sway = SKAction.rotate(toAngle: 0.09, duration: 1.1), back = SKAction.rotate(toAngle: -0.09, duration: 1.1)
            for action in [rise, sway, back] { action.timingMode = action === rise ? .linear : .easeInEaseOut }
            balloon.run(.sequence([.wait(forDuration: Double(i) * 0.22), .group([rise, .repeat(.sequence([sway, back]), count: 4)]), .removeFromParent()]))
            node.addChild(balloon)
        }
    }

    private static func balloon(_ color: UIColor) -> SKTexture {
        texture(CGSize(width: 90, height: 210)) { context in
            let c = context.cgContext
            c.setStrokeColor(UIColor(white: 1, alpha: 0.8).cgColor)
            c.setLineWidth(1.5)
            c.move(to: CGPoint(x: 45, y: 112))
            c.addCurve(to: CGPoint(x: 45, y: 208), control1: CGPoint(x: 60, y: 145), control2: CGPoint(x: 30, y: 175))
            c.strokePath()
            color.setFill()
            c.move(to: CGPoint(x: 45, y: 104)); c.addLine(to: CGPoint(x: 37, y: 116)); c.addLine(to: CGPoint(x: 53, y: 116)); c.fillPath()
            c.fillEllipse(in: CGRect(x: 2, y: 2, width: 86, height: 106))
            UIColor(white: 1, alpha: 0.45).setFill()
            c.translateBy(x: 30, y: 32)
            c.rotate(by: 0.5)
            c.fillEllipse(in: CGRect(x: -8, y: -15, width: 16, height: 30))
        }
    }

    // MARK: Fireworks

    private static func addFireworks(to node: SKNode, size: CGSize) {
        // Darker surroundings let the light stand out, also over a bright picture.
        let night = SKSpriteNode(color: .black, size: CGSize(width: size.width * 2, height: size.height * 2))
        night.alpha = 0
        night.run(.sequence([.fadeAlpha(to: 0.6, duration: 0.6), .wait(forDuration: 9), .fadeOut(withDuration: 1.5), .removeFromParent()]))
        node.addChild(night)
        for i in 0..<16 {
            let target = CGPoint(x: .random(in: -0.4...0.4) * size.width, y: .random(in: 0.02...0.4) * size.height)
            let color = colors[i % colors.count]
            let rocket = SKSpriteNode(texture: sparkTexture, size: CGSize(width: 12, height: 26))
            rocket.position = CGPoint(x: target.x * 0.6, y: -size.height / 2 - 30)
            rocket.blendMode = .add
            rocket.zPosition = 1
            let rise = SKAction.move(to: target, duration: 0.85)
            rise.timingMode = .easeOut
            let start = i < 13 ? 0.3 + Double(i) * 0.58 : 8.4
            rocket.run(.sequence([.wait(forDuration: start), rise, .run { [weak node] in node?.addChild(burst(color, at: target)) }, .removeFromParent()]))
            node.addChild(rocket)
        }
    }

    private static func burst(_ color: UIColor, at position: CGPoint) -> SKNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = sparkTexture
        emitter.particleColor = color
        emitter.particleColorBlendFactor = 0.75
        emitter.particleBlendMode = .add
        emitter.position = position
        emitter.zPosition = 1
        emitter.particleBirthRate = 4000
        emitter.numParticlesToEmit = 130
        emitter.particleLifetime = 1.7
        emitter.particleLifetimeRange = 0.6
        emitter.emissionAngleRange = .pi * 2
        emitter.particleSpeed = 210
        emitter.particleSpeedRange = 170
        emitter.yAcceleration = -110
        emitter.particleScale = 0.9
        emitter.particleScaleSpeed = -0.4
        emitter.particleAlphaSpeed = -0.55
        emitter.run(.sequence([.wait(forDuration: 2.5), .removeFromParent()]))
        return emitter
    }

    private static let sparkTexture = texture(CGSize(width: 16, height: 16)) { context in
        let shades = [UIColor.white.cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: nil, colors: shades, locations: [0.15, 1]) else { return }
        let centre = CGPoint(x: 8, y: 8)
        context.cgContext.drawRadialGradient(gradient, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 8, options: [])
    }

    // MARK: Stars

    private static func addStars(to node: SKNode, size: CGSize) {
        let burst = star()
        burst.particleBirthRate = 400
        burst.numParticlesToEmit = 110
        burst.particleLifetime = 3
        burst.emissionAngleRange = .pi * 2
        burst.particleSpeed = size.width * 0.38
        burst.particleSpeedRange = size.width * 0.3
        burst.particleAlphaSpeed = -0.33
        node.addChild(burst)
        let rain = star()
        rain.position = CGPoint(x: 0, y: size.height / 2 + 30)
        rain.particlePositionRange = CGVector(dx: size.width, dy: 0)
        rain.particleBirthRate = 22
        rain.numParticlesToEmit = 170
        rain.particleLifetime = 9
        rain.emissionAngle = -.pi / 2
        rain.emissionAngleRange = 0.4
        rain.particleSpeed = 150
        rain.particleSpeedRange = 70
        node.addChild(rain)
    }

    private static func star() -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = starTexture
        emitter.particleScale = 0.75
        emitter.particleScaleRange = 0.7
        emitter.particleRotationRange = .pi * 2
        emitter.particleRotationSpeed = 1.6
        return emitter
    }

    private static let starTexture = texture(CGSize(width: 40, height: 40)) { context in
        let path = UIBezierPath()
        for i in 0..<10 {
            let angle = Double(i) * .pi / 5 - .pi / 2, radius = i.isMultiple(of: 2) ? 18.0 : 8.0
            let point = CGPoint(x: 20 + cos(angle) * radius, y: 20 + sin(angle) * radius)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.close()
        path.lineJoinStyle = .round
        path.lineWidth = 2.5
        UIColor(red: 1, green: 0.8, blue: 0.1, alpha: 1).setFill()
        UIColor(red: 0.85, green: 0.55, blue: 0, alpha: 1).setStroke()
        path.stroke()
        path.fill()
    }

    private static func texture(_ size: CGSize, draw: (UIGraphicsImageRendererContext) -> Void) -> SKTexture {
        SKTexture(image: UIGraphicsImageRenderer(size: size).image(actions: draw))
    }
}

/// The show over the whole screen; touches go through it.
struct CelebrationView: View {
    @State private var scene: SKScene
    init(_ celebration: Celebration, size: CGSize) {
        let scene = SKScene(size: size)
        scene.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        scene.backgroundColor = .clear
        scene.addChild(celebration.make(size: size))
        _scene = State(initialValue: scene)
    }
    var body: some View {
        SpriteView(scene: scene, options: [.allowsTransparency]).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}
