import AppKit
import CoreGraphics
import SpriteKit
import TinySeasonsCore

@MainActor
final class OverlayManager {
    private var windows: [CGDirectDisplayID: DesktopWindow] = [:]

    func update(policy: SnowfallPolicy, christmas: ChristmasOptions, preferences: DesktopPreferences, theme: ThemeDescriptor) {
        guard let makeScene = theme.makeScene, policy.canAnimate && (christmas.hasIndependentContent || (policy.isVisible && christmas.features.contains(.snowfall))) else {
            for window in windows.values { window.orderOut(nil) }
            windows.removeAll()
            return
        }

        var connected: [CGDirectDisplayID: DesktopWindow] = [:]
        let screens = preferences.displays == .primary ? Array(NSScreen.screens.prefix(1)) : NSScreen.screens
        for screen in screens {
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
                continue
            }
            let id = number.uint32Value
            let existing = windows.removeValue(forKey: id)
            if existing?.themeID != theme.id { existing?.orderOut(nil) }
            let window = existing.flatMap { $0.themeID == theme.id ? $0 : nil }
                ?? DesktopWindow(screen: screen, themeID: theme.id, sceneTheme: makeScene())
            window.update(frame: screen.frame, policy: policy, christmas: christmas, preferences: preferences)
            if !window.isVisible { window.orderFrontRegardless() }
            connected[id] = window
        }
        for window in windows.values { window.orderOut(nil) }
        windows = connected
    }
}

@MainActor
private final class DesktopWindow: NSWindow {
    private let renderer: SKView
    private let snow: SnowfallScene
    private let theme: any ConfigurableSceneTheme
    let themeID: String

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(screen: NSScreen, themeID: String, sceneTheme: any ConfigurableSceneTheme) {
        let size = screen.frame.size
        renderer = SKView(frame: NSRect(origin: .zero, size: size))
        self.themeID = themeID
        theme = sceneTheme
        snow = SnowfallScene(size: size, theme: sceneTheme)
        super.init(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)

        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)

        renderer.allowsTransparency = true
        renderer.ignoresSiblingOrder = true
        renderer.autoresizingMask = [.width, .height]
        contentView = renderer
        renderer.presentScene(snow)
    }

    func update(frame: NSRect, policy: SnowfallPolicy, christmas: ChristmasOptions, preferences: DesktopPreferences) {
        if self.frame != frame { setFrame(frame, display: true) }
        renderer.preferredFramesPerSecond = policy.framesPerSecond
        let requestedLevel: NSWindow.Level = preferences.displayMode == .floating
            ? .floating : NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) - 1)
        if level != requestedLevel { level = requestedLevel }
        snow.speed = CGFloat(preferences.speed)
        theme.configure(christmas, lowPower: policy.lowPower, preferences: preferences)
        snow.apply(policy, snowfall: christmas.features.contains(.snowfall))
    }
}
