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
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var displaySleeping = false
    private lazy var model = SettingsModel(settings: settings) { [weak self] in self?.refresh() }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let icon = NSImage(systemSymbolName: "snowflake", accessibilityDescription: "TinySeasons")
        icon?.isTemplate = true
        item.button?.image = icon
        item.button?.toolTip = "TinySeasons"
        statusItem = item

        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(sleepDisplays(_:)), name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(wakeDisplays(_:)), name: NSWorkspace.screensDidWakeNotification, object: nil)
        center.addObserver(self, selector: #selector(environmentChanged(_:)), name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(environmentChanged(_:)), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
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

    @objc private func environmentChanged(_ notification: Notification) {
        refresh()
    }

    private func refresh() {
        overlays.update(policy: SnowfallPolicy(
            settings: settings,
            reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
            displaySleeping: displaySleeping
        ))

        let menu = NSMenu()
        addItem("Animations", action: #selector(toggleAnimations), checked: settings.enabled, to: menu)
        let intensity = NSMenuItem(title: "Snowfall Intensity", action: nil, keyEquivalent: "")
        let choices = NSMenu()
        for percent in [0, 25, 55, 80, 100] {
            let choice = addItem(
                "\(percent)%", action: #selector(selectIntensity(_:)),
                checked: abs(settings.intensity * 100 - Double(percent)) < 0.5, to: choices
            )
            choice.tag = percent
        }
        intensity.submenu = choices
        menu.addItem(intensity)
        addItem("Low Power Mode", action: #selector(toggleLowPower), checked: settings.lowPower, to: menu)
        menu.addItem(.separator())
        addItem("Settings...", action: #selector(openSettings), key: ",", to: menu)
        addItem("Quit TinySeasons", action: #selector(quit), key: "q", to: menu)
        statusItem?.menu = menu
    }

    @discardableResult
    private func addItem(
        _ title: String, action: Selector, checked: Bool = false, key: String = "", to menu: NSMenu
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        item.state = checked ? .on : .off
        menu.addItem(item)
        return item
    }

    @objc private func toggleAnimations() { model.enabled.toggle() }
    @objc private func toggleLowPower() { model.lowPower.toggle() }
    @objc private func selectIntensity(_ item: NSMenuItem) { model.intensity = Double(item.tag) / 100 }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func openSettings() {
        if settingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 420, height: 235),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.isReleasedWhenClosed = false
            window.title = "TinySeasons Settings"
            window.contentViewController = NSHostingController(rootView: SettingsView(model: model))
            window.setContentSize(NSSize(width: 420, height: 235))
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}
