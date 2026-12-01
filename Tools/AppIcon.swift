import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Zeichnet das App-Icon „Batterie mit Blitz“ im Morpheus-Design:
// weiße Batterie auf dem Blauverlauf #3B74F0 → #1E3A8A, darin ein Blitz in Tiefblau #1E3A8A.
//
// Aufruf (im Projektordner):  swift Tools/AppIcon.swift
// Ergebnis:
//   MorpheusBattery/AppIcon.icon/Assets/batterie.png, blitz.png   Ebenen für macOS 26 und neuer
//   MorpheusBattery/Assets.xcassets/AppIcon.appiconset/*.png       flache Fassungen für ältere macOS-Versionen
//
// Die Koordinaten liegen in einem Raster von 100 × 100 und werden auf 1024 skaliert.

let size = 1024.0
let k = size / 100
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let layerDir = root.appendingPathComponent("MorpheusBattery/AppIcon.icon/Assets")
let setDir = root.appendingPathComponent("MorpheusBattery/Assets.xcassets/AppIcon.appiconset")
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: space, components: [
        Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255, a,
    ])!
}

func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * k, y: y * k) }

func roundedRect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> CGPath {
    CGPath(roundedRect: CGRect(x: x * k, y: y * k, width: w * k, height: h * k),
           cornerWidth: r * k, cornerHeight: r * k, transform: nil)
}

func makeContext(_ pixels: Int = Int(size)) -> CGContext {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Koordinaten von oben links wie im Entwurf
    ctx.translateBy(x: 0, y: Double(pixels))
    ctx.scaleBy(x: 1, y: -1)
    ctx.scaleBy(x: Double(pixels) / size, y: Double(pixels) / size)
    return ctx
}

@discardableResult
func save(_ ctx: CGContext, _ url: URL) -> CGImage {
    let image = ctx.makeImage()!
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
    return image
}

let white = color(0xFFFFFF)
let navy = color(0x1E3A8A)

// Batterie: Körper (33, 22) 34 × 60 mit Rundung 9, Pol oben (42, 15.5) 16 × 8
func drawBattery(_ ctx: CGContext) {
    ctx.setFillColor(white)
    ctx.addPath(roundedRect(33, 22, 34, 60, 9))
    ctx.addPath(roundedRect(42, 15.5, 16, 8, 3))
    ctx.fillPath()
}

// Blitz um den Mittelpunkt (50, 52), Höhe 34
func drawBolt(_ ctx: CGContext) {
    let s = 17.0
    let points: [(Double, Double)] = [(0.15, -1), (-0.55, 0.12), (-0.02, 0.12), (-0.15, 1), (0.55, -0.12), (0.02, -0.12)]
    ctx.beginPath()
    for (i, q) in points.enumerated() {
        let point = p(50 + q.0 * s, 52 + q.1 * s)
        if i == 0 { ctx.move(to: point) } else { ctx.addLine(to: point) }
    }
    ctx.closePath()
    ctx.setFillColor(navy)
    ctx.setStrokeColor(navy)
    ctx.setLineJoin(.round)
    ctx.setLineWidth(1.2 * k)
    ctx.drawPath(using: .fillStroke)
}

// Ebenen für Icon Composer (transparent, 1024 × 1024)
try FileManager.default.createDirectory(at: layerDir, withIntermediateDirectories: true)
let batteryLayer = makeContext()
drawBattery(batteryLayer)
save(batteryLayer, layerDir.appendingPathComponent("batterie.png"))
let boltLayer = makeContext()
drawBolt(boltLayer)
save(boltLayer, layerDir.appendingPathComponent("blitz.png"))

// Flache Fassungen für macOS vor 26: Icon-Raster von Apple, Fläche 824 × 824 mit Rand 100 und Schatten
func flatIcon(pixels: Int) -> CGContext {
    let ctx = makeContext(pixels)
    let inset = 100.0, body = 824.0, radius = 185.4
    let rect = CGRect(x: inset, y: inset, width: body, height: body)
    let shape = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 10), blur: 20, color: color(0x000000, 0.3))
    ctx.addPath(shape)
    ctx.setFillColor(navy)
    ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()
    let gradient = CGGradient(colorsSpace: space, colors: [color(0x3B74F0), color(0x1E3A8A)] as CFArray,
                              locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: inset), end: CGPoint(x: 0, y: inset + body), options: [])
    // Motiv auf die Fläche verkleinert, wie macOS es bei der .icon-Datei tut
    ctx.translateBy(x: inset, y: inset)
    ctx.scaleBy(x: body / size, y: body / size)
    drawBattery(ctx)
    drawBolt(ctx)
    ctx.restoreGState()
    return ctx
}

for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
    let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
    save(flatIcon(pixels: points * scale), setDir.appendingPathComponent(name))
}
print("App-Icon geschrieben")
