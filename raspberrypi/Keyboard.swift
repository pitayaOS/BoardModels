// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// What the Raspberry Pi 500 and 500+ share: the case that leans forward on its feet, keys, and the row of sockets in the back, which is the same for both.
// Seen from behind: x to the right, the back of the case towards us. Everything on the case's top is given in the top's own plane: x, how far from the back edge, how high above the plate.

import AppKit
import SceneKit
import simd

let caseWhite = material("case", 0.885, 0.885, 0.88, rough: 0.42, smudge: 0.08), keyWhite = material("key", 0.905, 0.905, 0.90, rough: 0.36, smudge: 0.06), seam = material("seam", 0.42, 0.42, 0.42, rough: 0.6), rubber = material("rubber", 0.20, 0.20, 0.205, rough: 0.7), gap = material("gap", 0.60, 0.60, 0.60, rough: 0.6)
/// Globals are made when they are first used: always in this order, and only for a keyboard.
func prepareKeyboard() { _ = [caseWhite, keyWhite, seam, rubber, gap] }

// MARK: The case

struct Case {
    var lean: Double                    // degrees that the top leans towards the user
    var back: Double                    // how high the plate's back edge is above the table
    var base: Double, inset: Double     // the bottom: how high, how much narrower at each side
    var rim: Double, seamAt: Double, edge: Double      // the upright edge: how high in all, where its seam is, how much its top is broken
    var corner = 8.0, lowCorner: Double
    var cut: (top: ClosedRange<Double>, bottom: Double, height: Double)     // the recess for the sockets: its upper edge, how far its lower corners are from the middle, how high above the bottom
}
var shell = Case(lean: 0, back: 0, base: 0, inset: 0, rim: 0, seamAt: 0, edge: 0, lowCorner: 0, cut: (0...0, 0, 0))
/// From the top's plane into the room.
func onTop(_ x: Double, _ fromBack: Double, _ high: Double) -> SIMD3<Double> { let a = shell.lean * .pi / 180; return SIMD3(x, shell.back + high * cos(a) - fromBack * sin(a), D/2 - fromBack * cos(a) - high * sin(a)) }
/// What is made in here as if the top were level, its back edge at the back of the board, leans with the top.
func leaning(_ make: () -> Void) {
    let start = waiting.count; make(); let a = Float(shell.lean * .pi / 180)
    var out = matrix_identity_float4x4, turn = simd_float4x4(simd_quatf(angle: -a, axis: SIMD3(1, 0, 0))), back = matrix_identity_float4x4; out.columns.3 = SIMD4(0, 0, Float(-D/2), 1); back.columns.3 = SIMD4(0, Float(shell.back), Float(D/2), 1)
    turn = back * turn * out; for i in start..<waiting.count { waiting[i].1 = turn * waiting[i].1 }
}
/// Where the upright wall in the back stands, and how high it reaches.
var wallFace: Double { onTop(0, 0, -shell.seamAt - 0.35).z + D/2 }
var wallTop: Double { onTop(0, 0, -shell.seamAt - 0.35).y }

func makeCase(_ c: Case) {
    shell = c; let b = c.cut.bottom, w = W/2
    func ring(_ inset: Double, _ high: Double) -> [SIMD3<Double>] { outline((-w + inset)...(w - inset), inset...(D - inset), max(0.5, c.corner - inset), marks: [-b, b]).map { onTop($0.x, D - $0.y, high) } }
    // plate, broken edge, upright edge down to the seam
    loft([ring(0.7, -c.seamAt), ring(0.12, -c.seamAt), ring(0, -c.seamAt + 0.12), ring(0, -c.edge), ring(c.edge * 0.32, -c.edge * 0.45), ring(c.edge * 0.95, -c.edge * 0.06), ring(c.edge * 1.3, 0)], caseWhite, closeEnd: true)
    loft([ring(0.28, -c.seamAt - 0.5), ring(0.28, -c.seamAt + 0.1)], seam)
    // below it: upright at the sides, then slanting in to the bottom; at the back one upright wall, open where the sockets are
    let low = outline((-w + c.inset)...(w - c.inset), 7.0...(wallFace), c.lowCorner, marks: [-b, b]).map { SIMD3($0.x, c.base, $0.y - D/2) }
    func upright(_ r: [SIMD3<Double>], _ high: Double) -> [SIMD3<Double>] { let off = (c.seamAt + 0.35 + high) * sin(c.lean * .pi / 180); return r.map { SIMD3($0.x, $0.y, $0.z + off * min(1, max(0, $0.z / (D/2 - 10)))) } }        // at the back it stands upright though the edge above it leans
    let first = ring(0, -c.seamAt - 0.35)
    let lowIn = outline((-w + c.inset + 0.7)...(w - c.inset - 0.7), 7.7...(wallFace - 0.7), max(1, c.lowCorner - 0.7), marks: [-b, b]).map { SIMD3($0.x, c.base, $0.y - D/2) }
    let lowUp = zip(low, upright(ring(0, -c.rim), -c.rim)).map { l, s in l + (s - l) * 0.04 }
    let openAt = 10       // the strip after the last point of the first corner goes to the first mark, the next one from mark to mark
    let lip = ring(0.7, -c.seamAt - 0.35)        // turned in behind the seam, or one could look into the case there
    loft([lowIn, lowUp, upright(ring(0, -c.rim), -c.rim), first, lip], caseWhite, closeStart: true) { _, i in i == openAt + 1 }

    // the wall round the recess, and the recess itself with an opening for each socket
    let face = wallFace, bottom = c.base, h = wallTop - bottom, t = c.cut, path = NSBezierPath(); path.move(to: NSPoint(x: -b, y: 0)); path.line(to: NSPoint(x: -b, y: h)); path.line(to: NSPoint(x: b, y: h)); path.line(to: NSPoint(x: b, y: 0))
    let q: [(Double, Double)] = [(b, 0), (t.top.upperBound, t.height), (t.top.lowerBound, t.height), (-b, 0)]
    path.appendArc(from: NSPoint(x: q[1].0, y: q[1].1), to: NSPoint(x: q[2].0, y: q[2].1), radius: 3); path.appendArc(from: NSPoint(x: q[2].0, y: q[2].1), to: NSPoint(x: q[3].0, y: q[3].1), radius: 3); path.close(); path.flatness = 0.01
    push(path, .bottom, middle: W/2, face: face, depth: 2.2, up: bottom, round: 0, caseWhite)
    push(rounded(-b - 4, 0, 2*b + 8, t.height + 2, 0.1), holes: openings(), .bottom, middle: W/2, face: face - 1.1, depth: 1.6, up: bottom, round: 0.12, caseWhite)
    push(rounded(-b, 0.2, 2*b, t.height + 1, 0.1), .bottom, middle: W/2, face: face - 16, depth: 0.5, up: bottom, round: 0, dark)
    push(rounded(-b, 0.01, 2*b, 0.4, 0.1), .bottom, middle: W/2, face: face - 0.69, depth: 15.9, up: bottom, round: 0, caseWhite)
    sockets(face: face - 1.5, up: bottom)
}

// MARK: The sockets, in millimetres from the middle and above the bottom of the case; measured in the picture of the back

let usbAt = [-82.2, -64.8, -47.4], cardAt = -31.7, powerAt = -16.7, screensAt = [-2.0, 11.4], headerAt = 17.9...77.2, networkAt = 88.5
func hdmiShape(_ m: Double, _ y: Double, _ e: Double) -> NSBezierPath { let p = NSBezierPath(), w = 3.25 + e, c = 2.35 + e, q = [NSPoint(x: m - w, y: y + 3.05 + e), NSPoint(x: m + w, y: y + 3.05 + e), NSPoint(x: m + w, y: y + 1.15), NSPoint(x: m + c, y: y - e), NSPoint(x: m - c, y: y - e), NSPoint(x: m - w, y: y + 1.15)]
    p.move(to: NSPoint(x: m, y: y + 3.05 + e)); for i in 1...6 { p.appendArc(from: q[i % 6], to: q[(i + 1) % 6], radius: 0.4) }; p.close(); return p }
let cardSlot = rounded(cardAt - 6.1, 5.9, 12.2, 1.5, 0.4)
func openings() -> [NSBezierPath] {
    var o = usbAt.map { rounded($0 - 6.95, 6.6, 13.9, 6.6, 0.5) } + screensAt.map { hdmiShape($0, 5.75, 0.55) }
    o += [rounded(powerAt - 4.95, 5.75, 9.9, 4.1, 2.0), rounded(headerAt.lowerBound, 5.7, 59.3, 9.6, 0.3), rounded(networkAt - 8.5, 2.9, 17, 12.4, 0.4)]
    o.append(NSBezierPath(cgPath: cardSlot.cgPath.union(CGPath(ellipseIn: CGRect(x: cardAt - 3.4, y: 3.9, width: 6.8, height: 5.6), transform: nil))))
    return o
}
func sockets(face: Double, up: Double) {
    func front(_ p: NSBezierPath, _ holes: [NSBezierPath] = [], back: Double = 0, depth: Double, round: Double = 0.08, _ m: UInt32) { push(p, holes: holes, .bottom, middle: W/2, face: face - back, depth: depth, up: up, round: round, m) }
    for (i, m) in usbAt.enumerated() { let inside = i == 0 ? cream : blue
        front(rounded(m - 6.75, 6.8, 13.5, 6.2, 0.4), [rounded(m - 6.3, 7.25, 12.6, 5.3, 0.3)], back: 0.1, depth: 12, steel); front(rounded(m - 6.3, 7.25, 12.6, 5.3, 0.3), back: 9.5, depth: 0.4, round: 0.05, dark)
        front(rounded(m - 5.55, 10.1, 11.1, 1.95, 0.2), back: 1.0, depth: 8.6, round: 0.15, inside)
        for u in [-3.5, -1.0, 1.0, 3.5] { front(rounded(m + u - 0.5, 10.02, 1.0, 0.1, 0.02), back: 1.5, depth: 6, round: 0.02, gold) }; for s in [-1.0, 1.0] { front(rounded(m + s * 3.0 - 0.9, 7.2, 1.8, 0.5, 0.05), back: 1.2, depth: 4, round: 0.05, steel) } }
    // the slot of the card in a hollow for the thumb
    front(NSBezierPath(cgPath: CGPath(ellipseIn: CGRect(x: cardAt - 3.7, y: 3.6, width: 7.4, height: 6.2), transform: nil).subtracting(cardSlot.cgPath)), back: 0.6, depth: 0.8, round: 0.05, caseWhite); front(rounded(cardAt - 5.9, 6.95, 11.8, 0.3, 0.1), back: 0.8, depth: 9, round: 0.05, steel)
    front(rounded(powerAt - 4.47, 6.1, 8.94, 3.3, 1.55), [rounded(powerAt - 4.15, 6.42, 8.3, 2.66, 1.28)], depth: 7.4, steel); front(rounded(powerAt - 4.2, 6.3, 8.4, 2.8, 1.3), back: 6.6, depth: 0.5, round: 0.05, dark); front(rounded(powerAt - 3.35, 7.4, 6.7, 0.7, 0.2), back: 0.7, depth: 5, round: 0.1, plastic)
    for m in screensAt { front(hdmiShape(m, 5.8, 0.12), [hdmiShape(m, 5.8, -0.24)], depth: 7.4, steel); front(hdmiShape(m, 5.8, -0.1), back: 5.8, depth: 0.5, round: 0.05, dark); front(rounded(m - 2.1, 7.2, 4.2, 0.62, 0.15), back: 0.7, depth: 5, plastic) }
    // the header lies: a black frame, and two rows of pins that point at us
    let a = headerAt.lowerBound, w = headerAt.upperBound - a
    front(rounded(a + 0.15, 5.85, w - 0.3, 9.3, 0.25), [rounded(a + 1.0, 6.75, w - 2.0, 7.5, 0.2)], back: 0.1, depth: 10, plastic); front(rounded(a + 0.6, 6.3, w - 1.2, 8.4, 0.2), back: 8.4, depth: 0.6, round: 0.05, plastic)
    for i in 0..<20 { let x = (headerAt.lowerBound + headerAt.upperBound) / 2 + (Double(i) - 9.5) * 2.54; for y in [9.23, 11.77] { front(rounded(x - 0.32, y - 0.32, 0.64, 0.64, 0.05), back: 2.2, depth: 6.4, round: 0.16, gold) } }
    // network, the other way up than on the Pi 5: the notch for the clip at the top, contacts at the bottom
    let n = networkAt, hole = NSBezierPath(), y = 3.0, q: [(Double, Double)] = [(-5.9, 1.6), (5.9, 1.6), (5.9, 7.9), (3.1, 7.9), (3.1, 9.2), (1.75, 9.2), (1.75, 10.6), (-1.75, 10.6), (-1.75, 9.2), (-3.1, 9.2), (-3.1, 7.9), (-5.9, 7.9)]
    hole.move(to: NSPoint(x: n, y: y + 1.6)); for i in 1...12 { let a = q[i % 12], b = q[(i + 1) % 12]; hole.appendArc(from: NSPoint(x: n + a.0, y: y + a.1), to: NSPoint(x: n + b.0, y: y + b.1), radius: 0.16) }; hole.close()
    front(rounded(n - 8.35, y, 16.7, 12.2, 0.35), [rounded(n - 6.7, y + 0.8, 13.4, 10.6, 0.25)], depth: 14, round: 0.12, steel); front(rounded(n - 6.75, y + 0.75, 13.5, 10.7, 0.3), [hole], back: 0.3, depth: 13, round: 0.1, plastic); front(rounded(n - 6.6, y + 0.8, 13.2, 10.6, 0.3), back: 12, depth: 0.5, round: 0.05, dark)
    for i in 0..<8 { let u = n - 3.57 + Double(i) * 1.02; front(rounded(u - 0.17, y + 2.9, 0.34, 0.3, 0.06), back: 3.0, depth: 6, round: 0.04, gold) }
}

// MARK: Keys

/// A key's cap: `foot` is its lower outline, which slopes in towards a top that may be hollow from left to right, as the finger lies in it.
func cap(_ x: ClosedRange<Double>, _ fromBack: ClosedRange<Double>, from low: Double, to high: Double, slope: Double, round r: Double, corner: Double, hollow: Double) {
    let cx = (x.lowerBound + x.upperBound) / 2, cz = (fromBack.lowerBound + fromBack.upperBound) / 2, w = (x.upperBound - x.lowerBound) / 2, d = (fromBack.upperBound - fromBack.lowerBound) / 2
    func ring(_ inset: Double, _ y: Double, _ share: Double, _ size: Double = 1) -> [SIMD3<Double>] { outline((-w + inset)...(w - inset), (-d + inset)...(d - inset), max(0.3, corner - inset * 0.4), steps: 7, marks: (1..<8).map { (-1 + Double($0) / 4) * (w - corner) }).map { p in
        let u = p * size, e = u.x / (w - slope); return onTop(cx + u.x, cz - u.y, y - hollow * share * max(0, 1 - e * e)) } }
    var rings = [ring(0.25, low, 0), ring(0, low + 0.2, 0), ring(slope * 0.86, high - r, 0.85)]
    for i in 1...5 { let a = Double(i) / 5 * .pi / 2; rings.append(ring(slope * 0.86 + r * (1 - cos(a)), high - r + r * sin(a), 0.85 + 0.15 * sin(a))) }
    for s in [0.8, 0.55, 0.3, 0.1] { rings.append(ring(slope * 0.86 + r, high, 1, s)) }
    loft(rings, keyWhite, closeStart: true, closeEnd: true)
}
/// Four of rubber.
func feet(_ x: Double, _ h: Double) { for s in [-1.0, 1.0] { for z in [12.0, 104.0] { part((W/2 + s * x - 16.5)...(W/2 + s * x + 16.5), (D - z - 4)...(D - z + 4), h, rubber, round: 0.5) } } }
