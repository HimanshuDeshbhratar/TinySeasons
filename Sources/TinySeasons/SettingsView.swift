import SwiftUI
import ServiceManagement
import TinySeasonsCore

@MainActor
final class SettingsModel: ObservableObject {
    @Published var enabled: Bool {
        didSet { settings.enabled = enabled; onChange() }
    }
    @Published var intensity: Double {
        didSet { settings.intensity = intensity; onChange() }
    }
    @Published var lowPower: Bool {
        didSet { settings.lowPower = lowPower; onChange() }
    }

    @Published var christmas: ChristmasOptions {
        didSet { settings.christmas = christmas; onChange() }
    }

    @Published var sceneLook: SceneLook {
        didSet { settings.sceneLook = sceneLook; onChange() }
    }

    @Published var desktop: DesktopPreferences {
        didSet { settings.desktop = desktop; onChange() }
    }
    @Published private(set) var activeThemeID: String {
        didSet { settings.activeThemeID = activeThemeID; onChange() }
    }
    @Published var pausedUntil: Date? { didSet { onChange() } }
    @Published private(set) var loginStatus = SMAppService.mainApp.status
    @Published private(set) var loginError: String?

    var activeTheme: ThemeDescriptor { ThemeCatalog.active(id: activeThemeID) }

    func activate(_ theme: ThemeDescriptor) {
        if theme.isAvailable && activeThemeID != theme.id { activeThemeID = theme.id }
    }

    func refreshLoginStatus() { loginStatus = SMAppService.mainApp.status }

    func setLogin(_ enabled: Bool) {
        loginError = nil
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            loginError = error.localizedDescription
        }
        refreshLoginStatus()
    }

    func feature(_ feature: ChristmasFeature) -> Binding<Bool> {
        Binding(get: { self.christmas.features.contains(feature) }, set: { enabled in
            if enabled { self.christmas.features.insert(feature) }
            else { self.christmas.features.remove(feature) }
        })
    }

    private let settings: SettingsManager
    private let onChange: () -> Void

    init(settings: SettingsManager, onChange: @escaping () -> Void) {
        self.settings = settings
        self.onChange = onChange
        enabled = settings.enabled
        intensity = settings.intensity
        lowPower = settings.lowPower
        christmas = settings.christmas
        desktop = settings.desktop
        sceneLook = settings.sceneLook
        activeThemeID = ThemeCatalog.active(id: settings.activeThemeID).id
    }
}

@MainActor
struct SettingsView: View {
    private enum Page: String, CaseIterable, Identifiable {
        case general = "General", appearance = "Appearance", performance = "Performance", about = "About"
        var id: Self { self }
        var icon: String {
            switch self {
            case .general: return "gearshape"
            case .appearance: return "paintbrush"
            case .performance: return "speedometer"
            case .about: return "info.circle"
            }
        }
    }

    @ObservedObject var model: SettingsModel
    @State private var page: Page? = .general

    var body: some View {
        NavigationSplitView {
            List(selection: $page) {
                ForEach(Page.allCases) { item in
                    Label(item.rawValue, systemImage: item.icon).tag(item)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(170)
        } detail: {
            Form {
                switch page ?? .general {
                case .general: general
                case .appearance: appearance
                case .performance: performance
                case .about: about
                }
            }
            .formStyle(.grouped)
            .navigationTitle((page ?? .general).rawValue)
            .tint(.indigo)
            .background { GlossSurface(radius: 0) }
        }
        .frame(minWidth: 660, minHeight: 460)
    }

    private var general: some View {
        Group {
            Section("Startup") {
                Toggle("Launch at login", isOn: Binding(
                    get: { model.loginStatus == .enabled || model.loginStatus == .requiresApproval },
                    set: { enabled in model.setLogin(enabled) }
                )).disabled(model.loginStatus == .notFound)
                if model.loginStatus == .requiresApproval {
                    Button("Review approval in Login Items") { SMAppService.openSystemSettingsLoginItems() }
                }
                if model.loginStatus == .notFound { Text("Available from the installed app bundle.").foregroundStyle(.secondary) }
                if let error = model.loginError { Text(error).foregroundStyle(.secondary) }
                Toggle("Enable animations", isOn: $model.enabled)
                LabeledContent("Automatic theme switching", value: "Coming Soon")
            }
            Section("Desktop") {
                Picker("Display mode", selection: $model.desktop.displayMode) {
                    ForEach(DisplayMode.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Picker("Displays", selection: $model.desktop.displays) {
                    ForEach(DisplaySelection.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Text("Both modes allow clicks to pass through. Above windows applies on regular desktop Spaces.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var appearance: some View {
        Group {
            Section("Interface") {
                Picker("Appearance", selection: $model.desktop.appearance) {
                    ForEach(InterfaceAppearance.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
            }
            Section("Scene") {
                Picker("Visual preset", selection: $model.sceneLook) {
                    ForEach(SceneLook.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Text("Vivid adds bright crystal flakes in the foreground. Soft lowers snow brightness.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Animation") {
                percentSlider("Character size", value: $model.desktop.characterSize, range: 0.6...1.5)
                percentSlider("Animation intensity", value: $model.desktop.intensity)
                percentSlider("Snowfall intensity", value: $model.intensity)
                percentSlider("Animation speed", value: $model.desktop.speed, range: 0.5...1.5)
            }
            Section("Characters and decorations") {
                ForEach([ChristmasFeature.santa, .snowmen, .penguins, .reindeer, .trees, .lights,
                         .snowfall, .accumulation], id: \.self) { item in
                    Toggle(item.title, isOn: model.feature(item))
                        .disabled(item == .lights && !model.christmas.features.contains(.trees))
                }
            }
            Section("Special events") {
                Toggle(ChristmasFeature.stars.title, isOn: model.feature(.stars))
                Toggle(ChristmasFeature.presents.title, isOn: model.feature(.presents))
                Stepper(value: $model.christmas.santaInterval, in: 15...300, step: 5) {
                    Text("Santa interval: \(Int(model.christmas.santaInterval)) seconds")
                }
                Stepper(value: $model.christmas.eventInterval, in: 15...300, step: 5) {
                    Text("Special event interval: \(Int(model.christmas.eventInterval)) seconds")
                }
            }
        }
    }

    private var performance: some View {
        Group {
            Section("Rendering") {
                Toggle("Low Power Mode", isOn: $model.lowPower)
                Picker("Frame-rate limit", selection: $model.desktop.frameRate) {
                    ForEach([24, 30, 60], id: \.self) { Text("\($0) fps").tag($0) }
                }
                Text("Low Power Mode caps rendering at 30 fps and reduces snowfall and event frequency.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Pausing") {
                Toggle("Pause when the session is inactive", isOn: $model.desktop.pauseWhenInactive)
                LabeledContent("Display sleep", value: "Always pauses")
                LabeledContent("Reduce Motion", value: "Follows macOS")
            }
        }
    }

    private var about: some View {
        Section {
            HStack(spacing: 14) {
                BrandIcon(size: 62)
                VStack(alignment: .leading) {
                    Text("TinySeasons").font(.title2.weight(.semibold))
                    Text("Version " + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.3.0"))
                        .foregroundStyle(.secondary)
                }
            }
            LabeledContent("Artwork and animation", value: "Original TinySeasons illustrations")
            Text("TinySeasons uses original project artwork and Apple's system symbols. No third-party artwork is bundled.")
                .foregroundStyle(.secondary)
        }
    }

    private func percentSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double> = 0...1) -> some View {
        Slider(value: value, in: range, step: 0.01) {
            HStack {
                Text(title)
                Text(value.wrappedValue, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityValue(Text(value.wrappedValue, format: .percent.precision(.fractionLength(0))))
    }
}
