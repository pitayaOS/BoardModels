// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// The sockets of the Raspberry Pi 5 at its lower and its right edge.

import AppKit
import SceneKit
import simd

// USB-C: two cuts and a dimple behind, legs through the board, contacts behind
func usbC(_ m: Double) {
    let face = D + 1.25
    push(rounded(-4.47, 0, 8.94, 3.16, 1.5), holes: [rounded(-4.15, 0.32, 8.3, 2.52, 1.22)], .bottom, middle: m, face: face, depth: 7.4, round: 0.09, steel); push(rounded(-4.2, 0.3, 8.4, 2.6, 1.25), .bottom, middle: m, face: face - 6.6, depth: 0.6, round: 0.05, dark)
    push(rounded(-3.35, 1.25, 6.7, 0.7, 0.2), .bottom, middle: m, face: face - 0.7, depth: 5, round: 0.1, plastic); for i in 0..<12 { let u = -2.75 + Double(i) * 0.5; push(rounded(u - 0.11, 1.93, 0.22, 0.05, 0.01), .bottom, middle: m, face: face - 0.95, depth: 2.6, round: 0.01, gold) }
    push(rounded(-4.2, 0.28, 8.4, 2.6, 1.25), .bottom, middle: m, face: face - 7.0, depth: 0.36, round: 0.06, plastic)       // the plastic closes it behind
    for s in [-1.0, 1.0] { let c = m + s * 2.05; part((c - 0.72)...(c + 0.72), 50.55...50.85, 0.03, dark, round: 0.01, up: 3.14, segments: 1); part((c + s * 0.42 - 0.3)...(c + s * 0.42 + 0.3), 50.55...51.55, 0.03, dark, round: 0.01, up: 3.14, segments: 1); part((c - s * 0.2 - 0.38)...(c - s * 0.2 + 0.38), 50.95...51.5, 0.12, steel, round: 0.05, up: 3.08) }
    drop(m, 52.3, 1.5, 0.9, 0.1, steel, up: 3.14)
    for i in 0..<12 { let u = m - 3.3 + Double(i) * 0.6; part((u - 0.14)...(u + 0.14), 49.1...50.0, 0.3, tin, round: 0.05, segments: 1) }
    for s in [-1.0, 1.0] { for (y, l) in [(50.3, 1.7), (54.5, 2.0)] { drop(m + s * 4.75, y, 1.15, l, 0.75, tin) } }
}

// micro HDMI: two forked springs in the top, two dimples, a lip in front
func microHDMI(_ m: Double) {
    let face = D + 1.2
    func outline(_ e: Double) -> NSBezierPath {
        let p = NSBezierPath(), w = 3.25 - e, l = 0.0 + e, t = 3.05 - e, c = 2.35 - e, r = 0.4, q = [NSPoint(x: -w, y: t), NSPoint(x: w, y: t), NSPoint(x: w, y: 1.15), NSPoint(x: c, y: l), NSPoint(x: -c, y: l), NSPoint(x: -w, y: 1.15)]
        p.move(to: NSPoint(x: 0, y: t)); for i in 1...6 { p.appendArc(from: q[i % 6], to: q[(i + 1) % 6], radius: r) }; p.close(); return p
    }
    push(outline(0), holes: [outline(0.27)], .bottom, middle: m, face: face, depth: 7.4, round: 0.08, steel); push(outline(0.24), .bottom, middle: m, face: face - 5.8, depth: 0.5, round: 0.05, dark); push(outline(-0.18), holes: [outline(0.2)], .bottom, middle: m, face: face + 0.12, depth: 0.3, round: 0.1, steel)
    push(outline(0.24), .bottom, middle: m, face: face - 6.2, depth: 1.16, round: 0.06, plastic)
    push(rounded(-2.1, 1.3, 4.2, 0.62, 0.15), .bottom, middle: m, face: face - 0.7, depth: 5, round: 0.08, plastic); for i in 0..<10 { let u = -1.8 + Double(i) * 0.4; push(rounded(u - 0.1, 1.90, 0.2, 0.05, 0.01), .bottom, middle: m, face: face - 0.9, depth: 2.6, round: 0.01, gold) }
    for s in [-1.0, 1.0] { let c = m + s * 1.5
        for e in [-1.0, 1.0] { for i in 0..<6 { let f = Double(i) / 5, u = c + e * (0.62 - 0.2 * f); part((u - 0.09)...(u + 0.09), (53.2 + f * 2.2)...(53.75 + f * 2.2), 0.03, dark, round: 0.01, up: 3.035, segments: 1) } }
        part((c - 0.5)...(c + 0.5), 55.85...56.1, 0.03, dark, round: 0.01, up: 3.035, segments: 1); part((c - 0.3)...(c + 0.3), 53.3...55.8, 0.12, steel, round: 0.05, up: 2.97); drop(m + s * 1.95, 51.4, 0.95, 0.95, 0.1, steel, up: 3.03)
        for (y, l) in [(50.1, 1.5), (54.9, 1.9)] { drop(m + s * 3.6, y, 1.1, l, 0.7, tin) } }
    for i in 0..<10 { let u = m - 1.8 + Double(i) * 0.4; part((u - 0.1)...(u + 0.1), 48.6...49.9, 0.25, tin, round: 0.05, segments: 1) }
}

// USB: two open springs in the top, three dimples or cuts at the back, their plastic behind the cuts
let end = 87.6          // where the sockets on the right end
func usb(_ y: ClosedRange<Double>, _ inside: UInt32, _ behind: UInt32, contacts: Int, dimples: Bool) {
    let x = 70.2, m = (y.lowerBound + y.upperBound) / 2, w = y.upperBound - y.lowerBound, h = 16.0, o = w - 1.1, openings = [0.95, 8.75]
    for (a, b, cuts) in [(x, 71.7, []), (71.7, 72.9, [(12.6, 14.2)]), (72.9, 82.0, []), (82.0, 85.4, [(11.6, 11.95), (14.3, 14.65)]), (85.4, 86.3, [(11.6, 14.65)]), (86.3, end, [])] as [(Double, Double, [(Double, Double)])] {
        var ring = rounded(-w/2, 0, w, h, 0.6).cgPath; for v in openings { ring = ring.subtracting(rounded(-o/2, v, o, 6.1, 0.4).cgPath) }
        for c in cuts { for s in [-1.0, 1.0] { ring = ring.subtracting(CGPath(rect: CGRect(x: s * w/2 - 0.8, y: c.0, width: 1.6, height: c.1 - c.0), transform: nil)) } }
        push(NSBezierPath(cgPath: ring), .right, middle: m, face: b, depth: b - a, round: 0, steel)
    }
    for s in [-1.0, 1.0] { let v = m + s * (w/2 - 1.15); part(71.0...74.2, (v - 0.3)...(v + 0.3), 2.6, behind, round: 0.05, up: 12.1); let u = m + s * (w/2 - 0.8); part(81.6...86.8, (u - 0.1)...(u + 0.1), 3.9, dark, round: 0.02, up: 11.1) }        // the plastic behind the window, and the dark behind the spring
    push(rounded(-w/2 - 0.28, -0.1, w + 0.56, h + 0.36, 0.8), holes: [rounded(-w/2 + 0.2, 0.3, w - 0.4, h - 0.6, 0.5)], .right, middle: m, face: end + 0.3, depth: 0.55, round: 0.12, steel)
    for v in openings {
        push(rounded(-o/2, v, o, 6.1, 0.3), .right, middle: m, face: end - 9.4, depth: 0.5, round: 0.05, dark); push(rounded(-5.55, v + 3.1, 11.1, 1.95, 0.22), .right, middle: m, face: end - 1.1, depth: 9, round: 0.16, inside)
        for i in 0..<4 { let u = [-3.5, -1.0, 1.0, 3.5][i]; push(rounded(u - 0.5, v + 3.03, 1.0, 0.1, 0.02), .right, middle: m, face: end - 1.5, depth: 6, round: 0.02, gold) }
        for i in 0..<contacts { let u = -3.2 + Double(i) * 1.6; push(rounded(u - 0.35, v + 3.7, 0.7, 0.5, 0.05), .right, middle: m, face: end - 1.05, depth: 0.5, round: 0.04, gold) }
    }
    for s in [-1.0, 1.0] { let c = m + s * 3.1        // a spring: open slots that run together towards the front
        let p = NSBezierPath(), q = NSBezierPath(), z = 0.4
        for (i, a) in [(81.6, -1.85), (86.9, -1.3), (87.1, -1.0), (87.1, 1.0), (86.9, 1.3), (81.6, 1.85)].enumerated() { let n = NSPoint(x: a.0 - W/2, y: -(c + a.1) + D/2); i == 0 ? p.move(to: n) : p.line(to: n) }; p.close()
        for (i, a) in [(81.5, -1.85 + z), (86.3, -1.3 + z), (86.3, 1.3 - z), (81.5, 1.85 - z)].enumerated() { let n = NSPoint(x: a.0 - W/2, y: -(c + a.1) + D/2); i == 0 ? q.move(to: n) : q.line(to: n) }; q.close()
        for (shape, up, deep, m) in [(p, h + 0.004, 0.02, behind), (q, h - 0.03, 0.14, steel)] { let g = SCNShape(path: shape, extrusionDepth: deep); g.chamferRadius = deep > 0.1 ? 0.05 : 0; var t = simd_float4x4(simd_quatf(angle: -.pi/2, axis: SIMD3(1, 0, 0))); t.columns.3 = SIMD4(0, Float(top + up), 0, 1); add(g, t, m) }
        if dimples { drop(76.4, m + s * 2.1, 1.1, 1.1, 0.09, steel, up: h) } else { part((x - 0.01)...(x + 0.6), (c - 1.0)...(c + 1.0), 0.03, dark, round: 0.01, up: h - 0.01, segments: 1) }
        for u in [72.9, 77.9] { drop(u, m + s * (w/2 + 0.35), 2.4, 1.3, 0.6, tin) } }
    if dimples { for i in 0..<9 { let v = m - w/2 + 0.9 + Double(i) * (w - 1.8) / 8; part((x - 0.02)...(x + 0.3), (v - 0.42)...(v + 0.42), 0.05, behind, round: 0.02, up: h - 0.02, segments: 1) } }
}

/// The back of the same: a sheet that closes both storeys. One has four long ribs pressed into it; the other is smooth, with small tabs bent over its upper edge and blue plastic between them, down one corner, and along the board.
func usbBack(_ y: ClosedRange<Double>, _ inside: UInt32, ribs: Bool) {
    let x = 70.2, m = (y.lowerBound + y.upperBound) / 2, w = y.upperBound - y.lowerBound, h = 16.0
    func back(_ p: NSBezierPath, _ out: Double, _ deep: Double, round: Double = 0.05, _ k: UInt32) { push(p, .right, middle: m, face: x - out + deep, depth: deep, round: round, k) }        // how far it stands out, and how thick it is
    back(rounded(-w/2 + 0.1, 0.05, w - 0.2, h - 0.2, 0.45), 0.08, 0.5, steel)
    if ribs {
        for z in [3.4, 6.4, 9.4, 12.4] { back(rounded(-w/2 + 2.2, z, w - 4.4, 0.75, 0.37), 0.24, 0.3, round: 0.14, steel) }
        for s in [-1.0, 1.0] { back(rounded(s * 3.1 - 1.3, h - 0.75, 2.6, 0.7, 0.12), 0.2, 0.25, steel); back(rounded(s * (w/2 - 0.55) - 0.45, 1.2, 0.9, 7.2, 0.15), 0.18, 0.2, steel) }
    } else {
        back(rounded(-w/2 + 0.5, h - 0.62, w - 1.0, 0.42, 0.05), 0.12, 0.2, round: 0.03, inside); back(rounded(-w/2 + 0.16, 0.9, 0.26, h - 1.6, 0.05), 0.12, 0.2, round: 0.03, inside)
        for i in 0..<8 { let v = -w/2 + 0.9 + (Double(i) + 0.5) * (w - 1.8) / 8; back(rounded(v - 0.27, h - 0.95, 0.54, 0.9, 0.12), 0.2, 0.25, steel) }
        back(rounded(-w/2 + 0.25, -0.02, w - 0.5, 0.85, 0.08), 0.75, 0.9, round: 0.06, inside); for i in 0..<9 { let v = -w/2 + 0.9 + Double(i) * (w - 1.8) / 8; back(rounded(v - 0.4, -0.02, 0.8, 0.5, 0.06), 1.0, 0.4, round: 0.05, inside) }
    }
}
/// Network: lights and the notch for the clip at the bottom, contacts at the top.
func ethernet(_ m: Double) {
    let w = 16.0, h = 13.4, rear = 66.6
    push(rounded(-w/2, 0, w, h, 0.4), holes: [rounded(-6.55, 1.0, 13.1, 10.9, 0.3)], .right, middle: m, face: end, depth: end - rear, round: 0.14, steel)
    let hole = NSBezierPath(); let q: [(Double, Double)] = [(-5.9, 11.3), (5.9, 11.3), (5.9, 4.5), (3.1, 4.5), (3.1, 3.2), (1.75, 3.2), (1.75, 1.75), (-1.75, 1.75), (-1.75, 3.2), (-3.1, 3.2), (-3.1, 4.5), (-5.9, 4.5)]
    hole.move(to: NSPoint(x: 0, y: 11.3)); for i in 1...12 { let a = q[i % 12], b = q[(i + 1) % 12]; hole.appendArc(from: NSPoint(x: a.0, y: a.1), to: NSPoint(x: b.0, y: b.1), radius: 0.16) }; hole.close()
    push(rounded(-6.6, 0.95, 13.2, 11, 0.35), holes: [hole], .right, middle: m, face: end - 0.35, depth: 13, round: 0.1, plastic); push(rounded(-6.5, 1, 13, 10.8, 0.3), .right, middle: m, face: end - 13, depth: 0.5, round: 0.05, dark)
    // the back: a sheet with two dimples, held by two tabs in narrow slots of the top
    push(rounded(-w/2 + 0.12, 0.05, w - 0.24, h - 0.2, 0.3), .right, middle: m, face: rear + 0.45, depth: 0.53, round: 0.06, steel)
    for u in [-5.6, 5.6] { push(NSBezierPath(ovalIn: NSRect(x: u - 0.55, y: 1.6, width: 1.1, height: 1.1)), .right, middle: m, face: rear, depth: 0.2, round: 0.09, steel) }
    for u in [-4.2, 2.6] { part((rear + 0.42)...(rear + 0.8), (m + u - 1.5)...(m + u + 1.5), 0.03, dark, round: 0.01, up: h - 0.012, segments: 1) }
    for i in 0..<8 { let u = -3.57 + Double(i) * 1.02; push(rounded(u - 0.17, 9.3, 0.34, 0.3, 0.06), .right, middle: m, face: end - 3.2, depth: 6, round: 0.04, gold); push(rounded(u - 0.17, 9.4, 0.34, 1.8, 0.06), .right, middle: m, face: end - 3.1, depth: 0.35, round: 0.05, gold) }
    for (s, light) in [(-1.0, greenLight), (1.0, amberLight)] { push(rounded(s * 4.95 - 1.25, 1.45, 2.5, 1.9, 0.25), .right, middle: m, face: end - 0.22, depth: 1, round: 0.14, light) }
    // The wall towards the HDMI sockets: a sheet with a narrow channel and a small hole, and the top folded over it: down at a slant behind, level, and up to the edge again at three fifths of the length.
    let wall = m + w/2, middle = (rear + end) / 2, lower: [(Double, Double)] = [(rear + 0.12, h - 0.45), (rear + 2.35, h - 3.1), (rear + 9.9, h - 3.1), (rear + 12.7, h - 0.62), (end - 0.15, h - 0.62)]
    func fold(_ drop: Double) -> CGPath { let p = CGMutablePath(); p.move(to: CGPoint(x: lower[0].0 - middle - drop, y: h - 0.3 + drop)); for q in lower { p.addLine(to: CGPoint(x: q.0 - middle, y: q.1 - drop)) }; p.addLine(to: CGPoint(x: lower[4].0 - middle + drop, y: h - 0.3 + drop)); p.closeSubpath(); return p }
    func box(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> CGPath { CGPath(rect: CGRect(x: a - middle, y: c, width: b - a, height: d - c), transform: nil) }
    let sheet = box(rear + 0.06, end - 0.06, 0.05, h - 0.35).subtracting(fold(0.16)).subtracting(box(rear + 2.45, rear + 2.72, -1, h)).subtracting(box(rear + 0.62, rear + 1.5, 1.05, 2.6))
    push(NSBezierPath(cgPath: sheet), .bottom, middle: middle, face: wall + 0.24, depth: 0.3, round: 0.05, steel); push(NSBezierPath(cgPath: fold(0)), .bottom, middle: middle, face: wall + 0.38, depth: 0.42, round: 0.08, steel)
    push(NSBezierPath(cgPath: box(rear + 0.66, rear + 1.46, 1.09, 2.56)), .bottom, middle: middle, face: wall + 0.012, depth: 0.05, round: 0, dark)
    part(73.2...74.4, (wall - 0.2)...(wall + 0.45), 1.0, steel, round: 0.08); drop(73.8, wall + 0.4, 2.3, 1.3, 0.55, tin); drop(73.0, m - w/2 - 0.35, 2.2, 1.2, 0.5, tin)
}
