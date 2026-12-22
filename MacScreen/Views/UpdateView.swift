import SwiftUI

struct UpdateView: View {
    let store: ScreenStore
    private var updates: UpdateStore { store.updates }

    var body: some View {
        @Bindable var checks = updates.checks
        Section {
            Toggle(isOn: $checks.automatic) {
                Label("Täglich nach Updates suchen", systemImage: "arrow.triangle.2.circlepath")
            }
            .toggleStyle(.switch)
            LabeledContent("Version \(updates.current)") {
                if updates.busy { ProgressView().controlSize(.small) }
                Button("Nach Updates suchen …") { updates.check() }
                    .disabled(updates.busy)
            }
            if let release = checks.available, !updates.busy {
                VStack(alignment: .leading, spacing: 8) {
                    Link("Änderungen in Version \(release.version) auf GitHub", destination: release.notes)
                    if store.power.active {
                        Notice(text: "Beim Neustart endet die laufende Wachhalte-Sitzung.")
                    }
                    Button("Installieren und neu starten") { updates.install(from: store) }
                        .buttonStyle(.borderedProminent)
                }
            }
            if case .failed(let reason) = updates.state {
                Notice(text: reason)
                Link("GitHub-Releases", destination: UpdateRelease.repository)
            }
        } header: {
            Text("Updates")
        } footer: {
            VStack(alignment: .leading, spacing: 3) {
                switch updates.state {
                case .downloading: Text("Update laden und Signatur prüfen …")
                case .restarting: Text("Mac Screen wird neu gestartet …")
                case .current where checks.available == nil:
                    Text("Mac Screen ist auf dem neuesten Stand.")
                default: EmptyView()
                }
                if let date = checks.lastSuccess {
                    Text("Zuletzt geprüft am \(date, format: .dateTime.day().month().hour().minute())")
                } else {
                    Text("Die Suche prüft GitHub. Du entscheidest, ob du ein Update lädst.")
                }
            }
        }
    }
}
