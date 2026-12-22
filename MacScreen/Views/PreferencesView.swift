import ServiceManagement
import SwiftUI

struct PreferencesView: View {
    let store: ScreenStore
    @State private var manual = false

    private var formHeight: CGFloat {
        if case .failed = store.updates.state { return 580 }
        if store.updates.checks.available != nil { return store.power.active ? 560 : 525 }
        return 455
    }

    var body: some View {
        Form {
            Section("Allgemein") {
                Toggle(isOn: Binding(get: { store.login == .enabled }, set: store.setLogin)) {
                    Label("Bei Anmeldung starten", systemImage: "person.crop.circle")
                }
                .toggleStyle(.switch)
                if store.login == .requiresApproval {
                    Button("Autostart in den Systemeinstellungen erlauben") {
                        SMAppService.openSystemSettingsLoginItems()
                    }.buttonStyle(.link)
                }
                if let error = store.loginError { Notice(text: error) }
            }
            Section {
                LabeledContent {
                    Text(store.prefs.place.name)
                } label: {
                    Label("Standort", systemImage: "location")
                }
                HStack {
                    Button(store.location.pending ? "Standort wird ermittelt …" : "Einmalig bestimmen") {
                        store.location.locate { place in store.prefs.place = place }
                    }
                    Spacer()
                    Button("Koordinaten eingeben …") { manual = true }
                }
                .disabled(store.location.pending)
                if let error = store.location.error { Notice(text: error) }
            } header: {
                Text("Sonnenzeiten")
            } footer: {
                Text("Die Automatik nutzt die Sonnenzeiten an deinem Standort. Deine Koordinaten bleiben auf diesem Mac.")
            }
            UpdateView(store: store)
        }
        .formStyle(.grouped)
        .frame(width: 480, height: formHeight)
        .sheet(isPresented: $manual) { CoordinateEditor(store: store) }
        .onAppear { store.refreshLogin() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            store.refreshLogin()
        }
    }
}

private struct CoordinateEditor: View {
    let store: ScreenStore
    @Environment(\.dismiss) private var dismiss
    @State private var latitude = ""
    @State private var longitude = ""

    private var coordinates: Place? {
        guard let lat = Double(latitude.replacingOccurrences(of: ",", with: ".")),
              let lon = Double(longitude.replacingOccurrences(of: ",", with: ".")) else { return nil }
        let place = Place(latitude: lat, longitude: lon)
        return place.valid ? place : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Koordinaten eingeben").font(.headline)
            Form {
                TextField("Breitengrad", text: $latitude, prompt: Text("−90 bis 90"))
                TextField("Längengrad", text: $longitude, prompt: Text("−180 bis 180"))
            }
            .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("Abbrechen") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Speichern") {
                    if let coordinates {
                        store.location.error = nil
                        store.prefs.place = coordinates
                        dismiss()
                    }
                }
                .disabled(coordinates == nil || coordinates == store.prefs.place)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 340)
        .onAppear {
            latitude = String(store.prefs.place.latitude)
            longitude = String(store.prefs.place.longitude)
        }
    }
}
