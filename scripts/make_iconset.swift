import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import AppKit

guard CommandLine.arguments.count == 3 else {
    fputs("Usage: make_iconset.swift <src.png> <out.icns>\n", stderr)
    exit(1)
}

let srcPath = CommandLine.arguments[1]
let outIcnsPath = CommandLine.arguments[2]

guard let img = NSImage(contentsOfFile: srcPath),
      let cgImg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fputs("Cannot load source icon: \(srcPath)\n", stderr)
    exit(1)
}

func renderSquirclePNG(size: Int) -> Data {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: size * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fputs("Failed CGContext for size \(size)\n", stderr)
        exit(1)
    }

    ctx.interpolationQuality = .high
    let margin = CGFloat(size) * 0.085
    let rect = CGRect(x: margin, y: margin, width: CGFloat(size) - margin * 2, height: CGFloat(size) - margin * 2)
    let radius = rect.width * 0.225

    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    ctx.draw(cgImg, in: rect)
    ctx.restoreGState()

    guard let outImg = ctx.makeImage() else { exit(1) }
    let data = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(data as CFMutableData, UTType.png.identifier as CFString, 1, nil) else {
        exit(1)
    }
    CGImageDestinationAddImage(dest, outImg, nil)
    guard CGImageDestinationFinalize(dest) else { exit(1) }
    return data as Data
}

// Standard modern macOS PNG-backed ICNS chunks
let chunks: [(String, Int)] = [
    ("icp4", 16),
    ("icp5", 32),
    ("ic11", 32),
    ("ic12", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024)
]

var body = Data()
for (ostype, size) in chunks {
    let png = renderSquirclePNG(size: size)
    var chunkLen = UInt32(8 + png.count).bigEndian
    body.append(contentsOf: ostype.utf8)
    withUnsafeBytes(of: &chunkLen) { body.append(contentsOf: $0) }
    body.append(png)
}

var icns = Data()
icns.append(contentsOf: "icns".utf8)
var totalLen = UInt32(8 + body.count).bigEndian
withUnsafeBytes(of: &totalLen) { icns.append(contentsOf: $0) }
icns.append(body)

try icns.write(to: URL(fileURLWithPath: outIcnsPath), options: .atomic)
print("Generated native squircle AppIcon.icns (\(icns.count) bytes)")
