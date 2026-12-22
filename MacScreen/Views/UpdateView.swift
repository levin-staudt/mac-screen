import SwiftUI

struct UpdateView: View {
    let store: ScreenStore
    private var updates: UpdateStore { store.updates }

    var body: some View {
        ControlGroupBox {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mac Screen").font(.headline)
                    Text("Installierte Version \(updates.current)")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                if updates.busy { ProgressView().controlSize(.small) }
            }
            Divider()
            switch updates.state {
            case .idle: EmptyView()
            case .checking: Text("Auf GitHub nach Updates suchen …")
            case .downloading: Text("Update laden und Signatur prüfen …")
            case .restarting: Text("Mac Screen wird neu gestartet …")
            case .current:
                Label("Mac Screen ist auf dem neuesten Stand.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.primary, .green)
            case .available(let release):
                Text("Version \(release.version) ist verfügbar.").font(.headline)
                Link("Änderungen auf GitHub ansehen", destination: release.notes)
                if store.power.active {
                    Notice(text: "Beim Neustart endet die laufende Wachhalte-Sitzung.")
                }
                Button {
                    updates.install(from: store)
                } label: {
                    Text("Installieren und neu starten").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large)
            case .failed(let reason):
                Notice(text: reason)
                HStack {
                    Link("GitHub-Releases", destination: UpdateRelease.repository)
                    Spacer()
                    Button("Erneut suchen") { updates.check() }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
