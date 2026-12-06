#!/usr/bin/env swift
import AppKit
import CoreImage
import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let sourceURL = root.appendingPathComponent("assets/branding/scentory-logo-original.png")
let source = NSImage(contentsOf: sourceURL)!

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
  let inset = CGFloat(size) * (foreground ? 0.20 : 0.06)
  if monochrome, let cg = source.cgImage(forProposedRect: nil, context: nil, hints: nil),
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
      in: rect.insetBy(dx: inset, dy: inset), from: .zero, operation: .sourceOver, fraction: 1)
  } else {
    source.draw(
      in: rect.insetBy(dx: inset, dy: inset), from: .zero, operation: .sourceOver, fraction: 1)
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
for (name, size) in iosSizes { try write(render(size, background: .white), ios + name) }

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
      size * 2, background: NSColor(calibratedRed: 0.976, green: 0.965, blue: 0.929, alpha: 1)),
    dir + "ic_launcher.png")
}

try write(
  render(432, foreground: true), "android/app/src/main/res/drawable/ic_launcher_foreground.png")
try write(
  render(432, monochrome: true, foreground: true),
  "android/app/src/main/res/drawable/ic_launcher_monochrome.png")
print("Generated iOS and Android launcher images from \(sourceURL.path)")
