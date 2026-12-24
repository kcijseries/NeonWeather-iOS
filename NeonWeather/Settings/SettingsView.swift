import SwiftUI

struct SettingsView: View {
    let results: [Source: Result<Report, Error>]
    @AppStorage("source") private var choice: Source = .openMeteo
    @AppStorage("uiScale") private var scale = 1.0
    @Environment(\.dismiss) private var dismiss

    private var typeSize: DynamicTypeSize {
        if scale >= 1.5 { return .xxxLarge }
        if scale >= 1.25 { return .xxLarge }
        return scale > 1 ? .xLarge : .large
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Display size") {
                    Picker("Display size", selection: $scale) {
                        Text("100%").tag(1.0)
                        Text("110%").tag(1.1)
                        Text("125%").tag(1.25)
                        Text("150%").tag(1.5)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Weather provider") {
                    ForEach(Source.allCases) { source in
                        Button { choice = source } label: { row(source) }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
        .dynamicTypeSize(typeSize)
        .tint(WeatherTheme.cyan)
        .preferredColorScheme(.dark)
    }

    private func row(_ source: Source) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(source.rawValue).foregroundStyle(.white)
                status(results[source]).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if choice == source { Image(systemName: "checkmark") }
        }
    }

    private func status(_ result: Result<Report, Error>?) -> Text {
        switch result {
        case .success(let report)?: return Text("\(Int(report.temp.rounded()))° now")
        case .failure(let error)?: return Text(error.localizedDescription)
        case nil: return Text("Loading…")
        }
    }
}
