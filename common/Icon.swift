// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// All sizes of an icon from the two pictures that render_board.py writes.

import AppKit

private let space = CGColorSpace(name: CGColorSpace.sRGB)!

/// Light, not sRGB's numbers, times how much is covered: only that can be added up.
private func light(_ path: String) -> [SIMD4<Float>] {
    guard let image = NSBitmapImageRep(data: try! Data(contentsOf: URL(filePath: path)))?.cgImage, image.width == 1024, image.height == 1024 else { fatalError("\(path) isn't a picture of 1024 pixels") }
    var bytes = [UInt8](repeating: 0, count: 1024 * 1024 * 4)
    let context = CGContext(data: &bytes, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 4096, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setBlendMode(.copy); context.draw(image, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
    func linear(_ v: Float) -> Float { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
    return (0..<1024 * 1024).map { i in
        let a = Float(bytes[i * 4 + 3]) / 255; guard a > 0 else { return .zero }
        func part(_ k: Int) -> Float { linear(min(1, Float(bytes[i * 4 + k]) / 255 / a)) * a }
        return SIMD4(part(0), part(1), part(2), a)
    }
}

private func write(_ all: [SIMD4<Float>], side: Int, to path: URL) {
    let n = 1024 / side; var bytes = [UInt8](repeating: 0, count: side * side * 4)
    func coded(_ v: Float) -> Float { v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055 }
    for y in 0..<side { for x in 0..<side {
        var sum = SIMD4<Float>.zero; for j in 0..<n { for i in 0..<n { sum += all[(y * n + j) * 1024 + x * n + i] } }; sum /= Float(n * n)
        guard sum.w > 0 else { continue }
        for k in 0..<3 { bytes[(y * side + x) * 4 + k] = UInt8((coded(min(1, sum[k] / sum.w)) * 255).rounded()) }; bytes[(y * side + x) * 4 + 3] = UInt8((min(1, sum.w) * 255).rounded())
    } }
    let provider = CGDataProvider(data: Data(bytes) as CFData)!
    let image = CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    try! NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: path)
}

/// `small`, seen from higher up, is for 16 and 32 points.
func icon(large: String, small: String, folder: String) throws {
    let folder = URL(filePath: folder), front = light(large), above = light(small)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for points in [16, 32, 128, 256, 512] { for scale in [1, 2] { write(points <= 32 ? above : front, side: points * scale, to: folder.appending(path: "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png")) } }
}
