import SwiftUI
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

    private let settings: SettingsManager
    private let onChange: () -> Void

    init(settings: SettingsManager, onChange: @escaping () -> Void) {
        self.settings = settings
        self.onChange = onChange
        enabled = settings.enabled
        intensity = settings.intensity
        lowPower = settings.lowPower
    }
}

struct SettingsView: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("Christmas Wonderland", systemImage: "snowflake")
                .font(.title2.weight(.semibold))
            Toggle("Desktop animations", isOn: $model.enabled)
            Slider(value: $model.intensity, in: 0...1, step: 0.01) {
                Text("Snowfall intensity")
            }
            HStack {
                Toggle("Low power mode", isOn: $model.lowPower)
                Spacer()
                Text(model.intensity, format: .percent.precision(.fractionLength(0)))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .accessibilityLabel("Snowfall intensity")
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}
