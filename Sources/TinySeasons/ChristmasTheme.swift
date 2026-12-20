import AppKit
import SpriteKit
import TinySeasonsCore

@MainActor
final class ChristmasTheme: ConfigurableSceneTheme {
    let root = SKNode()
    private let scenery = SKNode()
    private let visitors = SKNode()
    private let bank = SKShapeNode()
    private var size = CGSize.zero
    private var options = ChristmasOptions(features: [])
    private var lowPower = false
    private var characterSize: CGFloat = 1
    private var activity = 1.0
    private var santaClock = RandomEventClock()
    private var eventClock = RandomEventClock()
    private var visits: [ChristmasFeature: RandomEventClock] = [:]
    private var lastTime: TimeInterval?
    private var depth: CGFloat = 0
    private var lastEvent: ChristmasFeature?

    init() {
        root.addChild(bank)
        root.addChild(scenery)
        root.addChild(visitors)
        bank.fillColor = .white
        let powder = NSImage(size: CGSize(width: 8, height: 48), flipped: false) { bounds in
            NSGradient(colors: [
                NSColor(srgbRed: 0.70, green: 0.81, blue: 0.94, alpha: 0.75),
                NSColor(srgbRed: 0.96, green: 0.99, blue: 1, alpha: 0.94),
                NSColor.white.withAlphaComponent(0.44)
            ])?.draw(in: bounds, angle: 90)
            return true
        }
        bank.fillTexture = SKTexture(image: powder)
        bank.strokeColor = .clear
        bank.zPosition = -6
        bank.isHidden = true
    }

    func configure(_ next: ChristmasOptions, lowPower: Bool, preferences: DesktopPreferences) {
        let previousSize = characterSize
        let nextSize = CGFloat(preferences.characterSize)
        let activityChanged = activity != preferences.intensity
        guard options != next || self.lowPower != lowPower || previousSize != nextSize || activityChanged else { return }
        characterSize = nextSize
        activity = preferences.intensity
        if previousSize != nextSize { visitors.removeAllChildren() }
        if activityChanged {
            santaClock.reset()
            eventClock.reset()
            visits.removeAll()
            if activity == 0 { visitors.removeAllChildren() }
        }
        let changed = options.features.symmetricDifference(next.features)
        if changed.contains(.santa) || next.santaInterval != options.santaInterval || self.lowPower != lowPower {
            santaClock.reset()
        }
        if !changed.isDisjoint(with: [.stars, .presents]) || next.eventInterval != options.eventInterval || self.lowPower != lowPower {
            eventClock.reset()
        }
        for feature in changed {
            visitors.childNode(withName: feature.rawValue)?.removeFromParent()
            visits.removeValue(forKey: feature)
        }
        if changed.contains(.accumulation) { depth = 0 }
        options = next
        self.lowPower = lowPower
        bank.isHidden = !next.features.contains(.accumulation)
        if !changed.isDisjoint(with: [.trees, .lights, .snowmen]) || scenery.children.isEmpty || previousSize != nextSize {
            rebuildScenery()
        }
    }

    func resize(to size: CGSize) {
        self.size = size
        rebuildScenery()
        visitors.removeAllChildren()
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: size.width, y: 0))
        path.addLine(to: CGPoint(x: size.width, y: 12))
        path.addQuadCurve(to: CGPoint(x: size.width * 0.58, y: 9),
                          control: CGPoint(x: size.width * 0.79, y: 28))
        path.addQuadCurve(to: CGPoint(x: 0, y: 15),
                          control: CGPoint(x: size.width * 0.25, y: 22))
        path.closeSubpath()
        bank.path = path
    }

    func update(time: TimeInterval, snowDensity: Double) {
        let elapsed = min(0.15, max(0, time - (lastTime ?? time)))
        lastTime = time
        if options.features.contains(.accumulation) {
            depth = min(1, max(0, depth + CGFloat(elapsed * (snowDensity > 0 ? snowDensity / 36 : -0.05))))
            bank.yScale = max(0.001, depth)
        }
        guard activity > 0 else { return }
        let slowdown = (lowPower ? 1.6 : 1.0) / max(0.2, activity)
        if options.features.contains(.santa),
           santaClock.isDue(at: time, interval: options.santaInterval * slowdown, firstInterval: 8, sample: Self.sample) {
            flySanta()
        }
        let eventOptions = [ChristmasFeature.stars, .presents].filter { options.features.contains($0) }
        if !eventOptions.isEmpty,
           eventClock.isDue(at: time, interval: options.eventInterval * slowdown, sample: Self.sample) {
            let alternatives = eventOptions.filter { $0 != lastEvent }
            if let event = alternatives.randomElement() ?? eventOptions.first {
                lastEvent = event
                if event == .stars { shootStar() } else { dropPresent() }
            }
        }
        for (feature, interval) in [(ChristmasFeature.penguins, 24.0), (.reindeer, 33.0)]
            where options.features.contains(feature) {
            if visits[feature, default: RandomEventClock()].isDue(
                at: time, interval: interval * slowdown, sample: Self.sample
            ) {
                walk(feature)
            }
        }
    }

    private func rebuildScenery() {
        scenery.removeAllChildren()
        guard size.width > 0 else { return }
        if options.features.contains(.trees) {
            addTree(at: size.width * 0.13, scale: 0.72)
            if size.width > 690 { addTree(at: size.width * 0.86, scale: 0.91) }
        }
        if options.features.contains(.snowmen) {
            let snowman = ChristmasArt.sprite("snowman")
            snowman.anchorPoint = CGPoint(x: 0.5, y: 0)
            snowman.position = CGPoint(x: size.width * 0.26, y: 12)
            snowman.zPosition = 2
            snowman.setScale(0.68 * characterSize)
            let lean = SKAction.rotate(toAngle: 0.055, duration: 2.4)
            let recover = SKAction.rotate(toAngle: -0.055, duration: 2.8)
            lean.timingMode = .easeInEaseOut
            recover.timingMode = .easeInEaseOut
            snowman.run(.repeatForever(.sequence([lean, recover])))
            snowman.run(.repeatForever(.sequence([
                .wait(forDuration: 5, withRange: 4), .scaleY(to: 0.63 * characterSize, duration: 0.16),
                .scaleY(to: 0.71 * characterSize, duration: 0.23), .scaleY(to: 0.68 * characterSize, duration: 0.32)
            ])))
            animateEyes(snowman, name: "snowman")
            scenery.addChild(snowman)
        }
    }

    private func addTree(at x: CGFloat, scale: CGFloat) {
        let tree = ChristmasArt.sprite("tree")
        tree.anchorPoint = CGPoint(x: 0.5, y: 0)
        tree.position = CGPoint(x: x, y: 8)
        tree.setScale(scale)
        scenery.addChild(tree)
        guard options.features.contains(.lights) else { return }
        let points: [CGPoint] = [.init(x: -4, y: 120), .init(x: 9, y: 101), .init(x: -17, y: 84),
                                 .init(x: 17, y: 76), .init(x: -30, y: 59), .init(x: -1, y: 50),
                                 .init(x: 30, y: 42), .init(x: -20, y: 32)]
        for point in points {
            let bulb = ChristmasArt.sprite("glow")
            bulb.position = point
            bulb.zPosition = 1
            bulb.alpha = CGFloat.random(in: 0.12...0.42)
            bulb.run(.repeatForever(.sequence([
                .wait(forDuration: Double.random(in: 0.3...1.8)),
                .fadeAlpha(to: 0.92, duration: Double.random(in: 0.8...1.4)), .fadeAlpha(to: 0.10, duration: 1.1)
            ])))
            tree.addChild(bulb)
        }
    }

    private func flySanta() {
        let team = SKNode()
        let sleigh = ChristmasArt.sprite("sleigh")
        team.addChild(sleigh)
        for index in 0..<3 {
            let deer = ChristmasArt.sprite("reindeer")
            deer.setScale(0.64)
            deer.position = CGPoint(x: CGFloat(97 + index * 56), y: CGFloat(6 + index * 4))
            let hop: CGFloat = 4 + CGFloat(index)
            let stride = SKAction.sequence([.moveBy(x: 0, y: hop, duration: 0.29),
                                            .moveBy(x: 0, y: -hop, duration: 0.29)])
            deer.run(.sequence([.wait(forDuration: Double(index) * 0.1), .repeatForever(stride)]))
            animateStride(deer, name: "reindeer", phase: Double(index) * 0.10)
            team.addChild(deer)
        }
        let reins = SKShapeNode()
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 35, y: 0))
        path.addQuadCurve(to: CGPoint(x: 220, y: 17), control: CGPoint(x: 120, y: -16))
        reins.path = path
        reins.strokeColor = .systemOrange
        reins.zPosition = -1
        team.addChild(reins)
        let magic = SKEmitterNode()
        magic.particleTexture = ChristmasArt.texture("glow")
        magic.particleBirthRate = lowPower ? 5 : 13
        magic.particleLifetime = 0.75
        magic.particleLifetimeRange = 0.35
        magic.particleScale = 0.13
        magic.particleScaleRange = 0.12
        magic.particleAlpha = 0.75
        magic.particleAlphaSpeed = -0.9
        magic.particleSpeed = 24
        magic.particleSpeedRange = 16
        magic.emissionAngle = .pi
        magic.emissionAngleRange = 0.9
        magic.position = CGPoint(x: -51, y: -19)
        magic.targetNode = visitors
        team.addChild(magic)
        team.setScale(characterSize)
        traverse(team, feature: .santa, margin: 260 * characterSize, altitude: size.height * CGFloat.random(in: 0.55...0.77),
                 speed: 155, amplitude: 14, alwaysForward: true)
    }

    private func walk(_ feature: ChristmasFeature) {
        let name = feature == .penguins ? "penguin" : "reindeer"
        let character = ChristmasArt.sprite(name)
        character.setScale((feature == .penguins ? 0.53 : 0.61) * characterSize)
        character.anchorPoint = CGPoint(x: 0.5, y: 0)
        let step = SKAction.sequence([.rotate(toAngle: 0.10, duration: 0.21),
                                      .rotate(toAngle: -0.10, duration: 0.21)])
        character.run(.repeatForever(step))
        animateStride(character, name: name)
        let actor = SKNode()
        actor.addChild(character)
        traverse(actor, feature: feature, margin: 55, altitude: feature == .penguins ? 14 : 23,
                 speed: feature == .penguins ? 60 : 85, amplitude: 3)
    }

    private func animateEyes(_ node: SKSpriteNode, name: String) {
        guard let open = ChristmasArt.texture(name), let closed = ChristmasArt.texture(name + "-blink") else { return }
        node.run(.repeatForever(.sequence([
            .wait(forDuration: 4.4, withRange: 3), .setTexture(closed),
            .wait(forDuration: 0.13), .setTexture(open)
        ])))
    }

    private func animateStride(_ node: SKSpriteNode, name: String, phase: Double = 0) {
        guard let rest = ChristmasArt.texture(name),
              let first = ChristmasArt.texture(name + "-step-1"),
              let second = ChristmasArt.texture(name + "-step-2"),
              let blink = ChristmasArt.texture(name + "-blink") else { return }
        let cycle = SKAction.animate(with: [first, rest, second, rest], timePerFrame: 0.13)
        let stride = SKAction.sequence([
            .repeat(cycle, count: 7), .setTexture(blink), .wait(forDuration: 0.13), .setTexture(rest)
        ])
        node.run(.sequence([.wait(forDuration: phase), .repeatForever(stride)]))
    }

    private func traverse(_ actor: SKNode, feature: ChristmasFeature, margin: CGFloat, altitude: CGFloat,
                          speed: CGFloat, amplitude: CGFloat, alwaysForward: Bool = false) {
        guard visitors.childNode(withName: feature.rawValue) == nil else { return }
        let forward = alwaysForward || Bool.random()
        let start = forward ? -margin : size.width + margin
        let end = forward ? size.width + margin : -margin
        let duration = TimeInterval((size.width + 2 * margin) / speed)
        actor.name = feature.rawValue
        actor.position = CGPoint(x: start, y: altitude)
        actor.xScale = abs(actor.xScale) * (forward ? 1 : -1)
        actor.zPosition = 8
        actor.alpha = 0
        visitors.addChild(actor)
        let motion = SKAction.customAction(withDuration: duration) { node, elapsed in
            let fraction = min(1, elapsed / CGFloat(duration))
            node.position = CGPoint(x: start + (end - start) * fraction,
                                    y: altitude + sin(elapsed * (alwaysForward ? 1.8 : 14)) * amplitude)
            node.alpha = min(1, min(fraction, 1 - fraction) * 12)
        }
        actor.run(.sequence([motion, .removeFromParent()]))
    }

    private func shootStar() {
        let star = ChristmasArt.sprite("star")
        star.name = ChristmasFeature.stars.rawValue
        star.position = CGPoint(x: size.width * CGFloat.random(in: 0.12...0.4), y: size.height * 0.94)
        star.zPosition = -2
        star.alpha = 0
        star.zRotation = -0.33
        visitors.addChild(star)
        star.run(.sequence([.group([
            .moveBy(x: size.width * 0.34, y: -size.height * 0.26, duration: 1.45),
            .sequence([.fadeIn(withDuration: 0.16), .wait(forDuration: 0.45), .fadeOut(withDuration: 0.84)])
        ]), .removeFromParent()]))
    }

    private func dropPresent() {
        let gift = ChristmasArt.sprite("present")
        gift.name = ChristmasFeature.presents.rawValue
        gift.position = CGPoint(x: size.width * CGFloat.random(in: 0.31...0.72), y: size.height + 16)
        gift.zPosition = 6
        gift.setScale(0.79)
        visitors.addChild(gift)
        let fall = SKAction.moveTo(y: 30, duration: 2.4)
        fall.timingMode = .easeIn
        gift.run(.sequence([.group([fall, .rotate(byAngle: .pi * 2, duration: 2.4)]),
                            .moveBy(x: 0, y: 14, duration: 0.16), .moveBy(x: 0, y: -14, duration: 0.20),
                            .wait(forDuration: 3), .fadeOut(withDuration: 0.6), .removeFromParent()]))
    }

    private static func sample() -> Double { Double.random(in: 0...1) }
}

@MainActor
private enum ChristmasArt {
    private static var cache: [String: SKTexture] = [:]

    static func sprite(_ name: String) -> SKSpriteNode {
        guard let texture = texture(name) else { return SKSpriteNode() }
        return node(texture)
    }

    static func texture(_ name: String) -> SKTexture? {
        if let texture = cache[name] { return texture }
        let filename = name + ".png"
        let installed = Bundle.main.resourceURL?.appendingPathComponent("ChristmasArt/" + filename)
        let source = installed.flatMap { NSImage(contentsOf: $0) }
            ?? Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "ChristmasArt")
                .flatMap { NSImage(contentsOf: $0) }
        guard let source else { return nil }
        let texture = SKTexture(image: source)
        cache[name] = texture
        return texture
    }

    private static func node(_ texture: SKTexture) -> SKSpriteNode {
        let pixels = texture.size()
        return SKSpriteNode(texture: texture, size: CGSize(width: pixels.width / 2, height: pixels.height / 2))
    }
}
