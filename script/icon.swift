import AppKit

// Rebuild the app icon from its vector artwork with “swift script/icon.swift”.
let assets = URL(fileURLWithPath: "MacScreen/Assets.xcassets", isDirectory: true)
let output = assets.appendingPathComponent("AppIcon.appiconset", isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
let info = ["author": "xcode", "version": 1] as [String: Any]
func write(_ json: [String: Any], at dir: URL) throws {
    try JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys])
        .write(to: dir.appendingPathComponent("Contents.json"))
}
try write(["info": info], at: assets)
var images: [[String: String]] = []
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        let context = NSGraphicsContext(bitmapImageRep: image)!
        NSGraphicsContext.current = context
        let factor = Double(pixels) / 1024
        context.cgContext.scaleBy(x: factor, y: factor)
        let tile = NSBezierPath(roundedRect: NSRect(x: 96, y: 96, width: 832, height: 832), xRadius: 190, yRadius: 190)
        func rgb(_ hex: Int) -> NSColor {
            NSColor(srgbRed: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1)
        }
        let shadow = NSShadow()
        shadow.shadowBlurRadius = 24 * factor
        shadow.shadowOffset = .init(width: 0, height: -12 * factor)
        shadow.shadowColor = .black.withAlphaComponent(0.28)
        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        rgb(0x282559).setFill()
        tile.fill()
        NSGraphicsContext.restoreGraphicsState()
        tile.addClip()
        NSGradient(colors: [rgb(0x151938), rgb(0x51449a), rgb(0xff8664), rgb(0xffcb70)])!.draw(
            from: .init(x: 512, y: 927), to: .init(x: 512, y: 355), options: [.drawsAfterEndingLocation])
        rgb(0xffefb5).setFill()
        NSBezierPath(ovalIn: .init(x: 314, y: 277, width: 396, height: 396)).fill()
        func polygon(_ points: [(Double,Double)], _ color: Int) {
            let path = NSBezierPath()
            path.move(to: NSPoint(x: 0, y: 0))
            for (x,y) in points { path.line(to: NSPoint(x: x, y: y)) }
            path.line(to: NSPoint(x: 1024, y: 0))
            path.close()
            rgb(color).setFill()
            path.fill()
        }
        polygon([(0,630),(195,521),(310,559),(510,376),(767,532),(964,488),(1024,580)], 0x785087)
        polygon([(0,565),(250,425),(403,383),(588,397),(753,432),(1024,601)], 0x34336b)
        NSGradient(starting: rgb(0x18183c), ending: rgb(0xd07186))!.draw(in: .init(x: 0,y: 0,width: 1024,height: 380), angle: 90)
        for i in 0..<4 {
            let w = 195 - i * 44
            rgb(0xffc079).setFill()
            NSBezierPath(roundedRect: .init(x: 512 - w/2, y: 351-i*40, width: w, height: 15), xRadius: 8, yRadius: 8).fill()
        }
        polygon([(0,490),(170,400),(365,307),(201,271),(525,105),(722,235),(649,274),(967,417),(1024,448)], 0x151938)
        rgb(0xffefdb).setFill()
        for (x,y,r) in [(262,690,11),(344,799,6),(711,717,10),(753,662,5),(610,804,7)] {
            NSBezierPath(ovalIn: .init(x: x-r,y: y-r,width: 2*r,height: 2*r)).fill()
        }
        NSColor.white.withAlphaComponent(0.17).setStroke()
        tile.lineWidth = 6
        tile.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let file = "icon_\(size)@\(scale)x.png"
        try image.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(file))
        images.append(["size":"\(size)x\(size)", "idiom":"mac", "scale":"\(scale)x", "filename": file])
    }
}
try write(["info": info, "images": images], at: output)
