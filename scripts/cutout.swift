import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import AppKit

// Clean flood-fill background removal for pure-white studio clay cutouts
// Preserves white elements INSIDE the character (like crumpled white paper balls and Apple logo!)
// while cleanly removing only the connected exterior pure-white background with smooth anti-aliased edge feathering.

guard CommandLine.arguments.count >= 3 else {
    fputs("Usage: cutout.swift <input> <output.png> [threshold]\n", stderr)
    exit(1)
}

let inputPath = CommandLine.arguments[1]
let outputPath = CommandLine.arguments[2]
let customThreshold = CommandLine.arguments.count >= 4 ? (Int(CommandLine.arguments[3]) ?? 232) : 232

guard let srcImage = NSImage(contentsOfFile: inputPath),
      let cgImage = srcImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fputs("Failed to load image: \(inputPath)\n", stderr)
    exit(1)
}

let width = cgImage.width
let height = cgImage.height
let bytesPerPixel = 4
let bytesPerRow = width * bytesPerPixel
var pixels = [UInt8](repeating: 0, count: height * bytesPerRow)

let colorSpace = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: &pixels,
    width: width,
    height: height,
    bitsPerComponent: 8,
    bytesPerRow: bytesPerRow,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fputs("Failed to create CGContext\n", stderr)
    exit(1)
}

ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

// Step 1: BFS flood-fill from image border for near-white background pixels
var isBg = [Bool](repeating: false, count: width * height)
var queue = [Int]()
queue.reserveCapacity(width * height / 2)

@inline(__always)
func isNearWhite(_ idx: Int, threshold: Int) -> Bool {
    let off = idx * 4
    let r = Int(pixels[off])
    let g = Int(pixels[off + 1])
    let b = Int(pixels[off + 2])
    let minC = min(r, min(g, b))
    let maxC = max(r, max(g, b))
    return minC >= threshold && (maxC - minC) <= 22
}

// Seed border pixels
for x in 0..<width {
    let top = x
    let bot = (height - 1) * width + x
    if isNearWhite(top, threshold: 238) && !isBg[top] { isBg[top] = true; queue.append(top) }
    if isNearWhite(bot, threshold: 238) && !isBg[bot] { isBg[bot] = true; queue.append(bot) }
}
for y in 0..<height {
    let left = y * width
    let right = y * width + (width - 1)
    if isNearWhite(left, threshold: 238) && !isBg[left] { isBg[left] = true; queue.append(left) }
    if isNearWhite(right, threshold: 238) && !isBg[right] { isBg[right] = true; queue.append(right) }
}

var head = 0
while head < queue.count {
    let curr = queue[head]
    head += 1
    let cx = curr % width
    let cy = curr / width

    let neighbors = [
        (cx > 0 ? curr - 1 : -1),
        (cx + 1 < width ? curr + 1 : -1),
        (cy > 0 ? curr - width : -1),
        (cy + 1 < height ? curr + width : -1)
    ]
    for n in neighbors where n >= 0 && !isBg[n] {
        if isNearWhite(n, threshold: customThreshold) {
            isBg[n] = true
            queue.append(n)
        }
    }
}

// Step 1b: Also detect trapped interior pure-white studio holes (e.g. between arm and laptop)
// Shaded white clay (like paper balls or Apple logo) has warm/cool shadows and stays below pure 249 white;
// flat studio holes have contiguous pure white cores >= 250.
var visitedHole = [Bool](repeating: false, count: width * height)
for i in 0..<(width * height) {
    if isBg[i] || visitedHole[i] { continue }
    let off = i * 4
    let r = Int(pixels[off]), g = Int(pixels[off + 1]), b = Int(pixels[off + 2])
    if min(r, min(g, b)) >= 250 && (max(r, max(g, b)) - min(r, min(g, b))) <= 4 {
        var comp = [Int]()
        var hq = [i]
        visitedHole[i] = true
        var hHead = 0
        while hHead < hq.count {
            let curr = hq[hHead]
            hHead += 1
            comp.append(curr)
            let cx = curr % width
            let cy = curr / width
            let nbrs = [
                (cx > 0 ? curr - 1 : -1),
                (cx + 1 < width ? curr + 1 : -1),
                (cy > 0 ? curr - width : -1),
                (cy + 1 < height ? curr + width : -1)
            ]
            for n in nbrs where n >= 0 && !isBg[n] && !visitedHole[n] {
                if isNearWhite(n, threshold: 242) {
                    visitedHole[n] = true
                    hq.append(n)
                }
            }
        }
        // Only treat large flat pure-white studio pockets as background holes
        if comp.count >= 120 {
            for idx in comp { isBg[idx] = true }
        }
    }
}

// Step 2: Softly de-fringe 2-pixel halo around background boundary
var alpha = [UInt8](repeating: 255, count: width * height)
for i in 0..<(width * height) {
    if isBg[i] {
        alpha[i] = 0
    }
}

// Smooth anti-alias pass on boundary foreground pixels that are light gray/white-ish
for pass in 0..<2 {
    let currentAlpha = alpha
    for y in 1..<(height - 1) {
        for x in 1..<(width - 1) {
            let idx = y * width + x
            guard currentAlpha[idx] > 0 else { continue }
            let touchesTransparent =
                currentAlpha[idx - 1] == 0 ||
                currentAlpha[idx + 1] == 0 ||
                currentAlpha[idx - width] == 0 ||
                currentAlpha[idx + width] == 0
            if touchesTransparent {
                let off = idx * 4
                let r = Double(pixels[off])
                let g = Double(pixels[off + 1])
                let b = Double(pixels[off + 2])
                let lum = 0.299 * r + 0.587 * g + 0.114 * b
                let sat = max(r, max(g, b)) - min(r, min(g, b))
                if lum > 220 && sat < 28 {
                    let factor = max(0.0, min(1.0, (248.0 - lum) / 28.0))
                    alpha[idx] = UInt8(factor * (pass == 0 ? 150.0 : 210.0))
                } else if pass == 0 {
                    // Slight edge smoothing
                    alpha[idx] = 225
                }
            }
        }
    }
}

// Apply alpha and find tight bounding box
var minX = width, maxX = 0, minY = height, maxY = 0
for y in 0..<height {
    for x in 0..<width {
        let idx = y * width + x
        let a = alpha[idx]
        let off = idx * 4
        if a == 0 {
            pixels[off] = 0
            pixels[off + 1] = 0
            pixels[off + 2] = 0
            pixels[off + 3] = 0
        } else {
            if x < minX { minX = x }
            if x > maxX { maxX = x }
            if y < minY { minY = y }
            if y > maxY { maxY = y }
            if a < 255 {
                // De-matte white fringe slightly and premultiply
                let af = Double(a) / 255.0
                let r = max(0.0, min(255.0, (Double(pixels[off]) - 255.0 * (1.0 - af)) / max(0.15, af)))
                let g = max(0.0, min(255.0, (Double(pixels[off + 1]) - 255.0 * (1.0 - af)) / max(0.15, af)))
                let b = max(0.0, min(255.0, (Double(pixels[off + 2]) - 255.0 * (1.0 - af)) / max(0.15, af)))
                pixels[off] = UInt8(r * af)
                pixels[off + 1] = UInt8(g * af)
                pixels[off + 2] = UInt8(b * af)
                pixels[off + 3] = a
            }
        }
    }
}

guard let cutImage = ctx.makeImage() else {
    fputs("Failed to create output CGImage\n", stderr)
    exit(1)
}

// Crop to square around foreground with cozy padding, then resize to 768x768
let cropW = max(1, maxX - minX + 1)
let cropH = max(1, maxY - minY + 1)
let side = Int(Double(max(cropW, cropH)) * 1.08)
let cx = (minX + maxX) / 2
let cy = (minY + maxY) / 2

let outSize = 768
guard let outCtx = CGContext(
    data: nil,
    width: outSize,
    height: outSize,
    bitsPerComponent: 8,
    bytesPerRow: outSize * 4,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fputs("Failed to create output canvas\n", stderr)
    exit(1)
}

outCtx.interpolationQuality = .high
let scale = CGFloat(outSize) / CGFloat(side)
let drawRect = CGRect(
    x: CGFloat(outSize) / 2.0 - CGFloat(cx) * scale,
    y: CGFloat(outSize) / 2.0 - CGFloat(height - cy) * scale,
    width: CGFloat(width) * scale,
    height: CGFloat(height) * scale
)
outCtx.draw(cutImage, in: drawRect)

guard let finalImg = outCtx.makeImage() else {
    fputs("Failed to finalize image\n", stderr)
    exit(1)
}

let outURL = URL(fileURLWithPath: outputPath)
guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fputs("Failed to create PNG destination\n", stderr)
    exit(1)
}
CGImageDestinationAddImage(dest, finalImg, nil)
guard CGImageDestinationFinalize(dest) else {
    fputs("Failed to write PNG\n", stderr)
    exit(1)
}

print("Saved transparent cutout: \(outputPath) (\(outSize)x\(outSize))")
