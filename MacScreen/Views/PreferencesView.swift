import ServiceManagement
import SwiftUI

struct PreferencesView: View {
    let store: ScreenStore
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var manual = false

    private var coordinates: Place? {
        guard let lat = Double(latitude.replacingOccurrences(of: ",", with: ".")),
              let lon = Double(longitude.replacingOccurrences(of: ",", with: ".")) else { return nil }
        let place = Place(latitude: lat, longitude: lon)
        return place.valid ? place : nil
    }

    var body: some View {
        ControlGroupBox {
            LoginItemRow(store: store)
            Divider()
            UpdateCheckRow(checks: store.updates.checks)
        }
        ControlGroupBox {
            HStack(spacing: 10) {
                SymbolBadge(symbol: "location.fill", tint: .blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Standort").font(.headline)
                    Text(store.prefs.place.name).font(.callout).foregroundStyle(.secondary)
                }
            }
            Text("Im Modus „Automatisch“ wird das Licht abends wärmer und morgens wieder neutral. Der Übergang dauert jeweils 30 Minuten.")
                .fixedSize(horizontal: false, vertical: true).font(.callout).foregroundStyle(.secondary)
            Button {
                store.location.locate { place in store.prefs.place = place }
            } label: {
                Text(store.location.pending ? "Standort wird ermittelt …" : "Standort einmalig bestimmen")
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .disabled(store.location.pending)
            if let error = store.location.error { Notice(text: error) }
            Divider()
            DisclosureGroup("Koordinaten eingeben", isExpanded: $manual) {
                VStack(alignment: .trailing, spacing: 8) {
                    LabeledContent("Breitengrad") {
                        TextField("−90 bis 90", text: $latitude).labelsHidden()
                            .accessibilityLabel("Breitengrad").frame(width: 125)
                    }
                    LabeledContent("Längengrad") {
                        TextField("−180 bis 180", text: $longitude).labelsHidden()
                            .accessibilityLabel("Längengrad").frame(width: 125)
                    }
                    Button("Speichern") {
                        if let coordinates {
                            store.location.error = nil
                            store.prefs.place = coordinates
                            manual = false
                        }
                    }
                    .disabled(coordinates == nil || coordinates == store.prefs.place || store.location.pending)
                }
                .textFieldStyle(.roundedBorder)
                .padding(.top, 6)
            }
        }
        .onChange(of: store.prefs.place, initial: true) { _, value in
            latitude = String(value.latitude)
            longitude = String(value.longitude)
        }
        Text("Die Koordinaten bleiben auf diesem Mac.")
            .font(.caption).foregroundStyle(.secondary).padding(.bottom, 3)
    }
}

private struct LoginItemRow: View {
    let store: ScreenStore

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                RowLabel(title: "Beim Anmelden starten", symbol: "person.crop.circle")
                Spacer()
                Toggle("Beim Anmelden starten", isOn: Binding(
                    get: { store.login == .enabled },
                    set: store.setLogin
                ))
                .toggleStyle(.switch).labelsHidden()
                .help("Mac Screen automatisch starten, wenn du dich am Mac anmeldest")
            }
            if store.login == .requiresApproval {
                Button("Autostart in den Systemeinstellungen erlauben") {
                    SMAppService.openSystemSettingsLoginItems()
                }
                .buttonStyle(.link)
                .font(.callout)
            }
            if let error = store.loginError { Notice(text: error) }
        }
    }
}

private struct UpdateCheckRow: View {
    @Bindable var checks: UpdateChecks

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                RowLabel(title: "Täglich nach Updates suchen", symbol: "arrow.triangle.2.circlepath")
                Spacer()
                Toggle("Täglich nach Updates suchen", isOn: $checks.automatic)
                    .toggleStyle(.switch).labelsHidden()
                    .help("GitHub einmal täglich prüfen. Updates werden nur auf Wunsch installiert.")
            }
            if checks.automatic, let date = checks.lastSuccess {
                Text("Zuletzt geprüft am \(date, format: .dateTime.day().month().hour().minute())")
                    .font(.caption).foregroundStyle(.secondary)
                    .padding(.leading, 26)
            }
        }
    }
}
