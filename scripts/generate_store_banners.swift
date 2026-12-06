// App Store "Header ve Arama Sonuçları" görsellerini üretir. Ek paket gerekmez.
// - Header (ürün sayfası başlığı): 3840x1646 PNG, ortada çetele.
// - Arama sonucu: 3840x2560 PNG (3:2), üç ekran görüntüsü yan yana.
// Ölçü ve güvenli alanlar Apple'ın "Creative assets specifications" sayfasından:
//   Header güvenli alanı 1646x661 (x 1097, y 493).
//   Arama güvenli alanı 2168x1030 (x 836, y 765).
// Arama görseli docs/store/ekran-goruntuleri/ içindeki hazır görsellerden kırpılır.
//
// Kullanım (repo kökünde): swift scripts/generate_store_banners.swift
import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Renkler docs/plan.md "Çuha" paletinden.
let felt = CGColor(srgbRed: 0x1D / 255, green: 0x6B / 255, blue: 0x48 / 255, alpha: 1)
let chalk = CGColor(srgbRed: 0xF5 / 255, green: 0xF6 / 255, blue: 0xF4 / 255, alpha: 1)
let faint = CGColor(srgbRed: 0xF5 / 255, green: 0xF6 / 255, blue: 0xF4 / 255, alpha: 0.08)

let outDir = URL(fileURLWithPath: "docs/store/gorseller")
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

/// Saydamlıksız (alfa yok) bir tuval açar; koordinat yukarıdan aşağı.
func canvas(_ w: Int, _ h: Int) -> CGContext {
  let c = CGContext(
    data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
  c.translateBy(x: 0, y: CGFloat(h))
  c.scaleBy(x: 1, y: -1)
  c.setFillColor(felt)
  c.fill(CGRect(x: 0, y: 0, width: w, height: h))
  return c
}

func save(_ c: CGContext, _ name: String) {
  let url = outDir.appendingPathComponent(name)
  let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, c.makeImage()!, nil)
  CGImageDestinationFinalize(dest)
  print("yazıldı: \(url.path) (\(c.width)x\(c.height))")
}

/// İkondaki çeteleyi (dört dik çizgi + çapraz) merkez ve yükseklikle çizer.
/// İkon betiğindeki 100 birimlik çizimle aynı oranlar.
func drawTally(_ c: CGContext, center: CGPoint, height: CGFloat, color: CGColor) {
  let u = height / 42  // çetele 42 birim yüksekliğinde
  func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
    CGPoint(x: center.x + (x - 50) * u, y: center.y + (y - 50) * u)
  }
  c.setStrokeColor(color)
  c.setLineWidth(6.5 * u)
  c.setLineCap(.round)
  for x: CGFloat in [35, 45, 55, 65] {
    c.move(to: p(x, 29))
    c.addLine(to: p(x, 71))
  }
  c.move(to: p(26, 63))
  c.addLine(to: p(74, 37))
  c.strokePath()
}

// MARK: Header 3840x1646

do {
  let w = 3840, h = 1646
  let c = canvas(w, h)
  // Arka plan: güvenli alanın dışına taşan soluk çetele dizisi.
  let step: CGFloat = 520
  var row = 0
  for y in stride(from: CGFloat(170), through: CGFloat(h) + 200, by: 430) {
    let shift: CGFloat = row % 2 == 0 ? 0 : step / 2
    for k in -4...4 {
      let x = CGFloat(w) / 2 + CGFloat(k) * step + shift
      let inSafe = abs(x - CGFloat(w) / 2) < 1000 && abs(y - (493 + 330)) < 420
      if !inSafe {
        drawTally(c, center: CGPoint(x: x, y: y), height: 230, color: faint)
      }
    }
    row += 1
  }
  // Odak: güvenli alanın ortasında büyük çetele (661 px yüksekliğe sığar).
  drawTally(c, center: CGPoint(x: 1097 + 823, y: 493 + 330), height: 520, color: chalk)
  save(c, "header-3840x1646.png")
}

// MARK: Arama sonucu 3840x2560

do {
  let w = 3840, h = 2560
  let c = canvas(w, h)
  let shots = ["01-skor-tablosu.png", "02-oyunlar.png", "04-oyun-sonu.png"]
  // Hazır ekran görüntüsünde telefon kartı: x 100...1220, y 580...2868 (zemin aynı yeşil).
  let crop = CGRect(x: 100, y: 580, width: 1120, height: 2288)
  let cardW: CGFloat = 800
  let gap: CGFloat = 80
  let scale = cardW / crop.width
  let totalW = 3 * cardW + 2 * gap
  let top: CGFloat = 640  // başlık çubuğu ve toplamlar güvenli alana (y 765...1795) düşer
  for (i, name) in shots.enumerated() {
    let url = URL(fileURLWithPath: "docs/store/ekran-goruntuleri/\(name)")
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
      let img = CGImageSourceCreateImageAtIndex(src, 0, nil),
      let part = img.cropping(to: crop)
    else {
      print("okunamadı: \(url.path)")
      exit(1)
    }
    let x = (CGFloat(w) - totalW) / 2 + CGFloat(i) * (cardW + gap)
    let rect = CGRect(x: x, y: top, width: cardW, height: crop.height * scale)
    // Tuval yukarıdan aşağı çevrildiği için görseli kendi içinde düzelterek çiz.
    c.saveGState()
    c.translateBy(x: rect.minX, y: rect.maxY)
    c.scaleBy(x: 1, y: -1)
    c.draw(part, in: CGRect(x: 0, y: 0, width: rect.width, height: rect.height))
    c.restoreGState()
  }
  save(c, "arama-3840x2560.png")
}
