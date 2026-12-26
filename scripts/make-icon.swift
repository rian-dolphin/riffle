// Draws the AltTab Blood app icon and writes one PNG per iconset size.
// Usage: swift scripts/make-icon.swift OUT.iconset
// Run by scripts/make-icon.sh, which turns the iconset into an .icns with iconutil.
// Only CoreGraphics and ImageIO are used, so no display or Xcode is needed.
import CoreGraphics
import Foundation
import ImageIO

// Design on a 1024 grid, origin top-left. macOS app icons keep the artwork inside
// an 824-point rounded square with a 100-point margin, leaving room for the shadow.
let grid: CGFloat = 1024
let plate = CGRect(x: 100, y: 100, width: 824, height: 824)

func color(_ r: Int, _ g: Int, _ b: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: a)
}

func roundRect(_ r: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func render(pixels: Int) -> CGImage {
    // At 64 px and below the dots blur into noise, so drop them and make the
    // windows and title bar heavier; the silhouette has to carry the icon.
    let small = pixels <= 64
    let space = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                        bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let s = CGFloat(pixels) / grid
    ctx.scaleBy(x: s, y: s)
    ctx.translateBy(x: 0, y: grid)   // flip to top-left origin
    ctx.scaleBy(x: 1, y: -1)
    ctx.setAllowsAntialiasing(true)
    ctx.interpolationQuality = .high

    // Plate: teal at the top falling to deep indigo at the bottom.
    let platePath = roundRect(plate, 185)
    ctx.saveGState()
    ctx.addPath(platePath)
    ctx.clip()
    let gradient = CGGradient(colorsSpace: space,
                              colors: [color(38, 190, 176), color(44, 92, 196), color(38, 42, 124)] as CFArray,
                              locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 512, y: plate.minY),
                           end: CGPoint(x: 512, y: plate.maxY), options: [])
    ctx.restoreGState()

    // Back window: a pale ghost behind the front one, so the stack reads as two windows.
    let back = CGRect(x: 230, y: 282, width: 480, height: 340)
    ctx.addPath(roundRect(back, 56))
    ctx.setFillColor(color(255, 255, 255, small ? 0.8 : 0.5))
    ctx.fillPath()

    // Front window: solid white with a dark title bar, lifted by a soft shadow.
    let front = CGRect(x: 314, y: 432, width: 480, height: 340)
    let frontPath = roundRect(front, 56)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 36, color: color(10, 14, 60, 0.45))
    ctx.addPath(frontPath)
    ctx.setFillColor(color(255, 255, 255))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(frontPath)
    ctx.clip()
    ctx.setFillColor(color(30, 36, 102))
    ctx.fill(CGRect(x: front.minX, y: front.minY, width: front.width, height: small ? 150 : 112))
    ctx.restoreGState()

    // Traffic-light dots in the title bar.
    if !small {
        for x in [360.0, 412.0, 464.0] {
            ctx.addEllipse(in: CGRect(x: x - 19, y: 488 - 19, width: 38, height: 38))
        }
        ctx.setFillColor(color(255, 255, 255, 0.9))
        ctx.fillPath()
    }

    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
        fatalError("cannot create \(url.path)")
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("cannot write \(url.path)") }
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("usage: swift make-icon.swift OUT.iconset\n".data(using: .utf8)!)
    exit(2)
}
let outDir = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

// iconutil's naming: icon_<pt>x<pt>[@2x].png, where @2x files are double the pixel size.
let entries: [(String, Int)] = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024),
]
for (name, px) in entries {
    writePNG(render(pixels: px), to: outDir.appendingPathComponent(name))
}
print("wrote \(entries.count) PNGs to \(outDir.path)")
