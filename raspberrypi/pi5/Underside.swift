// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// The underside of the Raspberry Pi 5. All places are from the left and from the upper edge as one sees it from below, the header at the top and USB on the left.
// Measured in one photo of a real board, to about 0.2 mm; heights are estimated, and so are the single parts of the fields of the smallest ones.

import AppKit
import SceneKit
import simd

// MARK: Places that both the parts and the print need

/// Pins that end in a round solder joint: the header, USB, the network socket, power over the network.
private let joints: [(Double, Double)] = {
    var a = isolated
    for i in 0..<20 { let x = 28.37 + Double(i) * 2.54; a += [(x, 2.23), (x, 4.77)] }
    for y in [5.7, 8.2, 10.2, 12.7] { a += [(10.05, y), (12.7, y)] }
    a += [(8.7, 23.6), (10.15, 23.1), (11.9, 23.6), (13.35, 23.1), (10.15, 25.1), (13.35, 25.1), (8.7, 26.1), (11.9, 26.1), (10.15, 27.1)]
    a += [(13.35, 27.1), (8.7, 28.1), (11.9, 28.1), (10.2, 29.1), (13.4, 29.1), (8.7, 30.6), (11.9, 30.6), (10.2, 31.1), (13.4, 31.1)]
    for y in [39.15, 41.7, 49.9, 52.35] { a.append((3.85, y)) }; for i in 0..<5 { let y = Double(i) * 2.525; a += [(14.15, 40.1 + y), (16.65, 41.35 + y)] }
    return a
}()
/// Those round which the copper keeps its distance.
private let isolated: [(Double, Double)] = [(11.65, 40.1), (10.4, 42.65), (10.4, 48.95), (11.65, 51.5), (22.33, 45.53), (24.87, 45.53), (22.33, 48.07), (24.87, 48.07)]
/// Legs of the sockets' shells in long holes: the middle, how long and how wide.
private let legsOfShells: [(x: Double, y: Double, w: Double, d: Double)] = {
    var a: [(x: Double, y: Double, w: Double, d: Double)] = [(10.85, 37.95, 2.4, 1.6), (10.95, 53.6, 2.4, 1.6)]
    for y in [2.7, 15.65] { a += [(7.55, y, 3.3, 1.75), (13.1, y, 3.3, 1.75)] }; for y in [20.6, 33.65] { a += [(6.7, y, 3.3, 1.75), (12.35, y, 3.3, 1.75)] }
    for x in [42.6, 48.8, 56.0, 62.15] { a += [(x, 50.0, 1.25, 1.85), (x, 54.7, 1.25, 1.85)] }; for x in [69.35, 78.0] { a += [(x, 50.5, 1.25, 2.4), (x, 54.6, 1.25, 2.1)] }
    return a
}()
/// Round points to test the board at, with a dome of solder: the middle and how wide.
private let points: [(Double, Double, Double)] = {
    let usual: [(Double, Double)] = [(4.65, 3.2), (5.05, 5.75), (5.1, 12.65), (4.6, 15.15), (11.4, 6.75), (8.1, 8.2), (8.1, 10.25), (14.6, 8.2), (14.6, 10.25), (10.75, 14.5), (10.05, 18.15), (4.1, 18.15), (18.5, 5.2), (20.0, 11.15), (18.5, 14.65), (19.0, 18.15), (25.5, 15.2),
    (3.15, 32.15), (3.7, 44.05), (3.7, 47.5), (19.0, 38.1), (23.95, 39.1), (27.5, 39.1), (22.5, 28.7), (29.5, 51.1), (35.0, 50.6), (37.45, 50.65), (40.0, 49.55), (39.95, 45.05), (41.95, 43.6), (38.9, 42.1), (43.0, 40.5), (39.95, 39.6), (44.25, 38.85), (31.95, 26.1), (33.45, 23.6), (30.4, 15.4), (32.95, 13.65),
    (41.4, 14.65), (39.9, 16.6), (39.9, 19.15), (42.4, 11.6), (42.4, 21.15), (43.9, 23.15), (65.4, 8.1), (62.9, 15.6), (62.35, 21.1), (62.4, 24.1), (67.95, 25.55), (63.65, 27.4), (68.5, 34.35), (79.5, 36.1), (81.95, 37.15), (68.4, 45.4), (68.2, 48.4), (63.8, 48.6), (65.2, 52.0), (67.8, 52.7), (59.9, 54.3), (46.45, 54.1),
    (51.15, 50.45), (53.6, 50.4), (78.1, 44.8), (76.3, 49.3), (79.85, 49.1), (71.3, 54.1), (73.7, 54.1), (76.2, 54.1)]
    let others: [(Double, Double, Double)] = [(44.4, 45.1, 2.0), (46.9, 45.1, 2.0), (24.55, 28.0, 1.1), (27.1, 49.1, 1.1), (60.4, 37.65, 1.1)]
    return usual.map { ($0.0, $0.1, 1.5) } + others
}()
/// Marks for the machine that sets the parts: solder in a dark ring.
private let marks = [(20.0, 7.65), (4.2, 36.05), (68.9, 28.4)]
/// Rows of contacts for a socket that is not there, each with two large pads.
private let bare: [(x: ClosedRange<Double>, y: ClosedRange<Double>)] = [(0.65...3.6, 4.2...6.9), (0.65...3.6, 11.5...14.2), (27.4...30.2, 52.55...55.3), (34.7...37.5, 52.55...55.3)]
private let contactsOfHDMI: [(Double, Double)] = {
    var a: [(Double, Double)] = []; for x in [43.7, 57.1] { for i in 0..<4 { a.append((x + 0.8 + Double(i) * 0.8, 50.55)) }; for i in 0..<5 { a.append((x + 0.4 + Double(i) * 0.8, 51.35)) } }; return a
}()

// MARK: Parts

func pi5Underside() { underside {
    sheetBelow()
    // a cone of solder round the end of each pin
    for (x, y) in joints { drop(x, y, 1.46, 1.46, 0.5, tin); drop(x, y, 0.62, 0.62, 0.72, pinMetal) }
    for l in legsOfShells { let near = l.y > 54 ? 0.22 : 0.42; drop(l.x, l.y, l.w - 0.5, l.d - 0.5, near, tin); part((l.x - l.w * 0.26)...(l.x + l.w * 0.26), (l.y - l.d * 0.26)...(l.y + l.d * 0.26), near + 0.12, steel, round: 0.12, segments: 2) }
    for (x, y, w) in points { drop(x, y, w, w, y > 53.5 ? 0.24 : w * 0.24, tin) }
    for (x, y) in marks { dot(x, y, 0.012, 2.8, brown); drop(x, y, 1.5, 1.5, 0.34, tin) }
    for b in bare { part(b.x, b.y, 0.07, tin, round: 0.03) }
    for i in 0..<8 { let y = 7.45 + Double(i) * 0.5; part(3.5...4.6, (y - 0.13)...(y + 0.13), 0.06, tin, round: 0.02, segments: 1); let x = 30.7 + Double(i) * 0.5; part((x - 0.13)...(x + 0.13), 51.4...52.6, 0.06, tin, round: 0.02, segments: 1) }
    // the pegs of the network socket, their ends with four flats
    for y in [40.1, 51.4] { let g = SCNCylinder(radius: 1.62, height: 0.5); g.radialSegmentCount = 48; add(g, at(7.9 - W/2, top + 0.2, y - D/2), dark); for a in [0.0, .pi/2] { part(6.45...9.35, (y - 0.42)...(y + 0.42), 0.5, plastic, round: 0.12, turned: a) }; part(7.05...8.75, (y - 0.85)...(y + 0.85), 0.52, plastic, round: 0.2, turned: .pi/4) }
    for x in [70.8, 76.6] { drop(x, 51.0, 0.68, 0.68, 0.18, dark) }
    // springs that touch a metal case
    for (x, y, along) in [(17.5, 2.6, true), (6.65, 46.95, false)] {
        func box(_ a: ClosedRange<Double>, _ b: ClosedRange<Double>, _ h: Double, up: Double, _ m: UInt32) { along ? part((x + a.lowerBound)...(x + a.upperBound), (y + b.lowerBound)...(y + b.upperBound), h, m, round: 0.06, up: up) : part((x + b.lowerBound)...(x + b.upperBound), (y + a.lowerBound)...(y + a.upperBound), h, m, round: 0.06, up: up) }
        box(-1.85...1.85, -1.05...1.05, 0.12, up: 0, tin); box(-1.7...1.7, -0.85...0.85, 0.14, up: 0.12, steel); for s in [-1.0, 1.0] { box((s * 1.6 - 0.1)...(s * 1.6 + 0.1), -0.85...0.85, 0.75, up: 0.15, steel) }; box(-1.65...0.1, -0.7...0.7, 0.12, up: 0.8, steel); box(0.25...1.65, -0.6...0.6, 0.12, up: 0.68, steel) }

    card(); crystals(); chips(); fineness = 12; capacitors(); fineness = 8; smallest()
} }

/// The socket for the microSD card: a metal cover over black plastic, open to the edge of the board.
private func card() {
    let h = 1.32
    part(71.5...82.9, 22.2...33.9, 0.5, plastic, round: 0.08)
    // the cover, with a window for a spring, two small ones, and a row of holes over the contacts
    let p = rounded(71.35, 21.95, 9.95, 12.05, 0.3).cgPath.union(CGPath(rect: CGRect(x: 80.9, y: 21.95, width: 2.1, height: 2.3), transform: nil)).union(CGPath(rect: CGRect(x: 80.9, y: 32.95, width: 2.0, height: 1.3), transform: nil))
    var open = rounded(71.8, 22.6, 2.2, 2.0, 0.45).cgPath; for (x, y, w, d) in [(75.7, 22.65, 0.85, 0.7), (79.05, 22.45, 0.85, 0.55)] { open = open.union(rounded(x, y, w, d, 0.1).cgPath) }
    for (i, x) in [74.85, 74.6, 74.85, 74.9, 74.8, 74.95, 74.8, 74.8].enumerated() { open = open.union(rounded(x - 0.36, 24.5 + Double(i) * 1.1, 0.72, 0.64, 0.12).cgPath) }
    lay(p.subtracting(open), 0.18, up: h - 0.18, steel); lay(rounded(71.6, 22.2, 9.6, 11.6, 0.2).cgPath, 0.06, up: h - 0.62, dark)
    for s in [21.95, 33.82] { part(71.6...81.1, s...(s + 0.18), h - 0.1, steel, round: 0.05) }; part(71.35...71.53, 22.2...33.8, h - 0.1, steel, round: 0.05)
    // the spring in the window, and what one sees in the holes
    part(71.95...73.7, 23.3...23.75, 0.1, gold, round: 0.04, up: h - 0.42, turned: 0.35); part(72.1...73.8, 23.9...24.1, 0.1, gold, round: 0.04, up: h - 0.42, turned: 0.35)
    for (i, x) in [74.85, 74.6, 74.85, 74.9, 74.8, 74.95, 74.8, 74.8].enumerated() { let y = 24.82 + Double(i) * 1.1; part((x - 0.08)...(x + 0.24), (y - 0.16)...(y + 0.16), 0.08, gold, round: 0.03, up: h - 0.5) }
    // the contacts at the open side
    part(81.25...82.95, 24.3...32.9, 0.72, plastic, round: 0.08)
    for i in 0..<8 { let y = 24.85 + Double(i) * 1.08; part(81.35...82.9, (y - 0.27)...(y + 0.27), 0.12, tin, round: 0.05, up: 0.7); part(82.1...82.5, (y - 0.17)...(y + 0.17), 0.05, gold, round: 0.02, up: 0.82) }
    // where a card goes in, and the feet of the cover
    part(82.75...83.02, 23.6...33.4, 0.5, dark, round: 0.03, up: 0.08)
    for (x, y, w, d) in [(72.5, 21.65, 1.0, 0.5), (76.15, 21.65, 1.1, 0.5), (82.2, 21.65, 1.3, 0.55), (71.05, 25.8, 0.5, 1.6), (71.05, 31.7, 0.5, 1.9), (82.0, 34.25, 1.5, 0.5)] { drop(x, y, w, d, 0.3, tin) }
}
/// A flat shape with holes, in the same places as everything here.
private func lay(_ shape: CGPath, _ h: Double, up: Double, _ m: UInt32) {
    var down = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: -W/2, ty: D/2); let p = NSBezierPath(cgPath: shape.copy(using: &down)!); p.windingRule = .evenOdd; p.flatness = 0.01
    let g = SCNShape(path: p, extrusionDepth: h); g.chamferRadius = 0.04; var t = simd_float4x4(simd_quatf(angle: -.pi/2, axis: SIMD3(1, 0, 0))); t.columns.3 = SIMD4(0, Float(top + up + h/2), 0, 1); add(g, t, m)
}

private func crystals() {
    for (x, y, w, d) in [(18.43, 25.55, 2.45, 3.1), (57.9, 44.05, 3.05, 2.4)] {
        part((x - w/2)...(x + w/2), (y - d/2)...(y + d/2), 0.55, gold, round: 0.1); part((x - w/2 + 0.2)...(x + w/2 - 0.2), (y - d/2 + 0.2)...(y + d/2 - 0.2), 0.14, can, round: 0.06, up: 0.5)
        for s in [-1.0, 1.0] { for t in [-1.0, 1.0] { drop(x + s * (w/2 - 0.35), y + t * (d/2 + 0.02), 0.8, 0.5, 0.2, tin) } } }
    part(72.95...74.95, 40.2...41.5, 0.6, tin, round: 0.1)
}
private func chips() {
    // by USB-C: a large flat one
    part(72.05...75.3, 49.3...52.75, 0.8, chip, round: 0.06); legs(72.35...75.1, 49.2, 4, 0.35, 0.34); legs(72.35...75.1, 52.85, 4, 0.35, 0.34)
    part(67.6...69.15, 21.2...23.95, 1.05, chip, round: 0.08); for y in [21.65, 23.5] { part(66.5...67.7, (y - 0.24)...(y + 0.24), 0.24, tin, round: 0.06); drop(66.8, y, 0.95, 0.7, 0.2, tin) }; for y in [21.65, 22.6, 23.5] { part(69.05...70.2, (y - 0.24)...(y + 0.24), 0.24, tin, round: 0.06); drop(69.95, y, 0.95, 0.7, 0.2, tin) }
    part(64.55...66.0, 45.85...47.1, 0.8, chip, round: 0.06); legs(64.55...66.0, 45.7, 4, 0.5, 0.2); legs(64.55...66.0, 47.25, 4, 0.5, 0.2)
    for (x, y, w, d) in [(27.45, 7.95, 0.65, 1.15), (29.85, 9.05, 0.6, 1.25), (51.1, 51.95, 1.15, 0.65), (53.65, 51.95, 1.1, 0.65), (81.9, 42.35, 0.6, 1.1)] { part((x - w/2)...(x + w/2), (y - d/2)...(y + d/2), 0.5, chip, round: 0.05)
        for s in [-1.0, 1.0] { if w > d { legs((x - w/2)...(x + w/2), y + s * (d/2 + 0.06), 2, 0.22, 0.2) } else { legs(x + s * (w/2 + 0.06), (y - d/2)...(y + d/2), 2, 0.22, 0.2) } } }
}
private func capacitors() {
    // the largest, standing, lying and at a slant
    for (x, y, l, w, along) in [(52.65, 11.95, 2.2, 1.1, true), (44.95, 13.65, 2.3, 1.1, false), (43.4, 16.5, 2.3, 1.1, false), (59.95, 13.1, 2.4, 1.1, false), (59.45, 34.3, 2.2, 1.1, false), (18.35, 33.3, 2.3, 1.05, false)] { small(x, y, l, w, 0.95, body, along: along) }
    small(24.25, 32.75, 2.2, 1.05, 0.95, body, along: true, turned: -.pi/4)
    // the next size under the processor, the memory, RP1 and the network's chip
    for y in [32.35, 33.68, 34.95, 36.3] { for x in [50.05, 52.05] { small(x, y, 1.25, 0.68, 0.6, body, along: true) } }; for x in [47.75, 49.72, 51.7, 53.65] { small(x, 31.08, 1.25, 0.68, 0.6, body, along: true) }
    for (x, y) in [(44.2, 29.75), (46.85, 29.7), (44.35, 32.4), (45.55, 33.65), (42.15, 35.92), (55.85, 29.1), (56.6, 34.95), (59.7, 30.3), (22.55, 22.95), (21.9, 25.2), (25.1, 24.95), (29.6, 26.95), (55.7, 11.15), (79.6, 40.05), (79.6, 41.0)] { small(x, y, 1.25, 0.68, 0.6, body, along: true) }
    for (x, y) in [(55.15, 30.5), (57.8, 29.75), (56.3, 18.75), (57.45, 19.55), (48.78, 40.0), (48.78, 41.8), (51.65, 41.25), (52.45, 41.25), (53.88, 41.25), (54.7, 41.25), (56.5, 40.55), (23.9, 16.4), (22.5, 17.15), (25.1, 19.7), (27.65, 19.7), (27.7, 21.7), (25.1, 23.2), (20.25, 24.15), (31.8, 23.6), (32.9, 15.95), (69.7, 25.05), (71.75, 44.6)] { small(x, y, 1.25, 0.66, 0.6, body, along: false) }
    for (x, y, a) in [(45.55, 18.45, -1.0), (48.7, 17.6, -1.0), (45.8, 40.7, 1.0), (20.6, 17.65, -1.0), (29.0, 24.55, -1.0), (19.6, 30.3, -1.0), (22.1, 35.2, -1.0), (22.7, 34.55, -1.0)] { small(x, y, 1.25, 0.66, 0.6, body, along: true, turned: a * .pi/4) }
    // resistors of that size
    for (x, y) in [(43.6, 30.75), (43.68, 33.3), (43.68, 34.3), (48.1, 37.55), (24.3, 13.8), (20.9, 15.85), (23.2, 18.45), (21.9, 21.0), (32.2, 21.5), (32.2, 22.3), (60.4, 27.95), (60.4, 28.85), (61.8, 30.3)] { small(x, y, 1.15, 0.58, 0.4, resistor, along: true, end: 0.25) }
    for (x, y) in [(51.65, 43.15), (52.45, 43.15), (53.3, 43.15), (54.7, 43.15), (19.6, 20.05), (28.35, 25.7), (17.85, 22.75), (18.75, 22.75), (16.4, 32.5)] { small(x, y, 1.15, 0.58, 0.4, resistor, along: false, end: 0.25) }
    small(23.65, 36.25, 1.15, 0.58, 0.4, resistor, along: true, end: 0.25, turned: .pi/4)
}
private func smallest() {
    // the field between the processor's contacts
    for x in [46.85, 47.5, 48.15, 48.82, 53.37, 54.03, 54.7, 55.32] { for y in [32.32, 33.65, 34.95, 36.28] { small(x, y, 0.72, 0.36, 0.34, body, along: false, end: 0.3) } }
    for x in [48.1, 48.8, 49.5, 50.75, 53.4, 54.05] { small(x, 29.8, 0.72, 0.36, 0.34, body, along: false, end: 0.3) }
    for (x, y) in [(46.15, 32.65), (46.15, 34.65), (46.2, 37.65), (54.0, 37.6), (55.3, 37.55), (56.55, 37.55), (55.95, 38.25), (56.55, 38.95), (57.3, 39.55), (57.95, 39.55), (49.3, 38.4), (47.8, 41.45), (47.0, 28.8), (43.6, 14.35), (43.7, 19.2), (44.85, 20.1), (48.55, 12.45), (48.45, 15.95), (54.45, 18.05), (55.0, 19.35), (52.75, 22.3), (51.35, 27.8), (50.15, 28.4), (59.55, 19.25), (66.8, 50.2)] { small(x, y, 0.72, 0.36, 0.34, body, along: false, end: 0.3) }
    for (x, y) in [(43.9, 35.25), (42.5, 37.9), (56.2, 36.25), (56.6, 29.75), (56.6, 30.4), (57.8, 31.05), (57.8, 34.25), (46.6, 12.4), (52.75, 15.0), (46.85, 16.55), (46.1, 22.25), (48.7, 22.2), (56.7, 12.3), (57.7, 21.1), (57.65, 21.1), (73.85, 36.95), (75.0, 38.3), (73.65, 39.0), (82.1, 38.6), (74.4, 42.05), (65.8, 23.5), (65.3, 48.4)] { small(x, y, 0.72, 0.36, 0.34, body, along: true, end: 0.3) }
    // under RP1: groups measured, the single part estimated
    for (x, y) in [(22.55, 15.85), (23.2, 15.85), (21.8, 17.8), (25.1, 18.4), (22.5, 19.7), (23.15, 19.7), (23.85, 20.0), (20.6, 20.0), (25.1, 21.4), (23.9, 22.35), (24.4, 23.6), (23.85, 23.7), (25.8, 23.7), (26.5, 23.0), (26.5, 24.1), (27.75, 23.6), (27.2, 24.6), (28.45, 22.7), (30.3, 22.0), (30.3, 22.95), (30.95, 23.6), (28.5, 21.8)] { small(x, y, 0.72, 0.36, 0.34, body, along: false, end: 0.3) }
    for (x, y) in [(23.85, 17.6), (21.9, 19.1), (26.4, 19.1), (26.4, 19.7), (26.4, 20.35), (26.4, 21.0), (26.4, 21.6), (23.85, 21.0), (23.2, 21.7), (20.9, 23.0), (21.6, 24.2), (22.6, 24.2), (28.65, 20.35), (29.0, 21.0), (29.15, 23.5), (30.0, 24.1), (29.35, 17.15), (30.35, 17.15), (28.5, 17.15), (29.3, 26.2), (22.85, 26.2)] { small(x, y, 0.72, 0.36, 0.34, body, along: true, end: 0.3) }
    for (x, y) in [(17.35, 33.0), (20.7, 35.7), (21.7, 38.1), (19.3, 35.05), (21.9, 35.8), (23.7, 33.9), (20.05, 29.5), (70.9, 41.15)] { small(x, y, 0.75, 0.38, 0.34, body, along: true, end: 0.3, turned: -.pi/4) }
    // black ones
    for (x, y) in [(35.05, 13.5), (35.05, 14.65), (35.05, 16.05), (32.2, 18.0), (28.7, 8.7), (23.05, 30.1), (23.05, 30.85), (25.2, 38.0), (21.95, 39.75), (21.95, 40.85), (25.9, 28.4), (27.3, 28.4), (31.6, 19.7), (28.95, 19.05), (45.05, 15.6), (45.05, 17.05), (64.6, 20.8), (65.75, 21.6), (68.3, 20.4), (60.75, 33.65), (57.9, 36.9), (59.05, 39.1), (65.3, 44.0), (78.25, 43.2), (80.4, 43.4), (61.5, 52.15), (51.0, 52.75), (53.85, 52.75), (46.85, 38.5), (47.1, 39.45), (52.35, 28.35), (44.9, 28.4), (50.1, 37.55), (51.4, 37.55)] { small(x, y, 0.72, 0.38, 0.27, resistor, along: true, end: 0.28) }
    for (x, y) in [(27.45, 9.15), (28.4, 10.35), (29.1, 10.35), (29.8, 10.35), (25.1, 26.2), (26.4, 26.2), (23.8, 24.75), (22.0, 22.0), (22.85, 26.8), (66.4, 16.55), (67.15, 16.55), (78.95, 42.3), (57.2, 42.0), (58.6, 42.0), (55.8, 40.6), (54.95, 51.8), (72.6, 43.85)] { small(x, y, 0.72, 0.38, 0.27, resistor, along: false, end: 0.28) }
    for (x, y) in [(63.05, 41.0), (76.6, 42.85)] { small(x, y, 0.72, 0.38, 0.27, resistor, along: true, end: 0.28, turned: -.pi/4) }
    for (x, y) in [(67.2, 40.0), (68.1, 40.0), (67.2, 41.0), (68.1, 41.0), (56.55, 42.05), (57.8, 42.05), (59.25, 42.05), (65.6, 20.8), (66.05, 20.8)] { drop(x, y, 0.5, 0.55, 0.1, tin) }
}

// MARK: Print

/// Bundles of lines, drawn for the look.
func pi5PrintBelow(_ p: Printer) {
    func round(_ x: Double, _ y: Double, _ w: Double, _ l: Layer) { p.c.setFillColor(p.colour(l)); p.c.fillEllipse(in: CGRect(x: x - w/2, y: y - w/2, width: w, height: w)) }
    func long(_ x: Double, _ y: Double, _ w: Double, _ d: Double, _ l: Layer) { p.c.setFillColor(p.colour(l)); p.c.addPath(CGPath(roundedRect: CGRect(x: x - w/2, y: y - d/2, width: w, height: d), cornerWidth: min(w, d) / 2, cornerHeight: min(w, d) / 2, transform: nil)); p.c.fillPath() }
    // copper nearly everywhere; none where the fine lines are
    p.shape(.pour, [(0, 0), (85, 0), (85, 56), (0, 56)])
    for q in [[(19.6, 15.2), (28.2, 15.2), (31.6, 12.0), (34.6, 12.0), (34.6, 20.4), (36.2, 22.6), (33.2, 25.2), (30.2, 25.6), (30.2, 28.4), (25.2, 28.4), (19.8, 24.4)], [(44.6, 13.4), (58.4, 13.4), (60.9, 15.8), (60.9, 21.6), (57.2, 25.6), (58.6, 28.8), (58.6, 41.8), (55.2, 45.4), (49.6, 45.4), (49.6, 38.6), (45.0, 37.8)],
        [(34.2, 1.0), (54.9, 1.0), (56.0, 3.2), (32.6, 3.2)], [(37.8, 6.0), (51.6, 6.0), (50.6, 7.0), (37.0, 7.0)], [(66.2, 36.2), (68.4, 35.6), (76.4, 35.6), (78.6, 38.4), (81.6, 38.4), (81.6, 43.6), (77.4, 43.9), (76.6, 48.6), (70.0, 48.6), (70.0, 45.0), (66.2, 43.0)],
        [(38.0, 46.4), (58.8, 46.4), (62.2, 43.4), (64.0, 43.4), (64.0, 45.4), (58.0, 49.2), (38.0, 49.2)], [(41.4, 49.0), (67.0, 49.0), (67.0, 53.4), (50.0, 53.4), (48.6, 52.0), (41.4, 52.0)], [(19.0, 39.0), (21.4, 38.4), (26.6, 38.4), (29.6, 42.0), (29.6, 48.6), (27.0, 48.6), (26.4, 41.6), (19.0, 41.6)],
        [(6.4, 7.6), (7.6, 6.6), (9.2, 7.0), (9.2, 11.4), (16.4, 19.6), (15.6, 22.6), (13.6, 20.2), (6.4, 12.4)], [(16.0, 31.6), (17.6, 31.6), (17.6, 34.6), (20.8, 36.6), (19.4, 36.8), (16.0, 34.0)], [(26.2, 7.0), (32.0, 6.6), (32.0, 11.4), (26.2, 14.6)], [(66.0, 15.0), (67.6, 15.0), (68.4, 17.2), (66.0, 17.2)], [(65.8, 20.4), (70.4, 20.0), (71.2, 21.4), (70.6, 24.2), (66.0, 24.2)]] { p.shape(.mask, q) }
    p.shape(.bare, [(78.6, 9.4), (84.7, 12.9), (84.7, 15.3), (78.6, 19.0)])        // the antenna's place
    for (x, y) in isolated { round(x, y, 3.4, .bare) }
    p.pen(.trace, 0.12)
    // the wide bundle from RP1 along the header to the radio and the card
    p.lines(14, [(36.3, 28.6), (36.3, 10.6), (39.5, 7.4), (60.2, 7.4)], 0.19, 0.19); p.lines(14, [(58.0, 7.4), (60.6, 7.4), (67.0, 13.8), (67.0, 14.6)], -0.19, 0.19); p.lines(14, [(67.0, 14.4), (67.0, 17.4), (68.8, 19.2)], -0.19, 0)
    p.lines(10, [(23.6, 17.0), (31.9, 8.7), (34.6, 8.2), (37.3, 5.5), (51.8, 5.5)], 0.14, 0.14); p.lines(4, [(31.8, 1.6), (31.8, 9.6)], 0.2, 0); p.lines(5, [(34.2, 5.4), (34.2, 8.6)], 0.18, 0); p.lines(4, [(32.0, 1.9), (32.9, 0.9), (54.9, 0.9), (55.9, 1.9)], 0.1, 0.14); p.lines(4, [(37.2, 3.1), (55.8, 3.1), (66.8, 3.1), (67.8, 2.6)], 0, 0.16)
    p.lines(16, [(34.9, 27.6), (34.9, 46.6), (33.6, 48.2), (30.0, 48.2)], 0.36, 0.05); p.lines(12, [(38.0, 46.5), (58.9, 46.5), (62.4, 43.0)], 0.02, 0.2); p.lines(12, [(60.4, 38.4), (62.6, 40.6), (62.6, 43.6)], 0.15, -0.15); p.lines(6, [(41.6, 51.9), (48.4, 51.9), (50.0, 53.5), (66.4, 53.5)], 0.05, -0.18)
    // round the board's left end, down from USB and over to the network's chip
    p.lines(4, [(1.5, 17.4), (1.5, 53.2), (3.8, 55.4), (16.4, 55.4), (20.2, 51.6), (20.2, 41.4), (23.0, 38.6)], 0.2, -0.2); p.lines(4, [(4.8, 38.6), (7.3, 36.1), (13.2, 36.1), (14.9, 34.4), (14.9, 31.6), (18.6, 27.9)], 0.16, 0.16)
    p.lines(4, [(5.2, 4.1), (14.2, 4.1), (17.6, 7.5), (17.6, 12.0), (18.6, 13.0), (27.0, 13.0)], -0.16, 0.16); p.lines(4, [(9.0, 8.8), (7.0, 10.6), (7.0, 12.4), (15.2, 20.6), (15.2, 22.4), (16.2, 23.4)], 0.18, -0.12); p.lines(4, [(15.1, 10.8), (15.1, 18.6), (16.8, 20.3)], 0.2, -0.05); p.lines(3, [(4.4, 7.0), (6.2, 5.2), (6.2, 4.4)], 0.18, 0.18); p.lines(3, [(5.0, 11.0), (6.2, 12.2), (6.2, 13.8), (5.0, 14.8)], -0.18, 0.05)
    // between the memory and the processor, each loop a little further out
    p.lines(8, [(50.7, 15.2), (51.5, 16.0), (51.5, 23.2), (49.6, 25.2)], 0.19, 0); for i in 0..<5 { let e = Double(i) * 0.36; p.line([(53.2 + e, 24.6), (53.2 + e, 18.2 + e * 0.4), (54.6 + e * 0.4, 16.9 + e * 0.3), (58.2, 16.9 + e * 0.3), (60.2 - e * 0.2, 18.8), (60.2 - e * 0.2, 22.4), (56.4 - e * 0.2, 26.4)]) }
    for i in 0..<9 { let e = Double(i) * 0.46; p.line([(45.7 + e, 28.6), (45.7 + e, 25.6), (47.4 + e * 0.8, 23.8), (47.4 + e * 0.8, 21.4 + e * 0.1), (48.8 + e * 0.6, 20.0)]) }
    for i in 0..<4 { let x = 53.6 + Double(i) * 0.86; var wave: [(Double, Double)] = []; for k in 0..<14 { wave.append((k % 2 == 0 ? x : x + 0.34, 22.4 + Double(k) * 0.34)) }; p.line(wave) }
    p.lines(7, [(50.0, 39.2), (52.0, 37.2), (52.0, 36.6)], 0.42, 0.42); p.lines(8, [(49.7, 38.8), (49.7, 45.6), (51.0, 46.4)], 0.17, 0); p.lines(6, [(58.4, 27.8), (59.4, 26.8), (66.2, 32.0)], 0.2, 0.28)
    // to the card, along the socket, and its lines at the edge
    p.lines(6, [(63.0, 38.0), (63.0, 33.4), (65.8, 30.6), (67.8, 30.6), (71.0, 33.9), (82.6, 33.9), (84.2, 32.3), (84.2, 25.2), (83.0, 23.8)], 0.17, 0.16); p.lines(4, [(66.0, 43.0), (66.0, 37.6), (68.2, 35.4), (76.2, 35.4), (77.2, 36.4), (77.2, 41.0)], 0.18, 0.18)
    p.lines(3, [(62.8, 22.0), (65.0, 24.2), (65.0, 29.6), (60.6, 34.0)], 0.2, 0); p.lines(3, [(66.4, 21.0), (67.4, 19.9), (70.0, 19.9), (71.8, 21.7)], 0, 0.16)
    // in the radio's corner
    for (i, q) in [[(72.2, 10.4), (75.2, 10.4), (75.8, 9.9), (76.6, 9.9), (78.2, 11.5), (78.2, 19.4), (74.2, 19.4)], [(74.4, 12.0), (77.6, 15.2), (77.6, 18.0)], [(75.0, 14.2), (76.8, 16.0), (76.8, 18.0)], [(65.0, 10.4), (67.5, 10.4), (69.0, 11.7)], [(66.8, 14.1), (71.4, 14.1), (71.9, 13.7)], [(68.6, 17.4), (70.2, 15.9), (73.0, 15.9)], [(70.0, 18.2), (71.6, 16.6), (73.4, 16.6)]].enumerated() { p.lines(i < 3 ? 2 : 1, q, -0.35, 0.35) }
    // round the HDMI sockets and USB-C
    p.lines(3, [(41.8, 49.0), (42.0, 48.4), (47.6, 48.4), (48.6, 47.6)], 0.2, 0.16); p.lines(3, [(62.8, 49.4), (66.6, 45.6), (67.0, 44.6)], 0.24, 0.24); p.lines(2, [(70.2, 48.8), (72.0, 48.8), (73.0, 49.2)], 0, 0.3); p.lines(2, [(40.8, 45.3), (43.2, 45.3)], 0, 0.2)
    // holes: in fields under the chips, in rows, and scattered
    for i in 0..<16 { for j in 0..<17 { if (i + j * 3) % 7 != 0 { p.hole(45.6 + Double(i) * 0.655, 28.45 + Double(j) * 0.655) } } }
    for i in 0..<17 { for j in 0..<13 { if (i * 5 + j) % 4 != 0 { p.hole(44.9 + Double(i) * 0.88, 13.7 + Double(j) * 0.8) } } }
    for i in 0..<15 { for j in 0..<16 { if (i * 3 + j) % 4 != 0 { p.hole(20.4 + Double(i) * 0.65, 15.4 + Double(j) * 0.65) } } }
    for i in 0..<6 { for j in 0..<3 { p.hole(68 + Double(i) * 1.0, 7.9 + Double(j) * 0.95) } }; for i in 0..<13 { p.hole(78.6, 8.7 + Double(i) * 0.65); p.hole(78.6, 14.9 + Double(i) * 0.4) }
    for i in 0..<5 { for j in 0..<4 { p.hole(80.6 + Double(i) * 0.9, 8.8 + Double(j) * 0.75); p.hole(80.6 + Double(i) * 0.9, 17.7 + Double(j) * 0.75) } }; for i in 0..<9 { p.hole(84.2, 10 + Double(i) * 0.6); p.hole(84.2, 15.6 + Double(i) * 0.6) }
    for (x, y) in [(66.3, 31.2), (66.3, 33.8), (70.2, 47.0), (72.8, 47.0), (74.6, 45.4), (78.2, 40.2), (67.8, 40.2)] { for i in 0..<3 { for j in 0..<3 { p.hole(x + Double(i) * 0.58, y + Double(j) * 0.55) } } }
    for x in [66.55, 67.75, 69.3, 71.7, 75.7, 77.8, 79.7, 80.95] { for j in 0..<6 { p.hole(x, 38.5 + Double(j) * 0.62) } }; for i in 0..<9 { p.hole(71.5 + Double(i) * 0.6, 39.55); p.hole(71.5 + Double(i) * 0.6, 42.75) }
    for i in 0..<12 { p.hole(49.2 + Double(i) * 0.65, 46.15) }; for _ in 0..<190 { p.hole(2 + p.random() * 80, 6.5 + p.random() * 47) }
    // rings and pads of bare metal
    for (x, y) in joints { round(x, y, 1.68, .ring) }; for l in legsOfShells { long(l.x, l.y, l.w, l.d, .ring) }
    for (x, y, _) in points { round(x, y, 1.72, .bare) }
    for (x, y) in contactsOfHDMI { round(x, y, 0.72, .ring); round(x, y, 0.32, .hole) }
    for (x, y) in [(21.0, 32.6), (19.5, 32.6), (22.5, 32.6), (21.0, 31.05), (21.0, 34.05), (20.25, 31.85), (21.75, 31.85), (20.25, 33.35), (21.75, 33.35)] { round(x, y, 0.55, .ring) }; round(70.65, 39.1, 1.1, .ring)
    for (x, y, isSquare) in [(40.15, 51.9, true), (40.15, 54.4, false), (67.2, 54.45, true), (64.7, 54.45, false)] { if isSquare { p.c.setFillColor(p.colour(.ring)); p.c.fill(CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)) } else { round(x, y, 1.65, .ring) }; round(x, y, 0.95, .white) }
    for y in [35.55, 39.8] { round(83.3, y, 1.45, .ring); round(83.3, y, 0.8, .white) }
}
