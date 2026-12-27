// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// Raspberry Pi 500, with the keys of the American layout. No key has a sign on it.

import AppKit
import SceneKit
import simd

/// The feet of the keys, from the left and from the back edge of the plate, how wide and how deep, in millimetres. American layout: letters 19 mm apart, the usual widths,
/// and every row as long as 14.5 letters. Where the block and its rows lie was measured in a photo; a key can be up to about a millimetre off.
let pi500Keys: [(x: Double, y: Double, w: Double, d: Double)] = {
    let u = 19.0, between = 2.4, left = 6.4; var keys: [(x: Double, y: Double, w: Double, d: Double)] = []
    // low keys at the back, all alike
    for i in 0..<14 { keys.append((left + Double(i) * 257.2 / 13, 10.8, 15.9, 9.5)) }
    // four rows of letters, their widths in letters
    func ones(_ n: Int) -> [Double] { Array(repeating: 1, count: n) }
    for (i, widths) in [ones(13) + [1.5], [1.5] + ones(13), [1.75] + ones(11) + [1.75], [2.25] + ones(10) + [2.25]].enumerated() {
        var at = left; for w in widths { keys.append((at, 22.7 + 18.4 * Double(i), w * u - between, 16)); at += w * u } }
    // in front: four keys, the long one, two keys, and the arrows
    for i in 0..<4 { keys.append((left + 20 * Double(i), 96.3, 17.4, 18.9)) }
    keys.append((86.4, 96.3, 97.7, 18.9)); for x in [186.7, 206.7] { keys.append((x, 96.3, 17.4, 18.9)) }
    for x in [226.7, 245.1, 263.5] { keys.append((x, 106.0, 16, 9.2)) }; keys.append((245.1, 96.3, 16, 9.2))
    return keys
}()

let model = Board(size: (286, 122), thickness: 0, foot: 0, corner: 8, scale: 0.297, exposure: 0.70, large: View(height: 26, width: 120, middle: SIMD3(0, 2, 0)), small: View(height: 34, width: 96, middle: SIMD3(0, 2.5, 0)), under: (250, 116, 20), parts: {
    prepareKeyboard()
    // Seen from behind it is drawn as it stands: 21.9 high, the bottom 1.2 above the table. How much it leans is estimated from the pictures.
    makeCase(Case(lean: 5.5, back: 21.9, base: 1.2, inset: 24.3, rim: 7.0, seamAt: 3.6, edge: 1.6, lowCorner: 10, cut: (-98.4...99.4, 108, 15.7)))
    feet(100, 1.3)
    for k in pi500Keys { let x = W/2 - k.x - k.w / 2
        // the opening it moves in: one sees a thin dark gap round each key
        loft([outline((x - k.w/2 - 0.2)...(x + k.w/2 + 0.2), (-k.y - k.d - 0.2)...(-k.y + 0.2), 1.8, steps: 7).map { onTop($0.x, -$0.y, 0.02) }], gap, closeEnd: true)
        cap((x - k.w/2)...(x + k.w/2), k.y...(k.y + k.d), from: -0.4, to: 2.1, slope: 1.3, round: 0.45, corner: 1.6, hollow: 0.22) }
    // three small holes with the lights behind, all off, and the slot for a lock
    leaning { for x in [243.7, 252.0, 260.0] { let g = SCNCylinder(radius: 1.15, height: 0.04); g.radialSegmentCount = 32; add(g, at(W/2 - x, 0.02, D/2 - 6.2), dark) } }
    push(rounded(-3.6, 8.5, 7.2, 3.0, 0.5), .bottom, middle: W/2 + 113.4, face: wallFace + 0.02, depth: 0.5, up: shell.base, round: 0.01, dark)
})
