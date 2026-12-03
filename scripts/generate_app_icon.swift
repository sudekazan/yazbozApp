// Uygulama ikonunu (çetele, Çuha yeşili) iOS ve Android için üretir.
// Ek paket gerekmez; macOS'taki CoreGraphics ile çizer.
// Kullanım (repo kökünde): swift scripts/generate_app_icon.swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Renkler docs/plan.md "Çuha" paletinden: vurgu #1D6B48, zemin #F5F6F4.
let felt = CGColor(srgbRed: 0x1D / 255, green: 0x6B / 255, blue: 0x48 / 255, alpha: 1)
let chalk = CGColor(srgbRed: 0xF5 / 255, green: 0xF6 / 255, blue: 0xF4 / 255, alpha: 1)

enum Mode {
  case full  // iOS: tam kare, saydamlık yok (iOS köşeleri kendisi yuvarlar)
  case rounded  // Android 7 ve öncesi: yuvarlak köşeli kare
  case foreground  // Android 8+ uyarlanabilir ikonun ön katmanı (saydam zemin)
}

/// Çeteleyi 100x100 birimlik, yukarıdan aşağı koordinatta çizer.
func drawTally(_ c: CGContext) {
  c.setStrokeColor(chalk)
  c.setLineWidth(6.5)
  c.setLineCap(.round)
  for x in [35.0, 45, 55, 65] {
    c.move(to: CGPoint(x: x, y: 29))
    c.addLine(to: CGPoint(x: x, y: 71))
  }
  c.move(to: CGPoint(x: 26, y: 63))
  c.addLine(to: CGPoint(x: 74, y: 37))
  c.strokePath()
}

func scaled(_ c: CGContext, _ factor: CGFloat, _ draw: () -> Void) {
  c.saveGState()
  c.translateBy(x: 50, y: 50)
  c.scaleBy(x: factor, y: factor)
  c.translateBy(x: -50, y: -50)
  draw()
  c.restoreGState()
}

func render(_ px: Int, _ mode: Mode, to path: String) {
  let alpha: CGImageAlphaInfo = mode == .full ? .noneSkipLast : .premultipliedLast
  guard
    let c = CGContext(
      data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: alpha.rawValue)
  else { fatalError("Çizim alanı açılamadı: \(path)") }
  let side = CGFloat(px)
  c.translateBy(x: 0, y: side)
  c.scaleBy(x: side / 100, y: -side / 100)

  switch mode {
  case .full:
    c.setFillColor(felt)
    c.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
    drawTally(c)
  case .rounded:
    c.addPath(
      CGPath(
        roundedRect: CGRect(x: 4, y: 4, width: 92, height: 92),
        cornerWidth: 20, cornerHeight: 20, transform: nil))
    c.setFillColor(felt)
    c.fillPath()
    scaled(c, 0.92) { drawTally(c) }
  case .foreground:
    // 108 dp'lik katmanın görünen kısmı ortadaki 72 dp; çizim oraya sığar.
    scaled(c, 72.0 / 108.0) { drawTally(c) }
  }

  guard let image = c.makeImage(),
    let dest = CGImageDestinationCreateWithURL(
      URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)
  else { fatalError("PNG yazılamadı: \(path)") }
  CGImageDestinationAddImage(dest, image, nil)
  guard CGImageDestinationFinalize(dest) else { fatalError("PNG yazılamadı: \(path)") }
  print("\(px)x\(px)  \(path)")
}

// iOS: boyutlar Xcode'un Contents.json dosyasından okunur.
let iosDir = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
let contents = try JSONSerialization.jsonObject(
  with: Data(contentsOf: URL(fileURLWithPath: "\(iosDir)/Contents.json"))) as! [String: Any]
var written = Set<String>()
for entry in contents["images"] as! [[String: String]] {
  guard let file = entry["filename"], let size = entry["size"], let scale = entry["scale"],
    !written.contains(file)
  else { continue }
  let points = Double(size.split(separator: "x")[0])!
  let factor = Double(scale.dropLast())!
  render(Int((points * factor).rounded()), .full, to: "\(iosDir)/\(file)")
  written.insert(file)
}

// Android: mdpi tabanına göre katlar.
let densities: [(String, Double)] = [
  ("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4),
]
for (name, factor) in densities {
  let dir = "android/app/src/main/res/mipmap-\(name)"
  render(Int(48 * factor), .rounded, to: "\(dir)/ic_launcher.png")
  render(Int(108 * factor), .foreground, to: "\(dir)/ic_launcher_foreground.png")
}
