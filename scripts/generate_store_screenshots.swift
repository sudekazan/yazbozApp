// App Store ekran görüntülerini (6,9" iPhone, 1320x2868) üretir.
// Ham ekran görüntüsünün üst durum çubuğunu kırpar, Çuha yeşili zemine
// yuvarlak köşeli yerleştirir ve üstüne başlık yazar. Ek paket gerekmez.
// Başlıklar docs/store/app-store-tr.md'deki mağaza metninden alındı.
//
// Kullanım (repo kökünde):
//   swift scripts/generate_store_screenshots.swift <ham_klasör> <çıktı_klasörü>
// Ham klasörde 1.png ... 8.png (828x1792, iPhone'dan alınmış) beklenir.
import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 3 else {
  print("Kullanım: swift scripts/generate_store_screenshots.swift <ham_klasör> <çıktı_klasörü>")
  exit(1)
}
let inputDir = URL(fileURLWithPath: args[1])
let outputDir = URL(fileURLWithPath: args[2])
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

// Renkler docs/plan.md "Çuha" paletinden.
let felt = NSColor(srgbRed: 0x1D / 255, green: 0x6B / 255, blue: 0x48 / 255, alpha: 1)
let chalk = NSColor(srgbRed: 0xF5 / 255, green: 0xF6 / 255, blue: 0xF4 / 255, alpha: 1)

let canvasW = 1320
let canvasH = 2868
let statusBarPx = 96  // 828x1792 ekranda durum çubuğu (48 pt @2x)
let shotW: CGFloat = 1080
let shotTop: CGFloat = 600  // ekran görüntüsünün üst kenarı (yukarıdan)
let corner: CGFloat = 56

struct Slide {
  let file: String
  let output: String
  let title: String
  let subtitle: String
}

let slides = [
  Slide(
    file: "4.png", output: "01-skor-tablosu.png",
    title: "Puanları kâğıt\nkalemsiz tut",
    subtitle: "Toplamları Yazboz hesaplasın"),
  Slide(
    file: "7.png", output: "02-oyunlar.png",
    title: "Okey, 101, Batak,\nPişti, Tavla",
    subtitle: "Kuralı olmayan oyunlar için Serbest"),
  Slide(
    file: "2.png", output: "03-kurulum.png",
    title: "Masanın\nkurallarıyla oyna",
    subtitle: "Tekli ya da eşli, sıradaki dağıtıcı belli"),
  Slide(
    file: "5.png", output: "04-oyun-sonu.png",
    title: "Tek dokunuşla\nrövanş",
    subtitle: "Skor tablosunu arkadaşlarına gönder"),
  Slide(
    file: "8.png", output: "05-ana-sayfa.png",
    title: "Hesap yok,\nreklam yok",
    subtitle: "İnternet gerekmez, oyunlar telefonunda kalır"),
  Slide(
    file: "1.png", output: "06-serbest.png",
    title: "İstediğin oyun için\nSerbest tablo",
    subtitle: "En yüksek ya da en düşük toplam kazanır"),
]

func loadImage(_ url: URL) -> CGImage {
  guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
    let img = CGImageSourceCreateImageAtIndex(src, 0, nil)
  else {
    print("Okunamadı: \(url.path)")
    exit(1)
  }
  return img
}

func drawText(_ text: String, font: NSFont, color: NSColor, top: CGFloat, lineHeight: CGFloat)
  -> CGFloat
{
  let para = NSMutableParagraphStyle()
  para.alignment = .center
  para.minimumLineHeight = lineHeight
  para.maximumLineHeight = lineHeight
  let attrs: [NSAttributedString.Key: Any] = [
    .font: font, .foregroundColor: color, .paragraphStyle: para,
  ]
  let str = NSAttributedString(string: text, attributes: attrs)
  let maxW = CGFloat(canvasW) - 160
  let bounds = str.boundingRect(
    with: NSSize(width: maxW, height: 1000), options: [.usesLineFragmentOrigin])
  let h = ceil(bounds.height)
  // Bağlam yukarıdan aşağı çevrildiği için (flipped) top doğrudan kullanılır.
  str.draw(
    with: NSRect(x: 80, y: top, width: maxW, height: h), options: [.usesLineFragmentOrigin])
  return h
}

for slide in slides {
  let raw = loadImage(inputDir.appendingPathComponent(slide.file))
  guard
    let cropped = raw.cropping(
      to: CGRect(x: 0, y: statusBarPx, width: raw.width, height: raw.height - statusBarPx))
  else { exit(1) }

  let space = CGColorSpace(name: CGColorSpace.sRGB)!
  // Saydamlık kanalı yok: App Store alfa kanalı olan görseli reddedebilir.
  let ctx = CGContext(
    data: nil, width: canvasW, height: canvasH, bitsPerComponent: 8, bytesPerRow: 0,
    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
  ctx.interpolationQuality = .high

  // Yukarıdan aşağı koordinat.
  ctx.translateBy(x: 0, y: CGFloat(canvasH))
  ctx.scaleBy(x: 1, y: -1)

  ctx.setFillColor(felt.cgColor)
  ctx.fill(CGRect(x: 0, y: 0, width: canvasW, height: canvasH))

  // Başlık ve alt başlık
  let gc = NSGraphicsContext(cgContext: ctx, flipped: true)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = gc
  let titleH = drawText(
    slide.title, font: .systemFont(ofSize: 96, weight: .semibold), color: chalk, top: 150,
    lineHeight: 112)
  _ = drawText(
    slide.subtitle, font: .systemFont(ofSize: 48, weight: .regular),
    color: chalk.withAlphaComponent(0.85), top: 150 + titleH + 28, lineHeight: 60)
  NSGraphicsContext.restoreGraphicsState()

  // Ekran görüntüsü: ortada, yuvarlak köşeli, tamamı görünür.
  let scale = shotW / CGFloat(cropped.width)
  let shotH = CGFloat(cropped.height) * scale
  let rect = CGRect(x: (CGFloat(canvasW) - shotW) / 2, y: shotTop, width: shotW, height: shotH)
  ctx.saveGState()
  ctx.addPath(CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil))
  ctx.clip()
  // CGContext.draw görüntüyü ters çizer; yerel olarak geri çevir.
  ctx.translateBy(x: rect.minX, y: rect.maxY)
  ctx.scaleBy(x: 1, y: -1)
  ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: rect.width, height: rect.height))
  ctx.restoreGState()

  let out = outputDir.appendingPathComponent(slide.output)
  let dest = CGImageDestinationCreateWithURL(out as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
  CGImageDestinationFinalize(dest)
  print("Yazıldı: \(out.path)  (ekran alt kenarı: \(Int(rect.maxY)) / \(canvasH))")
}
