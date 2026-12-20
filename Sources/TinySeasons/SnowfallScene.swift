import AppKit
import SpriteKit
import TinySeasonsCore

@MainActor
protocol SceneTheme: AnyObject {
    var root: SKNode { get }
    func resize(to size: CGSize)
    func update(time: TimeInterval, snowDensity: Double)
}

@MainActor
final class SnowfallScene: SKScene {
    private let theme: SceneTheme
    private let emitters: [SKEmitterNode]
    private let speeds: [CGFloat] = [34, 58, 94]
    private var policy: SnowfallPolicy?
    private var emitsSnow = false
    private var themeTime: TimeInterval = 0
    private var lastUpdate: TimeInterval?

    init(size: CGSize, theme: SceneTheme) {
        self.theme = theme
        let texture = Self.makeSnowTexture()
        emitters = (0..<3).map { _ in SKEmitterNode() }
        super.init(size: size)
        backgroundColor = .clear
        scaleMode = .resizeFill
        addChild(theme.root)
        theme.resize(to: size)

        for (index, emitter) in emitters.enumerated() {
            let depth = CGFloat(index)
            emitter.zPosition = [-4, 4, 18][index]
            emitter.particleTexture = texture
            emitter.particleBlendMode = .alpha
            emitter.particleScale = 0.11 + depth * 0.12
            emitter.particleScaleRange = 0.1 + depth * 0.05
            emitter.particleAlpha = 0.32 + depth * 0.2
            emitter.particleAlphaRange = 0.25 + depth * 0.05
            emitter.particleSpeed = speeds[index]
            emitter.particleSpeedRange = speeds[index] * 0.36
            emitter.emissionAngle = -.pi / 2
            emitter.emissionAngleRange = 0.28 + depth * 0.08
            addChild(emitter)
        }
    }

    required init?(coder: NSCoder) { nil }

    func apply(_ policy: SnowfallPolicy, snowfall: Bool) {
        let previouslyEmitting = emitsSnow
        self.policy = policy
        emitsSnow = snowfall && policy.isVisible
        updateEmitters()
        if previouslyEmitting != emitsSnow {
            for emitter in emitters {
                emitter.resetSimulation()
                if emitsSnow { emitter.advanceSimulationTime(6) }
            }
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        theme.resize(to: size)
        updateEmitters()
    }

    override func update(_ currentTime: TimeInterval) {
        for (index, emitter) in emitters.enumerated() where emitsSnow {
            let depth = Double(index)
            let gust = sin(currentTime * 0.19) * 1.7
            let eddy = sin(currentTime * 0.61 + depth * 1.4) * (0.8 + depth * 0.4)
            emitter.xAcceleration = CGFloat(gust + eddy)
        }
        let step = min(0.15, max(0, currentTime - (lastUpdate ?? currentTime)))
        lastUpdate = currentTime
        themeTime += step * Double(speed)
        theme.update(time: themeTime, snowDensity: emitsSnow ? policy?.density ?? 0 : 0)
    }

    private func updateEmitters() {
        guard let policy else { return }
        let rate = emitsSnow ? policy.birthRate(width: Double(size.width)) : 0
        let fractions = [0.52, 0.32, 0.16]
        for (index, emitter) in emitters.enumerated() {
            emitter.position = CGPoint(x: size.width / 2, y: size.height + 15)
            emitter.particlePositionRange = CGVector(dx: size.width + 220, dy: 8)
            emitter.particleLifetime = min(34, (size.height + 50) / (speeds[index] * 0.8))
            let crystal = policy.look == .vivid && index == 2
            emitter.particleTexture = crystal ? Self.makeCrystalTexture() : Self.makeSnowTexture()
            emitter.particleAlpha = min(0.95, (0.32 + CGFloat(index) * 0.2) * CGFloat(policy.look.snowBrightness))
            emitter.particleScale = crystal ? 0.47 : 0.11 + CGFloat(index) * 0.12
            emitter.particleRotationRange = crystal ? .pi : 0
            emitter.particleRotationSpeed = crystal ? 0.28 : 0
            emitter.particleBirthRate = CGFloat(rate * fractions[index] * (crystal ? 0.5 : 1))
        }
    }

    private static var snowTexture: SKTexture?
    private static var crystalTexture: SKTexture?

    private static func makeCrystalTexture() -> SKTexture {
        if let crystalTexture { return crystalTexture }
        let image = NSImage(size: NSSize(width: 36, height: 36), flipped: false) { _ in
            let path = NSBezierPath()
            path.lineCapStyle = .round
            for index in 0..<6 {
                let angle = CGFloat(index) * .pi / 3
                let center = CGPoint(x: 18, y: 18)
                let tip = CGPoint(x: center.x + cos(angle) * 14, y: center.y + sin(angle) * 14)
                path.move(to: center)
                path.line(to: tip)
                for side in [-1.0, 1.0] as [CGFloat] {
                    let branchAngle = angle + side * 2.4
                    path.move(to: CGPoint(x: center.x + cos(angle) * 10, y: center.y + sin(angle) * 10))
                    path.line(to: CGPoint(x: tip.x + cos(branchAngle) * 9, y: tip.y + sin(branchAngle) * 9))
                }
            }
            NSColor.white.withAlphaComponent(0.36).setStroke()
            path.lineWidth = 3.5
            path.stroke()
            NSColor.white.setStroke()
            path.lineWidth = 1.4
            path.stroke()
            return true
        }
        let texture = SKTexture(image: image)
        crystalTexture = texture
        return texture
    }

    private static func makeSnowTexture() -> SKTexture {
        if let snowTexture { return snowTexture }
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { bounds in
            for inset in 1...6 {
                let edge = CGFloat(inset)
                NSColor(srgbRed: 0.93 + edge * 0.009, green: 0.97, blue: 1,
                        alpha: 0.06 + edge * 0.055).setFill()
                NSBezierPath(ovalIn: bounds.insetBy(dx: edge, dy: edge)).fill()
            }
            return true
        }
        let texture = SKTexture(image: image)
        snowTexture = texture
        return texture
    }
}
