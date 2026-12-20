import SwiftUI
import TinySeasonsCore

@MainActor
struct BrandIcon: View {
    let size: CGFloat
    var body: some View {
        Group {
            if let image = InterfaceArt.image("app-icon") {
                Image(nsImage: image).resizable().scaledToFit()
            } else {
                Image(systemName: "snowflake").resizable().scaledToFit().padding(size * 0.2)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

@MainActor
struct ThemeArtwork: View {
    let theme: ThemeDescriptor

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: theme.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            if theme.id == "christmas" {
                HStack(alignment: .bottom, spacing: 4) {
                    sprite("tree", height: 78)
                    sprite("snowman", height: 48)
                    sprite("penguin", height: 34)
                }
                .padding(.bottom, 6)
            } else {
                Image(systemName: theme.symbol)
                    .font(.system(size: 31, weight: .light))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityHidden(true)
    }

    private func sprite(_ name: String, height: CGFloat) -> some View {
        Group {
            if let image = InterfaceArt.image(name, folder: "ChristmasArt") {
                Image(nsImage: image).resizable().scaledToFit().frame(height: height)
            }
        }
    }
}

@MainActor
struct ThemeGallery: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Theme Gallery").font(.largeTitle.weight(.semibold))
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 14)], spacing: 14) {
                    ForEach(ThemeCatalog.all) { theme in
                        VStack(alignment: .leading, spacing: 8) {
                            ThemeArtwork(theme: theme).frame(height: 110)
                            Text(theme.title).font(.headline)
                            Text(theme.description).foregroundStyle(.secondary).font(.subheadline)
                                .frame(minHeight: 34, alignment: .topLeading)
                            if theme.id == model.activeTheme.id {
                                Label("Active", systemImage: "checkmark.circle.fill").foregroundStyle(.teal)
                            } else if theme.isAvailable {
                                Button("Activate") { model.activate(theme) }.buttonStyle(.borderedProminent)
                            } else {
                                Text("Coming Soon").foregroundStyle(.secondary)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
            .padding(24)
        }
        .frame(minWidth: 660, minHeight: 460)
    }
}

@MainActor
struct StatusPopover: View {
    @ObservedObject var model: SettingsModel
    var welcomePending: Bool
    var onPause: (TimeInterval?) -> Void
    var openGallery: () -> Void
    var openSettings: () -> Void
    var openWelcome: () -> Void
    var quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 8) {
                BrandIcon(size: 34)
                Text("TinySeasons").font(.headline)
                Spacer()
                Button(action: openSettings) { Image(systemName: "gearshape").frame(width: 22, height: 22) }
                    .help("Settings").accessibilityLabel("Open Settings")
            }
            ThemeArtwork(theme: model.activeTheme).frame(height: 92)
            HStack {
                Text(model.activeTheme.title).font(.subheadline.weight(.semibold))
                Spacer()
                if !welcomePending { Label("Active", systemImage: "checkmark.circle.fill").foregroundStyle(.teal) }
            }
            if welcomePending {
                Button("Finish setup", action: openWelcome).buttonStyle(.borderedProminent)
            }
            Divider()
            Toggle("Animations", isOn: $model.enabled).toggleStyle(.switch)
            quickSlider("Animation intensity", value: $model.desktop.intensity)
            quickSlider("Snowfall intensity", value: $model.intensity)
            Toggle("Snow accumulation", isOn: model.feature(.accumulation))
            HStack(spacing: 5) {
                character(.santa, "sparkles", "Santa")
                character(.snowmen, "snowflake", "Snowmen")
                character(.penguins, "bird", "Penguins")
                character(.reindeer, "pawprint", "Reindeer")
            }
            Divider()
            HStack {
                if model.pausedUntil != nil {
                    Button("Resume") { onPause(nil) }
                } else {
                    Menu("Pause") {
                        Button("15 minutes") { onPause(15 * 60) }
                        Button("1 hour") { onPause(60 * 60) }
                    }.fixedSize()
                }
                Spacer()
                Button("Gallery", action: openGallery)
                Button("Quit", action: quit)
            }
        }
        .padding(14)
        .frame(width: 330)
    }

    private func quickSlider(_ title: String, value: Binding<Double>) -> some View {
        Slider(value: value, in: 0...1) {
            HStack {
                Text(title)
                Text(value.wrappedValue, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit().foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityValue(Text(value.wrappedValue, format: .percent.precision(.fractionLength(0))))
    }

    private func character(_ feature: ChristmasFeature, _ icon: String, _ title: String) -> some View {
        Toggle(isOn: model.feature(feature)) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                Text(title).font(.caption2)
            }.frame(maxWidth: .infinity)
        }
        .toggleStyle(.button)
    }
}

@MainActor
struct WelcomeView: View {
    @ObservedObject var model: SettingsModel
    var finish: () -> Void
    @State private var customize = false

    var body: some View {
        VStack(spacing: 15) {
            BrandIcon(size: 62)
            Text(customize ? "Make it yours" : "Welcome to TinySeasons").font(.largeTitle.weight(.semibold))
            Text(customize ? "Your snowflake in the menu bar opens TinySeasons anytime." :
                "Bring your desktop to life with a little seasonal magic.")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            ThemeArtwork(theme: ThemeCatalog.christmas).frame(height: 112)
            if customize {
                Toggle("Enable desktop animations", isOn: $model.enabled)
                Slider(value: $model.intensity, in: 0...1) { Text("Initial snowfall intensity") }
                Toggle("Start in Low Power Mode", isOn: $model.lowPower)
            } else {
                Text("Christmas Wonderland").font(.headline)
                Text(ThemeCatalog.christmas.description).foregroundStyle(.secondary)
            }
            HStack {
                if customize { Button("Back") { customize = false } }
                Spacer()
                Button(customize ? "Finish" : "Continue") {
                    if customize {
                        model.activate(ThemeCatalog.christmas)
                        finish()
                    } else { customize = true }
                }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 460, height: 440)
    }
}
