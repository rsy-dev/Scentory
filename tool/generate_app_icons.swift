#!/usr/bin/env swift
import AppKit
import CoreImage
import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let sourceURL = root.appendingPathComponent("assets/branding/scentory-logo-original.png")
let source = NSImage(contentsOf: sourceURL)!
let sourceCG = source.cgImage(forProposedRect: nil, context: nil, hints: nil)!
let chromaMask = CIColorKernel(source: """
  kernel vec4 chromaMask(__sample pixel) {
    // The source has a lightly textured ivory paper background. Compare in the
    // Core Image working color space so paper grain drops out while antialiased
    // edges of the green, rose, and amber mark remain soft.
    float paperDistance = distance(pixel.rgb, vec3(0.925, 0.89, 0.84));
    float alpha = smoothstep(0.09, 0.20, paperDistance);
    return vec4(pixel.rgb, pixel.a * alpha);
  }
  """)!
let maskedCI = chromaMask.apply(
  extent: CGRect(x: 0, y: 0, width: sourceCG.width, height: sourceCG.height),
  arguments: [CIImage(cgImage: sourceCG)])!
let maskedCG = CIContext().createCGImage(maskedCI, from: maskedCI.extent)!
// Tight source crop around the approved symbol, leaving enough room to keep the
// full mark visible while scaling it up inside square launcher canvases.
let markBounds = CGRect(x: 270, y: 55, width: 714, height: 1144)
let croppedMark = maskedCG.cropping(to: markBounds)!
let transparentMark = NSImage(
  cgImage: croppedMark, size: NSSize(width: markBounds.width, height: markBounds.height))
let ivory = NSColor(calibratedRed: 0.976, green: 0.965, blue: 0.929, alpha: 1)

func render(
  _ size: Int,
  background: NSColor? = nil,
  monochrome: Bool = false,
  foreground: Bool = false
) -> Data {
  let rect = NSRect(x: 0, y: 0, width: size, height: size)
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size,
    pixelsHigh: size,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
  )!
  NSGraphicsContext.saveGraphicsState()
  let context = NSGraphicsContext(bitmapImageRep: rep)!
  NSGraphicsContext.current = context
  NSColor.clear.setFill()
  rect.fill()
  if let background {
    background.setFill()
    rect.fill()
  }
  // Adaptive foregrounds have a separate opaque ivory background layer. Keeping the
  // source artwork transparent prevents its square paper texture from shrinking the mark.
  // Keep the tall symbol within Android launchers' central mask-safe region while
  // letting iOS and legacy Android icons use nearly the full canvas height.
  let inset = CGFloat(size) * (foreground ? 0.17 : 0.025)
  let artwork = transparentMark
  let innerRect = rect.insetBy(dx: inset, dy: inset)
  let aspect = artwork.size.width / artwork.size.height
  let drawHeight = innerRect.height
  let drawWidth = min(innerRect.width, drawHeight * aspect)
  let artworkRect = NSRect(
    x: (CGFloat(size) - drawWidth) / 2,
    y: (CGFloat(size) - drawHeight) / 2,
    width: drawWidth,
    height: drawHeight)
  if monochrome, let cg = artwork.cgImage(forProposedRect: nil, context: nil, hints: nil),
    let filter = CIFilter(name: "CIColorControls")
  {
    filter.setValue(CIImage(cgImage: cg), forKey: kCIInputImageKey)
    filter.setValue(0, forKey: kCIInputSaturationKey)
    filter.setValue(1.3, forKey: kCIInputContrastKey)
    let output = filter.outputImage!.cropped(
      to: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
    let monoCG = CIContext().createCGImage(output, from: output.extent)!
    let mark = NSImage(cgImage: monoCG, size: source.size)
    mark.draw(
      in: artworkRect, from: .zero, operation: .sourceOver, fraction: 1)
  } else {
    artwork.draw(
      in: artworkRect, from: .zero, operation: .sourceOver, fraction: 1)
  }
  NSGraphicsContext.restoreGraphicsState()
  return rep.representation(using: .png, properties: [:])!
}

func write(_ data: Data, _ path: String) throws {
  let url = root.appendingPathComponent(path)
  try FileManager.default.createDirectory(
    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  try data.write(to: url)
}

let ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset/"
let iosSizes: [(String, Int)] = [
  ("Icon-App-20x20@1x.png", 20), ("Icon-App-20x20@2x.png", 40), ("Icon-App-20x20@3x.png", 60),
  ("Icon-App-29x29@1x.png", 29), ("Icon-App-29x29@2x.png", 58), ("Icon-App-29x29@3x.png", 87),
  ("Icon-App-40x40@1x.png", 40), ("Icon-App-40x40@2x.png", 80), ("Icon-App-40x40@3x.png", 120),
  ("Icon-App-60x60@2x.png", 120), ("Icon-App-60x60@3x.png", 180),
  ("Icon-App-76x76@1x.png", 76), ("Icon-App-76x76@2x.png", 152),
  ("Icon-App-83.5x83.5@2x.png", 167), ("Icon-App-1024x1024@1x.png", 1024),
]
for (name, size) in iosSizes { try write(render(size, background: ivory), ios + name) }

let androidSizes = [
  ("mdpi", 48),
  ("hdpi", 72),
  ("xhdpi", 96),
  ("xxhdpi", 144),
  ("xxxhdpi", 192),
]
for (density, size) in androidSizes {
  let dir = "android/app/src/main/res/mipmap-\(density)/"
  try write(
    render(
      size * 2, background: ivory),
    dir + "ic_launcher.png")
}

try write(
  render(432, foreground: true),
  "android/app/src/main/res/drawable/ic_launcher_foreground.png")
try write(
  render(432, monochrome: true, foreground: true),
  "android/app/src/main/res/drawable/ic_launcher_monochrome.png")
print("Generated iOS and Android launcher images from \(sourceURL.path)")
