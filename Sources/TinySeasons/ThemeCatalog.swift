import AppKit
import SwiftUI
import TinySeasonsCore

@MainActor
protocol ConfigurableSceneTheme: SceneTheme {
    func react(at point: CGPoint)
    func configure(_ options: ChristmasOptions, lowPower: Bool, preferences: DesktopPreferences)
}

struct ThemeDescriptor: Identifiable {
    let id: String
    let title: String
    let description: String
    let symbol: String
    let colors: [Color]
    var makeScene: (@MainActor () -> any ConfigurableSceneTheme)?
    var isAvailable: Bool { makeScene != nil }
}

@MainActor
enum ThemeCatalog {
    static let christmas = ThemeDescriptor(
        id: "christmas", title: "Christmas Wonderland", description: "Snowfall, warm lights and a sleigh in the sky.",
        symbol: "snowflake", colors: [.indigo, .teal], makeScene: { ChristmasTheme() }
    )
    static let all = [
        christmas,
        ThemeDescriptor(id: "winter", title: "Winter", description: "Frost and quiet winter skies.", symbol: "mountain.2.fill", colors: [.blue, .cyan]),
        ThemeDescriptor(id: "spring", title: "Spring", description: "New leaves and drifting petals.", symbol: "camera.macro", colors: [.mint, .green]),
        ThemeDescriptor(id: "summer", title: "Summer", description: "Long evenings and golden light.", symbol: "sun.max.fill", colors: [.orange, .yellow]),
        ThemeDescriptor(id: "autumn", title: "Autumn", description: "Amber leaves on a gentle breeze.", symbol: "leaf.fill", colors: [.brown, .orange]),
        ThemeDescriptor(id: "halloween", title: "Halloween", description: "A moonlit evening of little surprises.", symbol: "moon.stars.fill", colors: [.purple, .indigo]),
        ThemeDescriptor(id: "valentine", title: "Valentine's Day", description: "A soft blush and small gestures.", symbol: "heart.fill", colors: [Color(red: 0.37, green: 0.04, blue: 0.13), Color(red: 0.63, green: 0.12, blue: 0.25)]),
        ThemeDescriptor(id: "diwali", title: "Diwali", description: "Lamplight and warm festive colour.", symbol: "flame.fill", colors: [.orange, .pink]),
        ThemeDescriptor(id: "holi", title: "Holi", description: "Playful clouds of spring colour.", symbol: "paintpalette.fill", colors: [.purple, .pink])
    ]

    static func active(id: String) -> ThemeDescriptor {
        all.first { $0.id == id && $0.isAvailable } ?? christmas
    }
}

@MainActor
enum InterfaceArt {
    private static var images: [String: NSImage] = [:]

    static func image(_ name: String, folder: String = "Branding") -> NSImage? {
        let key = folder + "/" + name
        if let cached = images[key] { return cached }
        let installed = Bundle.main.resourceURL?.appendingPathComponent(key + ".png")
        let image = installed.flatMap { NSImage(contentsOf: $0) }
            ?? Bundle.module.url(forResource: name, withExtension: "png", subdirectory: folder)
                .flatMap { NSImage(contentsOf: $0) }
        images[key] = image
        return image
    }
}
