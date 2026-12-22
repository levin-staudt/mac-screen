import Foundation

struct ColorCurve: Equatable {
    var red: [Float]
    var green: [Float]
    var blue: [Float]

    /// Approximate warm white points (sRGB), normalized to the original profile at 6500 K.
    func warmed(to kelvin: Double) -> ColorCurve {
        let t = min(6500, max(2000, kelvin)) / 100
        guard t < 65 else { return self }
        let g = Float((99.4708 * log(t) - 161.1196) / (99.4708 * log(65.0) - 161.1196))
        let b = Float((138.5177 * log(t - 10) - 305.0448) / (138.5177 * log(55.0) - 305.0448))
        return ColorCurve(red: red, green: green.map { $0 * g }, blue: blue.map { $0 * b })
    }
}
