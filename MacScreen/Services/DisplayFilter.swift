import CoreGraphics

private extension ColorCurve {
    static func read(_ id: CGDirectDisplayID) -> Self? {
        let capacity = CGDisplayGammaTableCapacity(id)
        guard capacity > 0 else { return nil }
        var red = Array(repeating: Float.zero, count: Int(capacity))
        var green = red, blue = red
        var count: UInt32 = 0
        guard CGGetDisplayTransferByTable(id, capacity, &red, &green, &blue, &count) == .success,
              count > 0 else { return nil }
        return Self(red: Array(red.prefix(Int(count))), green: Array(green.prefix(Int(count))),
                    blue: Array(blue.prefix(Int(count))))
    }

    func apply(_ id: CGDirectDisplayID) -> Bool {
        CGSetDisplayTransferByTable(id, UInt32(red.count), red, green, blue) == .success
    }
}

@MainActor
final class DisplayFilter {
    private var originals: [CGDirectDisplayID: ColorCurve] = [:]

    func update(kelvin: Double) -> String? {
        guard kelvin < 6500 else { return restore() }
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else {
            return "Kein aktives Display gefunden."
        }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &ids, &count) == .success else {
            return "Displays konnten nicht gelesen werden."
        }
        originals = originals.filter { CGDisplayIsOnline($0.key) != 0 }
        var failed = false
        for id in ids.prefix(Int(count)) where CGDisplayIsInMirrorSet(id) == 0 || CGDisplayMirrorsDisplay(id) == 0 {
            guard let base = originals[id] ?? ColorCurve.read(id), base.warmed(to: kelvin).apply(id) else {
                failed = true
                continue
            }
            originals[id] = base
        }
        return failed ? "Mindestens ein Display unterstützt den Farbfilter nicht." : nil
    }

    @discardableResult
    func restore() -> String? {
        originals = originals.filter { id, curve in CGDisplayIsOnline(id) != 0 && !curve.apply(id) }
        return originals.isEmpty ? nil : "Die ursprünglichen Farben konnten nicht wiederhergestellt werden."
    }
}
