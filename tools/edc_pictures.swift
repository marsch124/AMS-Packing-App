// swift tools/edc_pictures.swift <folder of SVGs> <folder for JPEGs> — see edc_pictures.py
import AppKit
let a = CommandLine.arguments, fm = FileManager.default
for f in try fm.contentsOfDirectory(atPath: a[1]).sorted() where f.hasSuffix(".svg") {
    guard let im = NSImage(contentsOfFile: a[1] + "/" + f) else { print("not read:", f); exit(1) }
    let k: CGFloat = f.hasPrefix("pouch") ? 2 : 2.4
    let w = Int(im.size.width * k), h = Int(im.size.height * k)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    im.draw(in: NSRect(x: 0, y: 0, width: w, height: h))
    try rep.representation(using: .jpeg, properties: [.compressionFactor: 0.82])!.write(to: URL(fileURLWithPath: a[2] + "/" + f.replacingOccurrences(of: ".svg", with: ".jpg")))
}
