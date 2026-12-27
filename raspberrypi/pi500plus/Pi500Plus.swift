// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// Raspberry Pi 500+, with the keys of the American layout. No key has a sign on it.

import AppKit
import SceneKit
import simd

/// The colours under the keys from the left to the right, as seen from the front.
func rainbow(_ t: Double) -> SIMD3<Double> {
    let stops: [(Double, SIMD3<Double>)] = [(0, SIMD3(1, 0.10, 0.08)), (0.13, SIMD3(1, 0.42, 0.05)), (0.25, SIMD3(1, 0.86, 0.10)), (0.40, SIMD3(0.20, 0.95, 0.30)), (0.55, SIMD3(0.10, 0.88, 0.95)), (0.68, SIMD3(0.20, 0.45, 1)), (0.83, SIMD3(0.55, 0.28, 1)), (1, SIMD3(1, 0.20, 0.85))]
    let i = max(1, stops.firstIndex { $0.0 >= t } ?? stops.count - 1), a = stops[i - 1], b = stops[i]; return a.1 + (b.1 - a.1) * min(1, max(0, (t - a.0) / (b.0 - a.0)))
}
/// Clear switches with a light in them, one material for each quarter of a key.
let lights = (0..<64).map { i in let c = rainbow((Double(i) + 0.5) / 64); return material("light\(i)", c.x, c.y, c.z, rough: 0.25, glow: 2.2) }
let clear = material("clear", 0.80, 0.79, 0.74, rough: 0.2)
let pitch = 19.05

let model = Board(size: (312, 123.06), thickness: 0, foot: 0, corner: 8, scale: 0.272, exposure: 0.70, large: View(height: 26, width: 120, middle: SIMD3(0, 2.5, 0)), small: View(height: 34, width: 96, middle: SIMD3(0, 3, 0)), under: (286, 116, 16), parts: {
    prepareKeyboard()
    // Heights from the measured drawing of the front, sockets and recess from the back; how much it leans follows from its feet.
    makeCase(Case(lean: 7, back: 26.7, base: 1.9, inset: 18, rim: 6.4, seamAt: 4.1, edge: 1.3, lowCorner: 14, cut: (-98.4...99.4, 108, 15.7)))
    feet(110, 2.0)
    let rows: [[Double]] = [[Double](repeating: 1, count: 16), [Double](repeating: 1, count: 13) + [2, 1], [1.5] + [Double](repeating: 1, count: 12) + [1.5, 1], [1.75] + [Double](repeating: 1, count: 11) + [2.25, 1], [2.25] + [Double](repeating: 1, count: 10) + [1.75, 1, 1], [1.25, 1.25, 1.25, 6.25, 1, 1, 1, 1, 1, 1]]
    for (j, row) in rows.enumerated() {
        var u = 0.0; let z = 61.53 + (Double(j) - 2.5) * pitch
        for w in row {
            let a = W/2 - 8 * pitch + u * pitch, b = a + w * pitch, m = (a + b) / 2, x = W/2 - m; u += w        // a, b: from the left as seen from the front; x: from the middle as seen from behind
            cap((x - w * pitch / 2 + 1.2)...(x + w * pitch / 2 - 1.2), (z - 8.33)...(z + 8.33), from: 5.4, to: 10.1, slope: 1.1, round: 0.55, corner: 1.7, hollow: w < 3 ? 0.9 / max(1, w * 0.8) : 0)
            let light = lights[min(63, max(0, Int((m - W/2 + 8 * pitch) / (16 * pitch) * 64)))]
            leaning { let y = D - z
                func box(_ half: Double, _ from: Double, _ to: Double, _ k: UInt32, _ round: Double) { part((x + W/2 - half)...(x + W/2 + half), (y - half)...(y + half), to - from, k, round: round, up: from) }
                box(7.4, 0, 0.9, clear, 0.3); box(6.6, 0.8, 2.9, light, 0.4); box(6.75, 2.8, 3.2, clear, 0.2); box(5.0, 3.2, 4.7, light, 0.4); box(2.6, 4.6, 6.2, clear, 0.3)
                if w > 3 { for s in [-1.0, 1.0] { part((x + W/2 + s * 50 - 1.6)...(x + W/2 + s * 50 + 1.6), (y - 2)...(y + 2), 6.0, caseWhite, round: 0.4) } }        // the holders of the long key
            }
        }
    }
})
