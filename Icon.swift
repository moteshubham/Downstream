import AppKit
let path = ".cache/AppIcon.iconset"
try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(n)/100, y: CGFloat(n)/100)
        let square = NSBezierPath(roundedRect: NSRect(x: 9,y: 9,width: 82,height: 82), xRadius: 19, yRadius: 19)
        NSGradient(starting: .init(srgbRed: 0.09,green: 0.24,blue: 0.92,alpha: 1), ending: .init(srgbRed: 0.12,green: 0.76,blue: 1,alpha: 1))!.draw(in: square, angle: 75)
        let arrow = NSBezierPath()
        arrow.lineWidth = 8
        arrow.lineCapStyle = .round
        arrow.lineJoinStyle = .round
        arrow.move(to: .init(x:50,y:74))
        arrow.line(to: .init(x:50,y:39))
        arrow.move(to: .init(x:33,y:54))
        arrow.line(to: .init(x:50,y:37))
        arrow.line(to: .init(x:67,y:54))
        arrow.move(to: .init(x:30,y:24))
        arrow.line(to: .init(x:70,y:24))
        NSColor.white.setStroke()
        arrow.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 2 ? "@2x" : ""
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(filePath: "\(path)/icon_\(size)x\(size)\(suffix).png"))
    }
}
