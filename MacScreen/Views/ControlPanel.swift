import SwiftUI

struct ControlPanel: View {
    let store: ScreenStore
    @State private var settings = false

    private var details: Bool { settings || store.updates.visible }

    var body: some View {
        VStack(spacing: 10) {
            header
            if store.updates.visible {
                UpdateView(store: store)
            } else if settings {
                PreferencesView(store: store)
            } else {
                FilterSection(store: store, settings: $settings)
                PowerSection(store: store)
            }
        }
        .padding(12)
        .frame(width: 354)
        .onAppear { store.opened() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            store.refreshLogin()
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            if details {
                action("Zurück", symbol: "chevron.left") {
                    settings = false
                    store.updates.close()
                }
                .keyboardShortcut(.cancelAction)
                .disabled(store.updates.busy)
            }
            Text(store.updates.visible ? "Softwareupdate" : settings ? "Einstellungen" : "Mac Screen")
                .font(.title3.weight(.semibold))
            Spacer()
            if !details {
                if let release = store.updates.checks.available {
                    Button {
                        store.updates.showAvailable()
                    } label: {
                        Label("Update \(release.version)", systemImage: "arrow.down.circle.fill")
                            .lineLimit(1)
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.tint)
                    .help("Verfügbare Version anzeigen")
                }
                Menu {
                    Button("Einstellungen …", systemImage: "gearshape") { settings = true }
                        .keyboardShortcut(",")
                    Button("Nach Updates suchen …", systemImage: "arrow.triangle.2.circlepath") {
                        store.updates.check()
                    }
                    Divider()
                    Button("Mac Screen beenden") { NSApplication.shared.terminate(nil) }
                        .keyboardShortcut("q")
                } label: {
                    Label("Weitere Optionen", systemImage: "ellipsis.circle")
                        .labelStyle(.iconOnly)
                        .font(.system(size: 18))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Weitere Optionen")
            }
        }
        .padding(.leading, details ? 2 : 6)
        .padding(.trailing, 2)
        .padding(.bottom, 2)
    }

    @ViewBuilder
    private func action(_ title: String, symbol: String, perform: @escaping () -> Void) -> some View {
        let button = Button(action: perform) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(nsColor: .labelColor))
                .frame(width: 20, height: 20)
        }
        .help(title)
        .buttonBorderShape(.circle)
        if #available(macOS 26, *) {
            button.buttonStyle(.glass)
        } else {
            button.buttonStyle(.bordered)
        }
    }
}

private struct FilterSection: View {
    @Bindable var store: ScreenStore
    @Binding var settings: Bool

    private var temperature: Binding<Double> {
        Binding(get: { store.prefs.temperature }, set: { value in
            var prefs = store.prefs
            if prefs.mode == .off { prefs.mode = .manual }
            prefs.temperature = (value / 50).rounded() * 50
            store.prefs = prefs
        })
    }

    var body: some View {
        ControlGroupBox {
            HStack(spacing: 10) {
                SymbolBadge(symbol: "sun.max.fill", tint: .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Farbtemperatur").font(.headline).lineLimit(1).minimumScaleFactor(0.9)
                    let kelvin = Int(store.prefs.temperature).formatted(.number.grouping(.never))
                    Text(store.prefs.mode == .solar ? "Nachts \(kelvin) K" : "\(kelvin) K")
                        .monospacedDigit().foregroundStyle(.secondary).font(.callout)
                }
                Spacer(minLength: 0)
                Picker("Farbfilter", selection: $store.prefs.mode) {
                    ForEach(FilterMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.menu).labelsHidden().fixedSize()
                .help("Im Modus „Automatisch“ wird das Display bei Sonnenuntergang wärmer und bei Sonnenaufgang wieder neutral.")
            }
            HStack(spacing: 8) {
                Image(systemName: "sun.haze.fill").foregroundStyle(.orange)
                Slider(value: temperature, in: 2000...6500)
                    .tint(.orange)
                    .accessibilityLabel(store.prefs.mode == .solar ? "Nachttemperatur" : "Farbtemperatur")
                    .accessibilityValue("\(Int(store.prefs.temperature)) Kelvin")
                    .help("Warm (2000 K) bis neutral (6500 K)")
                Image(systemName: "sun.max.fill").foregroundStyle(.secondary)
            }
            Divider()
            Button { settings = true } label: {
                SolarRow(cycle: store.solar, place: store.prefs.place)
            }
            .buttonStyle(.plain)
            .help("Sonnenzeiten für \(store.prefs.place.name) · Standort ändern")
            if store.prefs.mode == .solar && !store.fluxRunning {
                HStack {
                    RowLabel(title: "Aktuelle Temperatur", symbol: "thermometer.medium")
                    Spacer()
                    Text("\(Int(store.effectiveTemperature.rounded()).formatted(.number.grouping(.never))) K")
                        .monospacedDigit().foregroundStyle(.secondary)
                }
                .font(.callout)
            }
            if store.fluxRunning && store.prefs.mode != .off {
                Notice(text: "Filter pausiert. Beende f.lux, um die Farben mit Mac Screen zu steuern.")
            }
            if let error = store.filterError { Notice(text: error) }
        }
    }
}

private struct PowerSection: View {
    @Bindable var store: ScreenStore
    private var power: PowerSession { store.power }
    private let presets = [15, 30, 60, 120, 240, 480, 0]

    var body: some View {
        ControlGroupBox {
            HStack(spacing: 10) {
                SymbolBadge(symbol: "cup.and.saucer.fill", tint: .blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mac wachhalten").font(.headline)
                    Group {
                        if let end = power.end {
                            Text("Bis \(end, format: .dateTime.hour().minute()) Uhr")
                        } else {
                            Text(power.active ? "Unbegrenzt" : "Aus")
                        }
                    }
                    .monospacedDigit().foregroundStyle(.secondary).font(.callout)
                }
                Spacer()
                Toggle("Mac wachhalten", isOn: Binding(get: { power.active }, set: {
                    if $0 { store.start() } else { power.stop() }
                })).toggleStyle(.switch).labelsHidden()
            }
            Divider()
            HStack {
                RowLabel(title: "Dauer", symbol: "clock")
                Spacer()
                Picker("Dauer", selection: $store.prefs.minutes) {
                    ForEach(presets, id: \.self) { minutes in
                        Text(minutes == 0 ? "Unbegrenzt" : minutes < 60 ? "\(minutes) Min." : "\(minutes / 60) Std.")
                            .tag(minutes)
                    }
                }
                .pickerStyle(.menu).labelsHidden().fixedSize()
                .help("Eine Änderung startet die gewählte Dauer neu.")
            }
            HStack {
                RowLabel(title: "Auch Display wachhalten", symbol: "display")
                Spacer()
                Toggle("Auch Display wachhalten", isOn: $store.prefs.display)
                    .toggleStyle(.switch).controlSize(.small).labelsHidden()
                    .help("Während einer Sitzung auch das Display wachhalten")
            }
            if let error = power.error { Notice(text: error) }
        }
    }
}
