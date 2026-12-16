import AppKit
import SpriteKit
import TinySeasonsCore

@MainActor
final class SnowfallScene: SKScene {
    private let emitter = SKEmitterNode()
    private var policy: SnowfallPolicy?

    override init(size: CGSize) {
        super.init(size: size)
        backgroundColor = .clear
        scaleMode = .resizeFill

        emitter.particleTexture = Self.makeSnowTexture()
        emitter.particleBlendMode = .alpha
        emitter.particleScale = 0.28
        emitter.particleScaleRange = 0.33
        emitter.particleAlpha = 0.62
        emitter.particleAlphaRange = 0.55
        emitter.particleSpeed = 78
        emitter.particleSpeedRange = 60
        emitter.emissionAngle = -.pi / 2
        emitter.emissionAngleRange = 0.24
        addChild(emitter)
    }

    required init?(coder: NSCoder) { nil }

    func apply(_ policy: SnowfallPolicy) {
        let starting = self.policy == nil
        self.policy = policy
        updateEmitter()
        if starting { emitter.advanceSimulationTime(10) }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        updateEmitter()
    }

    override func update(_ currentTime: TimeInterval) {
        emitter.xAcceleration = 6 + CGFloat(sin(currentTime / 4)) * 5
    }

    private func updateEmitter() {
        guard let policy else { return }
        emitter.position = CGPoint(x: size.width / 2, y: size.height + 10)
        emitter.particlePositionRange = CGVector(dx: size.width + 160, dy: 8)
        emitter.particleLifetime = (size.height + 30) / 58
        emitter.particleLifetimeRange = 0
        emitter.particleBirthRate = CGFloat(policy.birthRate(width: Double(size.width)))
    }

    private static func makeSnowTexture() -> SKTexture {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { bounds in
            NSColor.white.withAlphaComponent(0.24).setFill()
            NSBezierPath(ovalIn: bounds.insetBy(dx: 1, dy: 1)).fill()
            NSColor.white.setFill()
            NSBezierPath(ovalIn: bounds.insetBy(dx: 4, dy: 4)).fill()
            return true
        }
        return SKTexture(image: image)
    }
}
