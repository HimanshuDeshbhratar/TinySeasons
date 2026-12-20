import AppKit
import SwiftUI
import TinySeasonsCore

@main
@MainActor
struct TinySeasonsApplication {
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { application.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = SettingsManager()
    private let overlays = OverlayManager()
    private let popover = NSPopover()
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var galleryWindow: NSWindow?
    private var welcomeWindow: NSWindow?
    private var pauseTimer: Timer?
    private var desktopClickMonitor: Any?
    private var displaySleeping = false
    private var sessionInactive = false
    private var currentAppearance: InterfaceAppearance?
    private lazy var model = SettingsModel(settings: settings) { [weak self] in self?.refresh() }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let icon = InterfaceArt.image("menu-mark") ??
            NSImage(systemSymbolName: "snowflake", accessibilityDescription: "TinySeasons")
        icon?.size = NSSize(width: 17, height: 17)
        icon?.isTemplate = true
        item.button?.image = icon
        item.button?.toolTip = "TinySeasons"
        item.button?.setAccessibilityLabel("TinySeasons")
        item.button?.target = self
        item.button?.action = #selector(togglePopover)
        statusItem = item
        popover.behavior = .transient

        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(sleepDisplays(_:)), name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(wakeDisplays(_:)), name: NSWorkspace.screensDidWakeNotification, object: nil)
        center.addObserver(self, selector: #selector(sessionResigned(_:)), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(sessionActivated(_:)), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(environmentChanged(_:)), name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(environmentChanged(_:)), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        refresh()
        if !settings.completedWelcome { openWelcome() }
        desktopClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] _ in
            Task { @MainActor in self?.overlays.react(atScreenPoint: NSEvent.mouseLocation) }
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) { model.refreshLoginStatus() }

    func applicationWillTerminate(_ notification: Notification) {
        if let desktopClickMonitor { NSEvent.removeMonitor(desktopClickMonitor) }
        pauseTimer?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func sleepDisplays(_ notification: Notification) {
        displaySleeping = true
        refresh()
    }

    @objc private func wakeDisplays(_ notification: Notification) {
        displaySleeping = false
        refresh()
    }

    @objc private func sessionResigned(_ notification: Notification) {
        sessionInactive = true
        refresh()
    }

    @objc private func sessionActivated(_ notification: Notification) {
        sessionInactive = false
        refresh()
    }

    @objc private func environmentChanged(_ notification: Notification) { refresh() }

    private func refresh() {
        let preferences = settings.desktop
        if currentAppearance != preferences.appearance {
            currentAppearance = preferences.appearance
            switch preferences.appearance {
            case .system: NSApp.appearance = nil
            case .light: NSApp.appearance = NSAppearance(named: .aqua)
            case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
            }
        }
        let paused = model.pausedUntil.map { $0 > Date() } ?? false
        let suspended = displaySleeping || paused || !settings.completedWelcome
            || (preferences.pauseWhenInactive && sessionInactive)
        overlays.update(policy: SnowfallPolicy(
            settings: settings,
            reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
            displaySleeping: suspended
        ), christmas: settings.christmas, preferences: preferences, theme: model.activeTheme)
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        popover.contentViewController = NSHostingController(rootView: StatusPopover(
            model: model, welcomePending: !settings.completedWelcome,
            onPause: { [weak self] in self?.setPause($0) },
            openGallery: { [weak self] in self?.openGallery() },
            openSettings: { [weak self] in self?.openSettings() },
            openWelcome: { [weak self] in self?.openWelcome() },
            quit: { NSApp.terminate(nil) }
        ))
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func setPause(_ duration: TimeInterval?) {
        pauseTimer?.invalidate()
        pauseTimer = nil
        model.pausedUntil = duration.map { Date().addingTimeInterval($0) }
        if let duration {
            pauseTimer = Timer.scheduledTimer(timeInterval: duration, target: self,
                selector: #selector(pauseEnded(_:)), userInfo: nil, repeats: false)
        }
    }

    @objc private func pauseEnded(_ timer: Timer) { setPause(nil) }

    private func openSettings() {
        model.refreshLoginStatus()
        if settingsWindow == nil {
            settingsWindow = makeWindow("TinySeasons Settings", size: NSSize(width: 740, height: 580),
                                        content: SettingsView(model: model))
        }
        show(settingsWindow)
    }

    private func openGallery() {
        if galleryWindow == nil {
            galleryWindow = makeWindow("Theme Gallery", size: NSSize(width: 760, height: 650),
                                       content: ThemeGallery(model: model))
        }
        show(galleryWindow)
    }

    private func openWelcome() {
        if welcomeWindow == nil {
            welcomeWindow = makeWindow("Welcome to TinySeasons", size: NSSize(width: 460, height: 440),
                resizable: false, content: WelcomeView(model: model) { [weak self] in
                    guard let self else { return }
                    settings.completedWelcome = true
                    welcomeWindow?.close()
                    welcomeWindow = nil
                    refresh()
                })
        }
        show(welcomeWindow)
    }

    private func makeWindow<Content: View>(_ title: String, size: NSSize,
                                           resizable: Bool = true, content: Content) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
            styleMask: resizable ? [.titled, .closable, .resizable, .miniaturizable] : [.titled, .closable],
            backing: .buffered, defer: false)
        window.title = title
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(rootView: content)
        window.setContentSize(size)
        window.center()
        return window
    }

    private func show(_ window: NSWindow?) {
        popover.performClose(nil)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
