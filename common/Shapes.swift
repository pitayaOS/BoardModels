// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// Parts that more than one board has.

import AppKit
import SceneKit
import simd

// pins
func pin(_ x: Double, _ y: Double, _ h: Double) {
    let r = 0.32; part((x - r)...(x + r), (y - r)...(y + r), h - 0.6, pinMetal, round: 0.05, segments: 1)
    let tip = SCNPyramid(width: 0.62, height: 0.62, length: 0.62); add(tip, at(x - W/2, top + h - 0.61, y - D/2), pinMetal); drop(x, y, 0.34, 0.34, 0.13, pinMetal, up: h - 0.27)
}
/// A small part with bright ends and a little solder: x and y of its middle, how long, wide and high.
func small(_ x: Double, _ y: Double, _ long: Double, _ wide: Double, _ h: Double, _ m: UInt32, along: Bool, end share: Double = 0.22, turned: Double = 0) {
    let a = along ? long : wide, b = along ? wide : long, end = long * share
    if turned != 0 { part((x - long/2)...(x + long/2), (y - wide/2)...(y + wide/2), h, m, round: 0.05, turned: turned, segments: 1); for s in [-1.0, 1.0] { let ex = x + s * long * 0.4 * cos(turned), ey = y - s * long * 0.4 * sin(turned); part((ex - end/2)...(ex + end/2), (ey - wide/2 - 0.02)...(ey + wide/2 + 0.02), h + 0.04, tin, round: 0.08, turned: turned, segments: 2) }; return }
    part((x - a/2 + (along ? end : 0.03))...(x + a/2 - (along ? end : 0.03)), (y - b/2 + (along ? 0.03 : end))...(y + b/2 - (along ? 0.03 : end)), h, m, round: 0.05, segments: 1)
    for s in [-1.0, 1.0] { let ex = along ? x + s * (long/2 - end/2) : x, ey = along ? y : y + s * (long/2 - end/2), ew = along ? end : wide, ed = along ? wide : end
        part((ex - ew/2)...(ex + ew/2), (ey - ed/2)...(ey + ed/2), h + 0.04, tin, round: min(0.1, h * 0.25), segments: fineness < 20 ? 1 : 2)
        let out = min(0.22, long * 0.12); drop(ex + (along ? s * ew/2 : 0), ey + (along ? 0 : s * ed/2), along ? out * 2 : wide, along ? wide : out * 2, h * 0.6, tin) }
}
/// Legs of a chip along one side.
func legs(_ x: ClosedRange<Double>, _ y: Double, _ n: Int, _ long: Double, _ wide: Double) { for i in 0..<n { let u = x.lowerBound + (Double(i) + 0.5) * (x.upperBound - x.lowerBound) / Double(n); part((u - wide/2)...(u + wide/2), (y - long/2)...(y + long/2), 0.24, tin, round: 0.06, segments: 1) } }
func legs(_ x: Double, _ y: ClosedRange<Double>, _ n: Int, _ long: Double, _ wide: Double) { for i in 0..<n { let v = y.lowerBound + (Double(i) + 0.5) * (y.upperBound - y.lowerBound) / Double(n); part((x - long/2)...(x + long/2), (v - wide/2)...(v + wide/2), 0.24, tin, round: 0.06, segments: 1) } }
func dot(_ x: Double, _ y: Double, _ h: Double, _ size: Double, _ m: UInt32) { let g = SCNCylinder(radius: size / 2, height: 0.02); g.radialSegmentCount = 40; add(g, at(x - W/2, top + h + 0.006, y - D/2), m) }


// A block of four pins, for headers
func block(_ x: Double, _ y: Double) { part((x - 2.48)...(x + 2.48), (y - 2.48)...(y + 2.48), 2.5, plastic, round: 0.45); for a in [-1.27, 1.27] { for b in [-1.27, 1.27] { pin(x + a, y + b, 8.5) } } }

// Flat cable sockets: a cream body with a gap, the brown bar with its wide ends over it, contacts beside the bar, legs at both sides
func flat(_ x: Double, _ y: ClosedRange<Double>, legsAt n: Int) {      // x: the outer side of the bar
    let a = y.lowerBound, b = y.upperBound
    part((x + 1.75)...(x + 3.0), (a + 1.1)...(b - 1.1), 3.0, cream, round: 0.12); part((x + 0.3)...(x + 0.85), (a + 0.5)...(b - 0.5), 2.85, cream, round: 0.1); part((x + 0.8)...(x + 1.8), (a + 0.9)...(b - 0.9), 1.3, cream, round: 0.05)
    for e in [a + 0.75, b - 0.75] { part((x + 1.7)...(x + 3.0), (e - 0.62)...(e + 0.62), 2.75, cream, round: 0.14) }
    let p = NSBezierPath(), w = b - a; for (i, q) in [(0.95, 0.0), (3.15, 0.0), (3.15, 2.05), (1.75, 2.05), (1.75, w - 2.05), (3.15, w - 2.05), (3.15, w), (0.95, w), (0.0, w - 3.4), (0.0, 3.4)].enumerated() { let n = NSPoint(x: x + q.0 - W/2, y: D/2 - a - q.1); i == 0 ? p.move(to: n) : p.line(to: n) }; p.close()
    let g = SCNShape(path: p, extrusionDepth: 0.95); g.chamferRadius = 0.12; var t = simd_float4x4(simd_quatf(angle: -.pi/2, axis: SIMD3(1, 0, 0))); t.columns.3 = SIMD4(0, Float(top + 3.25), 0, 1); add(g, t, brown)
    var q = a + 2.35; while q < b - 2.2 { part((x + 1.95)...(x + 2.25), (q - 0.11)...(q + 0.11), 0.1, dark, round: 0.02, up: 2.93, segments: 1); part((x + 2.45)...(x + 2.7), (q - 0.1)...(q + 0.1), 0.05, gold, round: 0.02, up: 2.98, segments: 1); q += 0.5 }
    for i in 0..<n { let v = a + 1.9 + (Double(i) + 0.5) * (b - a - 3.8) / Double(n); part((x + 2.9)...(x + 3.75), (v - 0.13)...(v + 0.13), 0.28, tin, round: 0.06, segments: 1); drop(x + 3.65, v, 0.75, 0.42, 0.2, tin); part((x - 0.35)...(x + 0.4), (v - 0.13 + 0.35)...(v + 0.13 + 0.35), 0.28, tin, round: 0.06, segments: 1); drop(x - 0.25, v + 0.35, 0.6, 0.42, 0.2, tin) }
}

// Cream sockets, open above
func plug(_ x: ClosedRange<Double>, _ y: ClosedRange<Double>, _ h: Double, contacts: Int, along: Bool) {
    let w = 0.6, a = x.upperBound - x.lowerBound, b = y.upperBound - y.lowerBound, ring = rounded(-a/2, -b/2, a, b, 0.14); ring.windingRule = .evenOdd; ring.append(rounded(-a/2 + w, -b/2 + w, a - 2*w, b - 2*w, 0.1)); ring.flatness = 0.008
    let g = SCNShape(path: ring, extrusionDepth: h); g.chamferRadius = 0.12; var t = simd_float4x4(simd_quatf(angle: -.pi/2, axis: SIMD3(1, 0, 0))); t.columns.3 = SIMD4(Float((x.lowerBound + x.upperBound - W)/2), Float(top + h/2), Float((y.lowerBound + y.upperBound - D)/2), 1); add(g, t, cream)
    part((x.lowerBound + w - 0.05)...(x.upperBound - w + 0.05), (y.lowerBound + w - 0.05)...(y.upperBound - w + 0.05), 0.8, cream, round: 0.03)
    for i in 0..<contacts { let f = (Double(i) + 0.5) / Double(contacts), cx = along ? x.lowerBound + 0.9 + f * (x.upperBound - x.lowerBound - 1.8) : (x.lowerBound + x.upperBound)/2, cy = along ? (y.lowerBound + y.upperBound)/2 : y.lowerBound + 0.9 + f * (y.upperBound - y.lowerBound - 1.8)
        part((cx - 0.15)...(cx + 0.15), (cy - 0.15)...(cy + 0.15), h - 0.7, tin, round: 0.04, segments: 1)
        if along { part((cx - 0.16)...(cx + 0.16), (y.lowerBound - 1.1)...(y.lowerBound + 0.1), 0.3, tin, round: 0.06); drop(cx, y.lowerBound - 0.9, 0.55, 0.9, 0.25, tin) } else { part((x.upperBound - 0.1)...(x.upperBound + 1.0), (cy - 0.16)...(cy + 0.16), 0.3, tin, round: 0.06); drop(x.upperBound + 0.85, cy, 0.9, 0.55, 0.25, tin) } }
    if along { for e in [x.lowerBound - 0.15, x.upperBound + 0.15] { part((e - 0.18)...(e + 0.18), (y.upperBound - 1.9)...(y.upperBound - 0.8), 0.9, tin, round: 0.1); drop(e, y.upperBound - 1.3, 0.8, 1.5, 0.35, tin) } } else { for e in [y.lowerBound - 0.12, y.upperBound + 0.12] { drop(x.lowerBound + 1.2, e, 1.4, 0.7, 0.35, tin) } }
}

// MARK: Surfaces between rings

/// Rings of points, one after another, joined to a surface; smooth where neighbours meet at less than 40 degrees. A ring's points run the same way as seen from outside the last ring. nil leaves the strip after that point of the ring open.
func loft(_ rings: [[SIMD3<Double>]], _ kind: UInt32, closeStart: Bool = false, closeEnd: Bool = false, open: (Int, Int) -> Bool = { _, _ in false }) {
    let n = rings[0].count; var v = rings.flatMap { $0 }, faces: [(Int, Int, Int)] = []
    for r in 0..<(rings.count - 1) { for i in 0..<n where !open(r, i) { let j = (i + 1) % n, a = r * n; faces.append((a + i, a + j, a + n + j)); faces.append((a + i, a + n + j, a + n + i)) } }
    if closeStart { v.append(rings[0].reduce(.zero, +) / Double(n)); let c = v.count - 1; for i in 0..<n { faces.append((c, (i + 1) % n, i)) } }
    if closeEnd { v.append(rings.last!.reduce(.zero, +) / Double(n)); let c = v.count - 1, a = (rings.count - 1) * n; for i in 0..<n { faces.append((c, a + i, a + (i + 1) % n)) } }
    let big = faces.map { simd_cross(v[$0.1] - v[$0.0], v[$0.2] - v[$0.0]) }; var at = [[Int]](repeating: [], count: v.count)
    for (i, f) in faces.enumerated() where simd_length(big[i]) > 1e-9 { for q in [f.0, f.1, f.2] { at[q].append(i) } }
    var points: [SCNVector3] = [], across: [SCNVector3] = []
    for (i, f) in faces.enumerated() where simd_length(big[i]) > 1e-9 { let own = simd_normalize(big[i]); for q in [f.0, f.1, f.2] {
        let sum = at[q].reduce(SIMD3<Double>.zero) { simd_dot(simd_normalize(big[$1]), own) > 0.766 ? $0 + big[$1] : $0 }, m = simd_normalize(sum); points.append(SCNVector3(v[q].x, v[q].y, v[q].z)); across.append(SCNVector3(m.x, m.y, m.z)) } }
    add(SCNGeometry(sources: [SCNGeometrySource(vertices: points), SCNGeometrySource(normals: across)], elements: [SCNGeometryElement(indices: (0..<UInt32(points.count)).map { $0 }, primitiveType: .triangles)]), matrix_identity_float4x4, kind)
}
/// A rounded rectangle against the clock as seen from above: x to the right, z towards us. `marks` are places on the edge towards us that get a point of their own.
func outline(_ x: ClosedRange<Double>, _ z: ClosedRange<Double>, _ r: Double, steps: Int = 10, marks: [Double] = []) -> [SIMD2<Double>] {
    var p: [SIMD2<Double>] = []
    for (cx, cz, from) in [(x.lowerBound + r, z.upperBound - r, 180.0), (x.upperBound - r, z.upperBound - r, 270.0), (x.upperBound - r, z.lowerBound + r, 0.0), (x.lowerBound + r, z.lowerBound + r, 90.0)] {
        for i in 0...steps { let a = (from + 90 * Double(i) / Double(steps)) * .pi / 180; p.append(SIMD2(cx + r * cos(a), cz - r * sin(a))) }
        if from == 180 { for m in marks { p.append(SIMD2(m, z.upperBound)) } }
    }
    return p
}
