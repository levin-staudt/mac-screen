import SwiftUI

struct ControlGroupBox<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 11) { content }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct SymbolBadge: View {
    let symbol: String
    let tint: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: 36, height: 36)
            .background(tint.opacity(0.15), in: Circle())
            .accessibilityHidden(true)
    }
}

struct RowLabel: View {
    let title: String
    let symbol: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).frame(width: 18).foregroundStyle(.secondary)
            Text(title)
        }
    }
}

struct SolarRow: View {
    let cycle: SolarCycle
    let place: Place

    var body: some View {
        HStack(spacing: 6) {
            if let event = cycle.next {
                Label {
                    Text("\(event.rising ? "Sonnenaufgang" : "Sonnenuntergang") \(event.date, format: .dateTime.hour().minute())")
                        .monospacedDigit()
                } icon: {
                    Image(systemName: event.rising ? "sunrise" : "sunset").frame(width: 18)
                }
                .layoutPriority(1)
            } else {
                Label(cycle.warmth > 0.5 ? "Polarnacht" : "Polartag", systemImage: "sun.horizon")
            }
            Spacer(minLength: 2)
            Text(place == .berlin ? place.name : "Standort").foregroundStyle(.secondary)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .lineLimit(1)
        .font(.callout)
        .contentShape(Rectangle())
    }
}

struct Notice: View {
    let text: String
    var body: some View {
        Label { Text(text).fixedSize(horizontal: false, vertical: true) } icon: {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
        .font(.callout).foregroundStyle(.secondary)
    }
}
