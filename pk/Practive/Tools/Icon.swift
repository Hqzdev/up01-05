import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let manifest = folder.appendingPathComponent("Contents.json")
var json = try JSONSerialization.jsonObject(with: Data(contentsOf: manifest)) as! [String: Any]
var images = json["images"] as! [[String: String]]
for index in images.indices {
    let scale = Int(images[index]["scale"]!.prefix(1))!
    let dimension = Int(images[index]["size"]!.split(separator: "x")[0])!
    let size = dimension * scale
    let name = "Steel-\(dimension)-\(scale).png"
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let transform = NSAffineTransform()
    transform.scale(by: CGFloat(size)/1024)
    transform.concat()
    let square = NSBezierPath(roundedRect: NSRect(x: 92, y: 92, width: 840, height: 840), xRadius: 195, yRadius: 195)
    NSGradient(starting: NSColor(red: 0.20, green: 0.09, blue: 0.45, alpha: 1), ending: NSColor(red: 0.60, green: 0.39, blue: 1, alpha: 1))!.draw(in: square, angle: 70)
    func polygon(_ points: [(Int, Int)], _ color: NSColor) {
        let path = NSBezierPath()
        for (i, pair) in points.enumerated() {
            let pt = NSPoint(x: pair.0, y: pair.1)
            if i == 0 { path.move(to: pt) } else { path.line(to: pt) }
        }
        path.close()
        color.setFill()
        path.fill()
    }
    let edge = NSColor(red: 0.63, green: 0.74, blue: 1, alpha: 1)
    polygon([(245,670),(592,670),(784,765),(437,765)], .white)
    polygon([(592,670),(784,765),(784,684),(592,589)],edge)
    polygon([(469,590),(660,684),(660,431),(469,338)],edge)
    polygon([(592,338),(784,433),(784,353),(592,258)],edge)
    polygon([(245,670),(592,670),(592,589),(469,589),(469,338),(592,338),(592,258),(245,258),(245,338),(368,338),(368,589),(245,589)],.white)
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    images[index]["filename"] = name
}
json["images"] = images
try JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys]).write(to: manifest)
