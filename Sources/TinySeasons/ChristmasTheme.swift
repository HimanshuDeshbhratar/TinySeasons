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

    func react(at point: CGPoint) {
        if let team = visitors.childNode(withName: ChristmasFeature.santa.rawValue), team.alpha > 0.45,
           let rig = team.childNode(withName: "flight-rig"),
           let sleigh = rig.childNode(withName: "sleigh") as? SKSpriteNode,
           sleigh.frame.contains(rig.convert(point, from: root)) {
            wave(team, rig: rig, sleigh: sleigh)
            return
        }
        if let present = visitors.childNode(withName: ChristmasFeature.presents.rawValue) as? SKSpriteNode,
           present.position.y <= 52, present.alpha > 0.45,
           present.frame.insetBy(dx: -8, dy: -8).contains(point) {
            unwrap(present)
            return
        }
        if let tree = scenery.children.first(where: { node in
            node.name == "tree" && node.frame.contains(point)
        }) {
            sparkle(tree)
            return
        }
        if let walker = visitors.childNode(withName: ChristmasFeature.penguins.rawValue),
           let penguin = walker.childNode(withName: "walker") as? SKSpriteNode,
           penguin.frame.insetBy(dx: -8, dy: -7).contains(walker.convert(point, from: root)),
           penguin.action(forKey: "reaction") == nil,
           let face = ChristmasArt.texture("penguin-surprised") {
            let expression = SKSpriteNode(texture: face, size: penguin.size)
            expression.anchorPoint = penguin.anchorPoint
            expression.position = penguin.position
            expression.setScale(penguin.xScale)
            expression.zPosition = 1
            walker.addChild(expression)
            penguin.alpha = 0
            expression.run(.sequence([
                .moveBy(x: 0, y: 25, duration: 0.2), .wait(forDuration: 0.12),
                .moveBy(x: 0, y: -25, duration: 0.22), .removeFromParent()
            ]))
            penguin.run(.sequence([.wait(forDuration: 0.54), .fadeIn(withDuration: 0.1)]), withKey: "reaction")
            return
        }
        guard let snowman = scenery.childNode(withName: "snowman") as? SKSpriteNode,
              snowman.frame.insetBy(dx: -7, dy: -5).contains(point),
              snowman.action(forKey: "collapse") == nil else { return }
        let pile = ChristmasArt.sprite("snowman-pile")
        pile.anchorPoint = snowman.anchorPoint
        pile.position = snowman.position
        pile.setScale(snowman.xScale)
        pile.zPosition = snowman.zPosition
        pile.alpha = 0
        scenery.addChild(pile)
        for index in 0..<7 {
            let powder = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...4))
            powder.fillColor = .white
            powder.strokeColor = .clear
            powder.position = CGPoint(x: snowman.position.x, y: snowman.position.y + 26 * characterSize)
            powder.zPosition = snowman.zPosition + 1
            scenery.addChild(powder)
            let drift = CGFloat(index - 3) * CGFloat.random(in: 6...10)
            powder.run(.sequence([.group([
                .moveBy(x: drift, y: -24 * characterSize, duration: 0.37),
                .fadeOut(withDuration: 0.37)
            ]), .removeFromParent()]))
        }
        pile.run(.sequence([.wait(forDuration: 0.18), .fadeIn(withDuration: 0.18),
                            .wait(forDuration: 3), .fadeOut(withDuration: 0.3), .removeFromParent()]))
        snowman.run(.sequence([.fadeOut(withDuration: 0.25), .wait(forDuration: 3.1),
                               .fadeIn(withDuration: 0.42)]), withKey: "collapse")
    }

    private func unwrap(_ present: SKSpriteNode) {
        let ideas = ["Make cinnamon cocoa", "Leave a kind note", "Build a winter playlist",
                     "Send someone a photo", "Fold a paper snowflake", "Take a twinkle-light walk"]
        let message = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        message.text = ideas.randomElement()
        message.fontSize = 13
        message.fontColor = .white
        message.verticalAlignmentMode = .center
        let width = message.frame.width + 24
        let badge = SKShapeNode(rectOf: CGSize(width: width, height: 29), cornerRadius: 12)
        badge.fillColor = NSColor(srgbRed: 0.34, green: 0.027, blue: 0.106, alpha: 0.96)
        badge.strokeColor = .systemYellow
        badge.position = CGPoint(x: min(size.width - width / 2, max(width / 2, present.position.x)),
                                 y: present.position.y + 35)
        badge.zPosition = 21
        badge.alpha = 0
        badge.addChild(message)
        visitors.addChild(badge)
        present.removeFromParent()
        badge.run(.sequence([.fadeIn(withDuration: 0.15), .wait(forDuration: 3.2),
                             .fadeOut(withDuration: 0.38), .removeFromParent()]))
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
            snowman.name = "snowman"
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

    private func sparkle(_ tree: SKNode) {
        guard tree.action(forKey: "sparkle") == nil else { return }
        tree.run(.wait(forDuration: 2), withKey: "sparkle")
        for index in 0..<7 {
            let light = ChristmasArt.sprite("glow")
            light.position = CGPoint(x: CGFloat(index.isMultiple(of: 2) ? -1 : 1) * CGFloat(31 - index * 4),
                                     y: CGFloat(34 + index * 17))
            light.zPosition = 3
            light.alpha = 0
            light.setScale(index == 6 ? 2.3 : 1.3)
            tree.addChild(light)
            light.run(.sequence([.wait(forDuration: Double(index) * 0.17), .fadeIn(withDuration: 0.2),
                                 .fadeOut(withDuration: 0.65), .removeFromParent()]))
            if index < 5 {
                let powder = SKShapeNode(circleOfRadius: 2)
                powder.fillColor = .white
                powder.strokeColor = .clear
                powder.position = light.position
                powder.alpha = 0
                powder.zPosition = 4
                tree.addChild(powder)
                powder.run(.sequence([.wait(forDuration: Double(index) * 0.14),
                    .fadeIn(withDuration: 0.1),
                    .group([.moveBy(x: CGFloat(index - 2) * 9, y: -27, duration: 0.56),
                            .fadeOut(withDuration: 0.56)]), .removeFromParent()]))
            }
        }
    }

    private func wave(_ team: SKNode, rig: SKNode, sleigh: SKSpriteNode) {
        guard sleigh.action(forKey: "wave") == nil,
              let raised = ChristmasArt.texture("sleigh-wave"),
              let resting = ChristmasArt.texture("sleigh") else { return }
        sleigh.run(.sequence([.setTexture(raised), .wait(forDuration: 0.32), .setTexture(resting),
                              .wait(forDuration: 0.12), .setTexture(raised), .wait(forDuration: 0.44),
                              .setTexture(resting)]), withKey: "wave")
        for (index, deer) in rig.children.filter({ $0.name == "sleigh-reindeer" }).enumerated() {
            deer.run(.sequence([.wait(forDuration: Double(index) * 0.08),
                .moveBy(x: 0, y: 11, duration: 0.2), .moveBy(x: 0, y: -11, duration: 0.33)]))
        }
        for index in 0..<(lowPower ? 5 : 12) {
            let spark = ChristmasArt.sprite(index.isMultiple(of: 2) ? "glow" : "crimson-glow")
            spark.setScale(0.42)
            spark.position = rig.convert(CGPoint(x: -52, y: -10), to: visitors)
            spark.zPosition = 7
            visitors.addChild(spark)
            let delay = Double(index) * 0.018
            spark.run(.sequence([.wait(forDuration: delay),
                .group([.moveBy(x: CGFloat(-28 - index * 5), y: CGFloat.random(in: -18...15), duration: 0.58),
                        .fadeOut(withDuration: 0.58)]), .removeFromParent()]))
        }
        if options.features.contains(.presents), Double.random(in: 0..<1) < 0.35 {
            let x = min(size.width - 25, max(25, team.position.x))
            dropPresent(from: CGPoint(x: x, y: team.position.y - 15))
        }
    }

    private func addTree(at x: CGFloat, scale: CGFloat) {
        let tree = ChristmasArt.sprite("tree")
        tree.anchorPoint = CGPoint(x: 0.5, y: 0)
        tree.position = CGPoint(x: x, y: 8)
        tree.setScale(scale)
        tree.name = "tree"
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
        let rig = SKNode()
        rig.name = "flight-rig"
        team.addChild(rig)
        let sleigh = ChristmasArt.sprite("sleigh")
        sleigh.name = "sleigh"
        rig.addChild(sleigh)
        let frames = (0..<4).compactMap { ChristmasArt.texture("reindeer-flight-\($0)") }
        var deerTeam: [SKSpriteNode] = []
        let reins = SKShapeNode()
        reins.strokeColor = NSColor(srgbRed: 0.71, green: 0.41, blue: 0.22, alpha: 0.92)
        reins.lineWidth = 1.5
        reins.zPosition = -1
        rig.addChild(reins)
        for index in 0..<3 {
            let deer = ChristmasArt.sprite("reindeer-flight-0")
            deer.name = "sleigh-reindeer"
            deer.setScale(0.64)
            deer.position = CGPoint(x: CGFloat(106 + index * 68), y: CGFloat(7 + index * 6))
            rig.addChild(deer)
            deerTeam.append(deer)
            if !frames.isEmpty {
                deer.run(.sequence([.wait(forDuration: Double(index) * 0.085),
                    .repeatForever(.animate(with: frames, timePerFrame: 0.105))]))
            }
            let spring: CGFloat = 2.3
            deer.run(.sequence([.wait(forDuration: Double(index) * 0.085), .repeatForever(.sequence([
                .moveBy(x: 0, y: spring, duration: 0.21), .moveBy(x: 0, y: -spring, duration: 0.21)
            ]))]))
        }
        reins.run(.repeatForever(.customAction(withDuration: 1) { node, _ in
            let path = CGMutablePath()
            var previous = CGPoint(x: 38, y: 2)
            for deer in deerTeam {
                let collar = CGPoint(x: deer.position.x + 16, y: deer.position.y + 4)
                path.move(to: previous)
                path.addQuadCurve(to: collar, control: CGPoint(x: (previous.x + collar.x) / 2,
                                                               y: min(previous.y, collar.y) - 9))
                previous = collar
            }
            (node as? SKShapeNode)?.path = path
        }))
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
        rig.addChild(magic)
        team.setScale(characterSize)
        traverse(team, feature: .santa, margin: 310 * characterSize, altitude: size.height * CGFloat.random(in: 0.55...0.77),
                 speed: 155, amplitude: min(75, size.height * 0.10), alwaysForward: true)
    }

    private func walk(_ feature: ChristmasFeature) {
        let name = feature == .penguins ? "penguin" : "reindeer"
        let character = ChristmasArt.sprite(name)
        character.setScale((feature == .penguins ? 0.53 : 0.61) * characterSize)
        character.anchorPoint = CGPoint(x: 0.5, y: 0)
        character.name = "walker"
        animateStride(character, name: name)
        let actor = SKNode()
        let shadow = SKShapeNode(ellipseOf: CGSize(width: character.size.width * character.xScale * 0.74, height: 3))
        shadow.fillColor = NSColor.black.withAlphaComponent(0.21)
        shadow.strokeColor = .clear
        shadow.zPosition = -1
        actor.addChild(shadow)
        actor.addChild(character)
        traverse(actor, feature: feature, margin: 65, altitude: feature == .penguins ? 14 : 18,
                 speed: feature == .penguins ? 34 : 56, amplitude: 0)
    }

    private func animateEyes(_ node: SKSpriteNode, name: String) {
        guard let open = ChristmasArt.texture(name), let closed = ChristmasArt.texture(name + "-blink") else { return }
        node.run(.repeatForever(.sequence([
            .wait(forDuration: 4.4, withRange: 3), .setTexture(closed),
            .wait(forDuration: 0.13), .setTexture(open)
        ])))
    }

    private func animateStride(_ node: SKSpriteNode, name: String) {
        guard let rest = ChristmasArt.texture(name),
              let first = ChristmasArt.texture(name + "-step-1"),
              let second = ChristmasArt.texture(name + "-step-2") else { return }
        let blink = ChristmasArt.texture(name + "-blink") ?? rest
        let cycle = SKAction.animate(with: [rest, first, rest, second], timePerFrame: name == "penguin" ? 0.14 : 0.115)
        let stride = SKAction.sequence([
            .repeat(cycle, count: 7), .setTexture(blink), .wait(forDuration: 0.13), .setTexture(rest)
        ])
        node.run(.repeatForever(stride))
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
            if feature == .santa {
                let flight = SleighFlight(fraction: Double(fraction), distance: Double(end - start),
                                          climb: Double(amplitude))
                node.position = CGPoint(x: start + (end - start) * CGFloat(flight.progress),
                                        y: altitude + CGFloat(flight.lift) + sin(elapsed * 2.4) * 2.8)
                node.childNode(withName: "flight-rig")?.zRotation = CGFloat(flight.pitch)
            } else {
                node.position = CGPoint(x: start + (end - start) * fraction,
                                        y: altitude + sin(elapsed * 14) * amplitude)
            }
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

    private func dropPresent(from origin: CGPoint? = nil) {
        guard visitors.childNode(withName: ChristmasFeature.presents.rawValue) == nil else { return }
        let gift = ChristmasArt.sprite("present")
        gift.name = ChristmasFeature.presents.rawValue
        gift.position = origin ?? CGPoint(x: size.width * CGFloat.random(in: 0.31...0.72), y: size.height + 16)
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
