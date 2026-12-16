import AppKit
import CoreGraphics
import SpriteKit
import TinySeasonsCore

@MainActor
final class OverlayManager {
    private var windows: [CGDirectDisplayID: DesktopWindow] = [:]

    func update(policy: SnowfallPolicy) {
        guard policy.isVisible else {
            for window in windows.values { window.orderOut(nil) }
            windows.removeAll()
            return
        }

        var connected: [CGDirectDisplayID: DesktopWindow] = [:]
        for screen in NSScreen.screens {
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
                continue
            }
            let id = number.uint32Value
            let window = windows.removeValue(forKey: id) ?? DesktopWindow(screen: screen)
            window.update(frame: screen.frame, policy: policy)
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

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(screen: NSScreen) {
        let size = screen.frame.size
        renderer = SKView(frame: NSRect(origin: .zero, size: size))
        snow = SnowfallScene(size: size)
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

    func update(frame: NSRect, policy: SnowfallPolicy) {
        if self.frame != frame { setFrame(frame, display: true) }
        renderer.preferredFramesPerSecond = policy.framesPerSecond
        snow.apply(policy)
    }
}
