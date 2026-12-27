// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// Raspberry Pi Compute Module 5, a long edge in front. The one without storage looks the same from above: its chip would be on the underside.

import AppKit
import SceneKit
import simd

let model = Board(size: (55, 40), thickness: 1.2, foot: 1.3, corner: 3.5, holes: [(3.5, 3.5), (51.5, 3.5), (3.5, 36.5), (51.5, 36.5)], scale: 1.6, ringMetal: 0.08, behind: 0.42, close: 1,
    large: View(height: 30, width: 120, middle: SIMD3(0, 3, 0)), small: View(height: 48, width: 101, middle: SIMD3(0, 2, 0)), parts: cm5Parts, print: cm5Print)

/// Milky yellow resin round the holes. Its material is made only for a board that has it, so the others keep their list.
let resin = material("resin", 0.86, 0.68, 0.24, rough: 0.30)

func cm5Parts() {
    sheet()
    for (x, y) in holes { for (inner, outer, low, high) in [(1.30, 2.83, T - 0.05, T + 0.09), (1.30, 1.40, 0.05, T)] {        // a raised ring, and the wall of the hole
        let g = SCNTube(innerRadius: inner, outerRadius: outer, height: high - low); g.radialSegmentCount = 96; add(g, at(x - W/2, foot + (low + high) / 2, y - D/2), resin) } }
    // Every place below was measured in pictures of a real one, to about 0.2 mm; the heights are estimated from the pictures at an angle, so that all together is 4.6 mm.
    // Below: the two connectors that it stands on
    for y in [3.0, 37.0] { part(14.1...35.6, (y - 1.7)...(y + 1.7), foot, plastic, round: 0.1, up: -T - foot) }

    // Radio on a board of its own, with a metal cover; memory, processor, RP1, network
    part(8.15...19.35, 4.95...18.75, 0.75, board, round: 0.04); part(8.3...18.8, 5.1...18.15, 1.35, can, round: 0.14, up: 0.7)
    for i in 0..<11 { let y = 6.0 + Double(i) * 1.15; drop(8.15, y, 0.35, 0.55, 0.45, tin); drop(19.35, y, 0.35, 0.55, 0.45, tin) }
    part(24.85...39.35, 3.65...13.5, 0.95, chip, round: 0.08); dot(38.35, 4.55, 0.95, 0.75, coil)
    processor(32.0, 23.0)
    part(42.35...54.3, 12.15...24.3, 1.1, chip, round: 0.1); dot(43.1, 13.0, 1.1, 0.4, coil)
    part(47.4...54.0, 26.15...32.75, 0.85, chip, round: 0.08); dot(48.0, 32.1, 0.85, 0.35, coil)
    for i in 0..<14 { let u = 0.55 + Double(i) * 0.4235; for (x, y, w, h) in [(47.4 + u, 26.0, 0.2, 0.42), (47.4 + u, 32.9, 0.2, 0.42), (47.25, 26.15 + u, 0.42, 0.2), (54.15, 26.15 + u, 0.42, 0.2)] { part((x - w/2)...(x + w/2), (y - h/2)...(y + h/2), 0.16, tin, round: 0.03, segments: 1) } }
    // between processor and RP1
    small(41.4, 15.05, 1.0, 0.75, 0.5, resistor, along: false, end: 0.1); for i in 0..<17 { small(41.35, 16.35 + Double(i) * 0.6, 0.75, 0.36, 0.3, body, along: true, end: 0.3) }

    // Power: its chip and everything around it
    part(7.15...13.1, 27.6...33.65, 0.9, chip, round: 0.08); dot(7.85, 28.3, 0.9, 0.4, coil)
    for x in [5.45, 7.95, 12.1, 14.65] { small(x, 23.9, 2.65, 1.98, 1.45, coil, along: false, end: 0.17) }
    small(10.05, 23.9, 2.0, 0.95, 0.95, body, along: false); small(4.55, 26.3, 2.1, 1.0, 0.95, body, along: true); small(15.7, 26.3, 2.1, 1.0, 0.95, body, along: true)
    for x in [7.0, 9.1, 11.05, 13.05] { small(x, 26.7, 1.2, 0.62, 0.55, body, along: true); for e in [-0.33, 0.33] { drop(x + e, 25.95, 0.4, 0.4, 0.12, tin) } }
    for (x, y) in [(4.25, 28.6), (4.3, 31.9), (15.85, 28.6), (15.85, 31.9)] { small(x, y, 2.0, 1.32, 0.95, resistor, along: true, end: 0.08) }
    for (x, y) in [(3.95, 29.8), (3.95, 30.7), (16.05, 29.8), (16.05, 30.7), (3.0, 33.0), (5.3, 33.15), (8.05, 34.4), (9.95, 34.4), (11.95, 34.4)] { small(x, y, 1.2, 0.62, 0.55, body, along: true) }
    for (x, y) in [(6.2, 29.3), (6.2, 31.0), (13.95, 29.3), (13.95, 31.0), (13.95, 34.2), (15.25, 33.6), (8.55, 36.6), (9.35, 36.6), (12.0, 36.6)] { small(x, y, 1.22, 0.6, 0.55, body, along: false) }
    for x in [7.25, 10.7, 13.35] { small(x, 36.5, 2.0, 1.3, 0.95, resistor, along: false, end: 0.08) }

    // The small socket for an aerial: a white foot with three metal feet and a gilded ring
    part(1.55...3.95, 7.65...10.1, 0.35, whitePlastic, round: 0.06); for (x, y, w, d) in [(2.75, 7.35, 2.1, 0.75), (2.75, 10.4, 2.1, 0.75), (0.95, 8.85, 0.9, 0.7)] { part((x - w/2)...(x + w/2), (y - d/2)...(y + d/2), 0.22, tin, round: 0.08) }
    do {
        let ring = NSBezierPath(ovalIn: NSRect(x: -1, y: -1, width: 2, height: 2)); ring.windingRule = .evenOdd; ring.append(NSBezierPath(ovalIn: NSRect(x: -0.78, y: -0.78, width: 1.56, height: 1.56))); ring.flatness = 0.005
        let g = SCNShape(path: ring, extrusionDepth: 0.95); g.chamferRadius = 0.07; var t = simd_float4x4(simd_quatf(angle: -.pi/2, axis: SIMD3(1, 0, 0))); t.columns.3 = SIMD4(Float(2.75 - W/2), Float(top + 0.75), Float(8.85 - D/2), 1); add(g, t, gold)
        let pin = SCNCylinder(radius: 0.17, height: 0.7); pin.radialSegmentCount = 24; add(pin, at(2.75 - W/2, top + 0.65, 8.85 - D/2), gold); let foot = SCNCylinder(radius: 0.8, height: 0.05); foot.radialSegmentCount = 40; add(foot, at(2.75 - W/2, top + 0.375, 8.85 - D/2), whitePlastic)
    }
    // beside it: a tiny chip on a corner with its feet, and pads
    part(5.95...6.85, 7.85...8.75, 0.45, chip, round: 0.04, turned: .pi/4); for (x, y) in [(5.6, 7.15), (7.3, 7.2), (7.35, 8.85), (5.45, 8.75), (4.75, 8.35)] { drop(x, y, 0.42, 0.42, 0.14, tin) }
    for x in [7.45, 11.95] { part((x - 0.55)...(x + 0.55), 0.7...2.2, 0.28, tin, round: 0.1) }; for x in [8.7, 9.75, 10.75] { small(x, 4.0, 1.1, 0.5, 0.4, body, along: false, end: 0.3) }

    // The smallest: their groups are measured, the single part is estimated
    for (x, y, along) in [(12.8, 19.35, true), (11.1, 19.35, true), (20.0, 12.3, false), (20.75, 11.85, false), (20.0, 13.5, false), (20.65, 14.0, false), (21.6, 14.7, true), (22.15, 15.45, true), (22.15, 16.1, true), (22.15, 16.7, true), (7.55, 16.2, false), (21.5, 29.8, true), (19.9, 32.0, true), (24.85, 32.55, true), (47.9, 33.9, true), (51.75, 10.35, true), (53.5, 9.5, true), (53.5, 10.3, true), (53.5, 11.1, true), (45.3, 36.0, true), (45.3, 36.7, true), (45.3, 37.4, true)] { small(x, y, 0.72, 0.38, 0.27, resistor, along: along, end: 0.28) }
    for (x, y) in [(22.0, 18.9), (22.5, 19.4)] { small(x, y, 0.75, 0.4, 0.36, body, along: true, end: 0.32, turned: .pi/4) }
    small(14.4, 19.35, 1.15, 0.65, 0.55, resistor, along: true, end: 0.12); small(16.4, 19.4, 2.0, 1.0, 0.95, body, along: true)
    // the table at the upper right: pads, two of them with a part, as on the one with storage
    for (i, y) in [4.95, 6.35, 7.85, 9.35, 10.85].enumerated() { for (x, used) in [(43.05, i == 3), (45.0, i == 2)] { if used { small(x, y, 1.1, 0.55, 0.35, resistor, along: true, end: 0.25) } else { for e in [-0.42, 0.42] { drop(x + e, y, 0.42, 0.5, 0.1, tin) } } } }
}

/// Bundles of lines, drawn for the look.
func cm5Print(_ p: Printer) {
    // where the aerial is there is no copper
    p.shape(.bare, [(3.1, 12.6), (7.4, 9.6), (7.4, 18.2), (3.1, 16.4)])
    for q in [[(6.9, 20.3), (15.2, 20.3), (15.2, 22.3), (6.9, 22.3)], [(1.6, 21.6), (4.6, 21.6), (6.2, 22.4), (3.2, 22.4), (3.2, 26.0), (1.6, 26.0)], [(17.4, 19.6), (21.6, 23.8), (21.6, 27.8), (17.4, 27.8)], [(20.4, 3.2), (23.6, 3.2), (23.6, 9.6), (21.6, 9.6), (20.4, 8.4)], [(41.8, 26.6), (46.4, 26.6), (46.4, 32.4), (43.6, 32.4), (41.8, 30.6)], [(45.8, 33.6), (48.4, 33.6), (48.4, 37.4), (46.6, 37.4)]] { p.shape(.pour, q) }
    p.pen(.trace, 0.12)
    for i in 0..<9 { let e = Double(i) * 0.28; p.line([(24.0 - e * 0.5, 3.0 + e * 0.3), (22.9 - e, 4.4 + e * 0.2), (22.9 - e, 12.3 + e * 0.3), (24.4 - e, 14.2 + e * 0.15)]) }       // round the memory, down to the processor
    p.lines(24, [(26.0, 13.5), (26.0, 14.0), (26.4, 14.6)], 0.5, 0); p.lines(9, [(19.6, 8.0), (21.2, 9.6), (21.2, 11.2)], 0.22, -0.3); p.lines(7, [(19.6, 14.6), (20.8, 15.8), (23.2, 15.8)], 0, 0.36)
    p.lines(11, [(23.3, 19.2), (21.4, 19.2), (18.2, 22.4), (18.2, 25.0)], -0.04, 0.36); p.lines(9, [(23.3, 24.6), (21.0, 24.6), (17.6, 28.0), (17.6, 35.4)], 0.22, 0.32)
    p.lines(26, [(24.4, 31.8), (24.4, 33.0), (21.6, 35.8), (21.6, 39.3)], 0.4, 0); p.lines(20, [(36.8, 31.8), (36.8, 33.6), (34.2, 36.2), (34.2, 39.3)], 0.22, 0.1)       // down to the connector in front
    p.lines(13, [(40.7, 16.6), (42.3, 16.6)], 0, 0.55); p.lines(14, [(43.0, 24.4), (43.0, 26.4), (41.4, 28.0), (41.4, 31.4), (37.6, 35.2), (37.6, 39.3)], 0.24, 0.05); p.lines(9, [(49.0, 24.4), (49.0, 26.0)], 0.5, 0)
    p.lines(12, [(47.0, 28.0), (45.4, 28.0), (43.8, 29.6)], 0, 0.3); p.lines(9, [(20.6, 1.0), (47.6, 1.0)], 0, 0.17); p.lines(4, [(49.0, 8.4), (49.0, 11.6)], 0.4, 0); p.lines(4, [(1.0, 20.0), (1.0, 32.8)], 0.2, 0); p.lines(4, [(7.0, 38.7), (47.6, 38.7)], 0, 0.18)
    for _ in 0..<230 { p.hole(1.5 + p.random() * 52, 1.2 + p.random() * 37.6) }
    for i in 0..<16 { p.hole(0.55, 7.0 + Double(i) * 0.75) }; for i in 0..<14 { p.hole(1.0 + Double(i) * 0.42, 17.5 + Double(i) * 0.22); p.hole(1.2 + Double(i) * 0.42, 13.4 - Double(i) * 0.28) }; for i in 0..<38 { p.hole(8.6 + Double(i) * 0.95, 39.5); p.hole(8.6 + Double(i) * 0.95, 0.5) }
    for i in 0..<5 { for j in 0..<4 { p.hole(17.6 + Double(i) * 0.5, 20.9 + Double(j) * 0.5) } }
    // three marks for the machine that sets the parts: copper in a dark ring
    for (x, y) in [(9.75, 1.55), (51.75, 8.15), (19.3, 26.3)] { let c = p.c; c.setFillColor(p.colour(.hole)); c.fillEllipse(in: CGRect(x: x - 1.25, y: y - 1.25, width: 2.5, height: 2.5)); c.setFillColor(p.colour(.copper)); c.fillEllipse(in: CGRect(x: x - 0.68, y: y - 0.68, width: 1.36, height: 1.36)) }
    p.pen(.white, 0.15)
    for (x, y, w, h) in [(24.4, 2.75, 15.4, 11.2), (23.0, 14.0, 18.0, 18.0), (42.0, 11.8, 12.6, 12.8), (39.8, 2.75, 9.6, 9.05)] { p.outline(x, y, w, h) }
    p.lines(1, [(44.0, 2.75), (44.0, 11.8)], 0, 0); p.lines(1, [(39.8, 3.95), (49.4, 3.95)], 0, 0)
}
