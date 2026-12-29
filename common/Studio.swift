// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// The studio in which the pictures of the boards are made: materials, shapes, the printed layer, light and camera. Each board has a folder of its own, with a `model`.
// SceneKit only makes the triangles; the light of a draft is worked out in Studio.metal, on the graphics processor.

import AppKit
import Metal
import SceneKit
import simd

/// Where the camera stands: degrees above the table and to the right of the front, how many millimetres the picture is wide, and what is in its middle.
struct View { var height: Double, width: Double, middle: SIMD3<Double>, turned = 0.0 }
/// The colours of a board and of what is printed on it, as sRGB from 0 to 1. Green, unless a board says something else.
struct Colours {
    typealias Colour = SIMD3<Double>
    var below = Colour(0.0, 0.36, 0.23), edge = Colour(0.0, 0.42, 0.27)     // the underside, and the coat at the edge
    var mask = Colour(0, 0.47, 0.30), pour = Colour(0.0, 0.52, 0.335), bare = Colour(0.05, 0.62, 0.40), trace = Colour(0.05, 0.57, 0.385)       // the coat over nothing, over a copper area, a place without copper, a line
    var via = Colour(0.08, 0.60, 0.42), hole = Colour(0.02, 0.18, 0.12), print = Colour(0.90, 0.92, 0.90), ring = Colour(1.0, 0.80, 0.33), copper = Colour(0.86, 0.47, 0.12)
    var coat = Colour(0.0, 0.17, 0.066), tint = Colour(0.0, 0.10, 0.045)     // for Blender, as light and not as sRGB: the coat at the edge, and the darker clouds in it
}
struct Board {
    var size: (Double, Double), thickness: Double, foot: Double, corner: Double         // foot: how far it stands above the table
    var holes: [(Double, Double)] = [], plainHoles: [(Double, Double)] = []
    var scale = 1.0         // how many times larger it stands in the studio, which is made for something 85 mm wide: so light, shadow and lens are the same for all
    var ringMetal = 0.55    // the rings of the holes: 1 is bare gold, 0 is resin
    var behind = 1.0        // how strong the light behind is: what flat metal mirrors when the camera stands higher
    var exposure = 1.06     // less for something white, so that its shapes stay
    var close = 0.0         // 1 for something small that is seen from near: more grain in the lid, clearer layers in the edge
    var large: View, small: View            // small: for 16 and 32 points
    var colours = Colours()
    var under: (width: Double, depth: Double, side: Double)? = nil      // what the shadow follows where the bottom is smaller than the whole, and how far it runs out at the sides
    var parts: () -> Void
    var print: (Printer) -> Void = { _ in }
    var printBelow: ((Printer) -> Void)? = nil      // the underside, drawn as one sees it when the board is turned over like a page
    var below: View? = nil                          // a picture of it; the board lies turned over on the table then
}

// MARK: Materials

struct Material { var color: SIMD4<Float>; var numbers: SIMD4<Float>; var extra: SIMD4<Float> }      // linear colour and metal; roughness, grain, light of its own, 1 for the printed board
var materials: [Material] = [], materialNames: [String] = [], colours = Colours()
func linear(_ v: Double) -> Float { Float(v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)) }
func material(_ name: String, _ r: Double, _ g: Double, _ b: Double, metal: Float = 0, rough: Float = 0.5, grain: Float = 0, glow: Float = 0, printed: Bool = false, wave: Float = 0, smudge: Float = 0, layers: Float = 0) -> UInt32 {
    materialNames.append(name); materials.append(Material(color: SIMD4(linear(r), linear(g), linear(b), metal), numbers: SIMD4(rough, grain, glow, printed ? 1 : 0), extra: SIMD4(wave, smudge, layers, 0))); return UInt32(materials.count - 1)
}
let steel = material("steel", 0.815, 0.805, 0.785, metal: 1, rough: 0.21, wave: 0.007, smudge: 0.03), lid = material("lid", 0.83, 0.82, 0.795, metal: 1, rough: 0.27, wave: 0.006, smudge: 0.10)
let can = material("can", 0.79, 0.785, 0.775, metal: 1, rough: 0.23, wave: 0.014, smudge: 0.10), pinMetal = material("pin", 0.84, 0.83, 0.81, metal: 1, rough: 0.20), gold = material("gold", 0.95, 0.74, 0.36, metal: 1, rough: 0.22), tin = material("tin", 0.82, 0.82, 0.82, metal: 1, rough: 0.26)
let board = material("board", colours.below.x, colours.below.y, colours.below.z, rough: 0.30), boardEdge = material("edge", colours.edge.x, colours.edge.y, colours.edge.z, rough: 0.40, layers: 1), printed = material("printed", 1, 1, 1, rough: 0.17, printed: true, wave: 0.004, smudge: 0.25)
let chip = material("chip", 0.10, 0.10, 0.106, rough: 0.42, grain: 0.10, smudge: 0.12), plastic = material("plastic", 0.06, 0.06, 0.065, rough: 0.36, grain: 0.12), dark = material("dark", 0.015, 0.015, 0.017, rough: 0.7), carrier = material("carrier", 0.50, 0.30, 0.13, rough: 0.45)
let blue = material("blue", 0.05, 0.34, 0.86, rough: 0.38), cream = material("cream", 0.90, 0.87, 0.78, rough: 0.42), brown = material("brown", 0.47, 0.35, 0.285, rough: 0.42), body = material("body", 0.68, 0.56, 0.40, rough: 0.42), resistor = material("resistor", 0.055, 0.055, 0.06, rough: 0.30), coil = material("coil", 0.40, 0.41, 0.425, rough: 0.38)
let greenLight = material("greenLight", 0.45, 0.88, 0.32, rough: 0.3, glow: 0.10), amberLight = material("amberLight", 1.0, 0.70, 0.18, rough: 0.3, glow: 0.10), whitePlastic = material("white", 0.88, 0.88, 0.87, rough: 0.4)
/// Globals are made when they are first used; so they always get the same numbers.
func prepareMaterials() { _ = [steel, lid, can, pinMetal, gold, tin, board, boardEdge, printed, chip, plastic, dark, carrier, blue, cream, brown, body, resistor, coil, greenLight, amberLight, whitePlastic] }

// MARK: Triangles

var positions: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], kinds: [UInt32] = []
var waiting: [(SCNGeometry, simd_float4x4, UInt32)] = []
func add(_ g: SCNGeometry, _ m: simd_float4x4, _ kind: UInt32) { waiting.append((g, m, kind)) }
/// SceneKit works out a geometry's triangles only when its changes are flushed.
func read(_ g: SCNGeometry, _ m: simd_float4x4, _ kind: UInt32) {
    func vectors(_ s: SCNGeometrySource) -> [SIMD3<Float>] { s.data.withUnsafeBytes { p in (0..<s.vectorCount).map { i in let o = s.dataOffset + i * s.dataStride; return SIMD3(p.loadUnaligned(fromByteOffset: o, as: Float.self), p.loadUnaligned(fromByteOffset: o + 4, as: Float.self), p.loadUnaligned(fromByteOffset: o + 8, as: Float.self)) } } }
    let v = vectors(g.sources(for: .vertex)[0]), n = vectors(g.sources(for: .normal)[0]), r = simd_float3x3(SIMD3(m.columns.0.x, m.columns.0.y, m.columns.0.z), SIMD3(m.columns.1.x, m.columns.1.y, m.columns.1.z), SIMD3(m.columns.2.x, m.columns.2.y, m.columns.2.z))
    let across = r.inverse.transpose
    for e in g.elements {
        let index: [Int] = e.data.withUnsafeBytes { p in (0..<(p.count / e.bytesPerIndex)).map { e.bytesPerIndex == 1 ? Int(p[$0]) : e.bytesPerIndex == 2 ? Int(p.loadUnaligned(fromByteOffset: $0 * 2, as: UInt16.self)) : Int(p.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self)) } }
        func triangle(_ a: Int, _ b: Int, _ c: Int) { for i in [a, b, c] { let q = m * SIMD4(v[i], 1); positions.append(SIMD3(q.x, q.y, q.z)); normals.append(simd_normalize(across * n[i])) }; kinds.append(kind) }
        switch e.primitiveType {
        case .triangles: for t in 0..<e.primitiveCount { triangle(index[t*3], index[t*3+1], index[t*3+2]) }
        case .triangleStrip: for t in 0..<e.primitiveCount { t % 2 == 0 ? triangle(index[t], index[t+1], index[t+2]) : triangle(index[t+1], index[t], index[t+2]) }
        default: fatalError("other elements")
        }
    }
}
func at(_ x: Double, _ y: Double, _ z: Double, turned: Double = 0) -> simd_float4x4 {
    var m = simd_float4x4(simd_quatf(angle: Float(turned), axis: SIMD3(0, 1, 0))); m.columns.3 = SIMD4(Float(x), Float(y), Float(z), 1); return m
}

// MARK: Shapes, in millimetres from the board's corner at the upper left, seen from above: x to the right, y down

var scale = 1.0, W = 0.0, D = 0.0, T = 0.0, foot = 0.0, corner = 0.0, holes: [(Double, Double)] = [], plainHoles: [(Double, Double)] = []
var top: Double { foot + T }
var taken: [(x: ClosedRange<Double>, y: ClosedRange<Double>)] = []
func part(_ x: ClosedRange<Double>, _ y: ClosedRange<Double>, _ h: Double, _ m: UInt32, round: Double = 0.2, up: Double = 0, turned: Double = 0, segments: Int = 4) {
    if h > 0.1, up < 1 { let more = turned == 0 ? 0 : 1.3; taken.append(((x.lowerBound - more)...(x.upperBound + more), (y.lowerBound - more)...(y.upperBound + more))) }
    let w = x.upperBound - x.lowerBound, d = y.upperBound - y.lowerBound, g = SCNBox(width: w, height: h, length: d, chamferRadius: min(round, w * 0.49, h * 0.49, d * 0.49))
    g.chamferSegmentCount = segments
    add(g, at((x.lowerBound + x.upperBound) / 2 - W/2, top + up + h/2, (y.lowerBound + y.upperBound) / 2 - D/2, turned: turned), m)
}
func rounded(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> NSBezierPath { NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r) }
/// A shape with holes, drawn as one sees it from its front, and pushed back from there. `face` is x (right edge) or y (bottom edge) of the front; `middle` is where 0 of the drawing is.
enum Side { case right, bottom }
func push(_ outline: NSBezierPath, holes: [NSBezierPath] = [], _ side: Side, middle: Double, face: Double, depth: Double, up: Double = 0, round: Double = 0.12, _ m: UInt32) {
    let p = outline.copy() as! NSBezierPath; p.windingRule = .evenOdd; for h in holes { p.append(h) }; p.flatness = 0.008
    let g = SCNShape(path: p, extrusionDepth: depth); g.chamferRadius = round
    var t = simd_float4x4(1); let y = Float(top + up)
    switch side {
    case .right: t.columns = (SIMD4(0, 0, -1, 0), SIMD4(0, 1, 0, 0), SIMD4(1, 0, 0, 0), SIMD4(Float(face - depth/2 - W/2), y, Float(middle - D/2), 1))
    case .bottom: t.columns = (SIMD4(1, 0, 0, 0), SIMD4(0, 1, 0, 0), SIMD4(0, 0, 1, 0), SIMD4(Float(middle - W/2), y, Float(face - depth/2 - D/2), 1))
    }
    add(g, t, m)
}
/// The board itself, with its holes: those for screws have a ring of gold.
func sheet() {
    let p = rounded(-W/2, -D/2, W, D, corner); p.windingRule = .evenOdd; p.flatness = 0.01
    for (x, y) in holes { p.append(NSBezierPath(ovalIn: NSRect(x: x - W/2 - 1.35, y: D/2 - y - 1.35, width: 2.7, height: 2.7))) }
    for (x, y) in plainHoles { p.append(NSBezierPath(ovalIn: NSRect(x: x - W/2 - 1.6, y: D/2 - y - 1.6, width: 3.2, height: 3.2))) }
    let g = SCNShape(path: p, extrusionDepth: T); g.chamferRadius = 0.12
    var t = simd_float4x4(simd_quatf(angle: -.pi/2, axis: SIMD3(1, 0, 0))); t.columns.3 = SIMD4(0, Float(foot + T/2), 0, 1); add(g, t, boardEdge)
    let plane = SCNPlane(width: W - 0.24, height: D - 0.24); var q = simd_float4x4(simd_quatf(angle: -.pi/2, axis: SIMD3(1, 0, 0))); q.columns.3 = SIMD4(0, Float(top + 0.012), 0, 1); add(plane, q, printed)
}
/// What is made in here lies on the underside: in millimetres from the corner at the upper left as one sees it from below, with the board turned over like a page.
func underside(_ make: () -> Void) {
    let start = waiting.count, before = taken, usual = fineness; make(); taken = before; fineness = usual
    let over = simd_float4x4(SIMD4(-1, 0, 0, 0), SIMD4(0, -1, 0, 0), SIMD4(0, 0, 1, 0), SIMD4(0, Float(2 * foot + T), 0, 1)); for i in start..<waiting.count { waiting[i].1 = over * waiting[i].1 }
}
/// What is printed on the underside. Its material is made only for a board that has it, so the others keep their list.
let printedBelow: UInt32 = { let m = material("printedBelow", 1, 1, 1, rough: 0.17, printed: true, wave: 0.004, smudge: 0.25); materials[Int(m)].numbers.w = 2; return m }()
func sheetBelow() { let plane = SCNPlane(width: W - 0.24, height: D - 0.24); var q = simd_float4x4(simd_quatf(angle: -.pi/2, axis: SIMD3(1, 0, 0))); q.columns.3 = SIMD4(0, Float(top + 0.012), 0, 1); add(plane, q, printedBelow) }
/// Turns the finished model over, for its picture from below.
func turnOver() -> Float { let high = positions.map(\.y).max()!; positions = positions.map { SIMD3(-$0.x, high - $0.y, $0.z) }; normals = normals.map { SIMD3(-$0.x, -$0.y, $0.z) }; return high }

/// How many pieces a round form has. Fewer for what is tiny and there in hundreds.
var fineness = 20
/// A drop of solder, or a shallow dome.
func drop(_ x: Double, _ y: Double, _ w: Double, _ d: Double, _ h: Double, _ m: UInt32, up: Double = 0) {
    let g = SCNSphere(radius: 1); g.segmentCount = fineness; var t = at(x - W/2, top + up, y - D/2)
    t.columns.0 *= Float(w / 2); t.columns.1 *= Float(h); t.columns.2 *= Float(d / 2); add(g, t, m)
}

/// Makes the triangles of a board.
func build(_ b: Board) {
    colours = b.colours; prepareMaterials(); scale = b.scale; (W, D) = b.size; T = b.thickness; foot = b.foot; corner = b.corner; holes = b.holes; plainHoles = b.plainHoles
    b.parts(); SCNTransaction.flush(); for (g, m, kind) in waiting { read(g, m, kind) }; if scale != 1 { positions = positions.map { $0 * Float(scale) } }
}

// MARK: What is printed on the board

var k: Double { 40 * scale }
var tw: Int { Int(W * k) }
var th: Int { Int(D * k) }
enum Layer { case mask, pour, bare, trace, via, hole, white, ring, copper }
/// Drawn twice: once for the colours, once for how high each layer lies.
final class Printer {
    let c: CGContext, colour: (Layer) -> CGColor; var seed: UInt64 = 7
    init(_ c: CGContext, _ colour: @escaping (Layer) -> CGColor) { self.c = c; self.colour = colour }
    func shape(_ l: Layer, _ p: [(Double, Double)]) { c.setFillColor(colour(l)); c.addLines(between: p.map { CGPoint(x: $0.0, y: $0.1) }); c.closePath(); c.fillPath() }
    func pen(_ l: Layer, _ width: Double) { c.setStrokeColor(colour(l)); c.setLineWidth(width) }
    func line(_ p: [(Double, Double)]) { c.addLines(between: p.map { CGPoint(x: $0.0, y: $0.1) }); c.strokePath() }
    /// n lines side by side, each so much further.
    func lines(_ n: Int, _ p: [(Double, Double)], _ dx: Double, _ dy: Double) { for i in 0..<n { line(p.map { ($0.0 + dx * Double(i), $0.1 + dy * Double(i)) }) } }
    func random() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 40) / Double(1 << 24) }
    func hole(_ x: Double, _ y: Double) { c.setFillColor(colour(.via)); c.fillEllipse(in: CGRect(x: x - 0.16, y: y - 0.16, width: 0.32, height: 0.32)); c.setFillColor(colour(.hole)); c.fillEllipse(in: CGRect(x: x - 0.075, y: y - 0.075, width: 0.15, height: 0.15)) }
    /// A golden pad with a hole.
    func pad(_ x: Double, _ y: Double) { c.setFillColor(colour(.ring)); c.fill(CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)); c.setFillColor(colour(.hole)); c.fillEllipse(in: CGRect(x: x - 0.45, y: y - 0.45, width: 0.9, height: 0.9)) }
    func outline(_ x: Double, _ y: Double, _ w: Double, _ h: Double) { c.stroke(CGRect(x: x, y: y, width: w, height: h)) }
}
func draw(_ print: (Printer) -> Void, below: Bool = false, _ colour: @escaping (Layer) -> CGColor) -> [UInt8] {
    let holes = below ? holes.map { (W - $0.0, $0.1) } : holes, plainHoles = below ? plainHoles.map { (W - $0.0, $0.1) } : plainHoles
    var pixels = [UInt8](repeating: 0, count: tw * th * 4)
    let c = CGContext(data: &pixels, width: tw, height: th, bitsPerComponent: 8, bytesPerRow: tw * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let rim = below ? 0.16 * k : 0       // so that the sheet on the underside ends within the board's rounded edge and is not seen from above
    c.addPath(CGPath(roundedRect: CGRect(x: rim, y: rim, width: W * k - 2 * rim, height: D * k - 2 * rim), cornerWidth: corner * k - rim, cornerHeight: corner * k - rim, transform: nil)); c.clip()
    c.setFillColor(colour(.mask)); c.fill(CGRect(x: 0, y: 0, width: tw, height: th)); c.translateBy(x: 0, y: D * k); c.scaleBy(x: k, y: -k); c.setLineCap(.round); c.setLineJoin(.round)
    print(Printer(c, colour))
    for (x, y) in holes { c.setFillColor(colour(.ring)); c.fillEllipse(in: CGRect(x: x - 2.85, y: y - 2.85, width: 5.7, height: 5.7)); c.setBlendMode(.clear); c.fillEllipse(in: CGRect(x: x - 1.45, y: y - 1.45, width: 2.9, height: 2.9)); c.setBlendMode(.normal) }
    for (x, y) in plainHoles { c.setBlendMode(.clear); c.fillEllipse(in: CGRect(x: x - 1.7, y: y - 1.7, width: 3.4, height: 3.4)); c.setBlendMode(.normal) }
    return pixels
}
func rgb(_ c: Colours.Colour) -> CGColor { rgb(c.x, c.y, c.z) }
func rgb(_ r: Double, _ g: Double, _ b: Double) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }
func printedColours(_ b: Board, below: Bool = false) -> [UInt8] { draw(below ? b.printBelow! : b.print, below: below) { switch $0 { case .mask: rgb(b.colours.mask); case .pour: rgb(b.colours.pour); case .bare: rgb(b.colours.bare); case .trace: rgb(b.colours.trace); case .via: rgb(b.colours.via); case .hole: rgb(b.colours.hole); case .white: rgb(b.colours.print); case .ring: rgb(b.colours.ring); case .copper: rgb(b.colours.copper) } } }
func printedHeights(_ b: Board, below: Bool = false) -> [UInt8] { draw(below ? b.printBelow! : b.print, below: below) { let h = switch $0 { case .mask, .bare: 0.2; case .pour, .trace: 0.6; case .via: 0.55; case .hole: 0.1; case .white: 0.75; case .ring, .copper: 0.5 }; return rgb(h, h, h) } }

// MARK: Light

/// The model with its materials and cameras, for render_board.py.
func export(_ b: Board, to path: String) throws {
    let pixels = printedColours(b), heights = printedHeights(b); func numbers(_ v: View) -> [Double] { [v.height, v.width, v.middle.x, v.middle.y, v.middle.z, v.turned] }
    // A line of JSON with the sizes, then the blobs one after another: places and normals of each corner, a material for each triangle, colours, heights.
    func data<T>(_ a: [T]) -> Data { a.withUnsafeBytes { Data($0) } }
    let list = zip(materialNames, materials).map { ["name": $0, "color": [$1.color.x, $1.color.y, $1.color.z], "metal": $1.color.w, "rough": $1.numbers.x, "glow": $1.numbers.z] as [String: Any] }
    var head: [String: Any] = ["triangles": kinds.count, "width": tw, "height": th, "board": [W * scale, D * scale], "scale": scale, "foot": foot * scale, "thickness": T * scale, "corner": corner * scale, "ringMetal": b.ringMetal, "behind": b.behind, "exposure": b.exposure, "close": b.close, "coat": [b.colours.coat.x, b.colours.coat.y, b.colours.coat.z], "tint": [b.colours.tint.x, b.colours.tint.y, b.colours.tint.z], "hole": b.holes.first.map { [abs($0.0 - W/2) * scale, abs($0.1 - D/2) * scale] } ?? [0, 0], "under": b.under.map { [$0.width * scale, $0.depth * scale, $0.side * scale] } ?? [], "views": ["large": numbers(b.large), "small": numbers(b.small)].merging(b.below.map { ["below": numbers($0)] } ?? [:]) { $1 }, "materials": list]
    if b.printBelow != nil { head["below"] = true }
    var file = try JSONSerialization.data(withJSONObject: head, options: .sortedKeys); file.append(10)
    file.append(data(positions.flatMap { [$0.x, $0.y, $0.z] })); file.append(data(normals.flatMap { [$0.x, $0.y, $0.z] })); file.append(data(kinds)); file.append(contentsOf: pixels); file.append(contentsOf: heights)
    if b.printBelow != nil { file.append(contentsOf: printedColours(b, below: true)); file.append(contentsOf: printedHeights(b, below: true)) }
    try file.write(to: URL(filePath: path)); print("\(kinds.count) triangles")
}

private func buffer<T>(_ a: [T], _ device: MTLDevice) -> MTLBuffer { a.withUnsafeBytes { device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: .storageModeShared)! } }
/// The graphics processor with the model on it, for drafts.
final class Studio {
    struct Frame { var eye, right, up, forward, board: SIMD4<Float>; var size: SIMD4<UInt32>; var look: SIMD4<Float> }
    let device: MTLDevice, behind: Float, exposure: Double, queue: MTLCommandQueue, pipeline: MTLComputePipelineState, packed: MTLBuffer, packedNormals: MTLBuffer, kindsBuffer: MTLBuffer, materialBuffer: MTLBuffer, world: MTLAccelerationStructure, prints: [MTLTexture], turnedOver: Float
    /// `turnedOver` is how high the model is, if it lies on its back.
    init(_ b: Board, shader: String, turnedOver: Float = 0) throws {
        self.turnedOver = turnedOver
        let pixels = printedColours(b), heights = printedHeights(b)
        behind = Float(b.behind); exposure = b.exposure; device = MTLCreateSystemDefaultDevice()!; queue = device.makeCommandQueue()!; let options = MTLCompileOptions(); options.languageVersion = .version3_1
        let library = try device.makeLibrary(source: String(contentsOf: URL(filePath: shader), encoding: .utf8), options: options); pipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "trace")!)
        packed = buffer(positions.flatMap { [$0.x, $0.y, $0.z] }, device); packedNormals = buffer(normals.flatMap { [$0.x, $0.y, $0.z] }, device); kindsBuffer = buffer(kinds, device); materialBuffer = buffer(materials, device)
        let geometry = MTLAccelerationStructureTriangleGeometryDescriptor(); geometry.vertexBuffer = packed; geometry.vertexStride = 12; geometry.vertexFormat = .float3; geometry.triangleCount = kinds.count; geometry.opaque = true
        let structure = MTLPrimitiveAccelerationStructureDescriptor(); structure.geometryDescriptors = [geometry]
        let sizes = device.accelerationStructureSizes(descriptor: structure); world = device.makeAccelerationStructure(size: sizes.accelerationStructureSize)!
        do { let c = queue.makeCommandBuffer()!, e = c.makeAccelerationStructureCommandEncoder()!; e.build(accelerationStructure: world, descriptor: structure, scratchBuffer: device.makeBuffer(length: sizes.buildScratchBufferSize, options: .storageModePrivate)!, scratchBufferOffset: 0); e.endEncoding(); c.commit(); c.waitUntilCompleted() }
        // colours and heights from above, and the same from below; without an underside of its own those from above again
        let hasBelow = b.printBelow != nil, layers = [pixels, heights, hasBelow ? printedColours(b, below: true) : pixels, hasBelow ? printedHeights(b, below: true) : heights], maker = device
        prints = layers.enumerated().map { i, bytes in
            let t = maker.makeTexture(descriptor: MTLTextureDescriptor.texture2DDescriptor(pixelFormat: i % 2 == 0 ? .rgba8Unorm_srgb : .rgba8Unorm, width: tw, height: th, mipmapped: false))!
            t.replace(region: MTLRegionMake2D(0, 0, tw, th), mipmapLevel: 0, withBytes: bytes, bytesPerRow: tw * 4); return t }
    }
    /// A picture from that place, transparent where there is nothing, over its shadow.
    func picture(_ v: View, side: Int, rounds: Int) -> CGImage {
        let turn = v.turned * .pi / 180, lift = v.height * .pi / 180, middle = SIMD3<Float>(v.middle), span = v.width
        let sum = device.makeBuffer(length: side * side * 16, options: .storageModeShared)!, shade = device.makeBuffer(length: side * side * 8, options: .storageModeShared)!
        memset(sum.contents(), 0, sum.length); memset(shade.contents(), 0, shade.length)
        let far: Float = 520, back = SIMD3<Float>(Float(cos(lift) * sin(turn)), Float(sin(lift)), Float(cos(lift) * cos(turn))), forward = -back, right = simd_normalize(simd_cross(forward, SIMD3(0, 1, 0))), up = simd_cross(right, forward), half = Float(span / 2) / far
        var frame = Frame(eye: SIMD4(middle + back * far, 1), right: SIMD4(right * half, 0), up: SIMD4(up * half, 0), forward: SIMD4(forward, 0), board: SIMD4(Float(W * scale), Float(D * scale), Float(foot * scale), Float(T * scale)), size: SIMD4(UInt32(side), UInt32(side), 0, 0), look: SIMD4(Float(exposure), 0.75, behind, turnedOver))
        for round in 0..<rounds {
            frame.size.z = UInt32(round); let c = queue.makeCommandBuffer()!, e = c.makeComputeCommandEncoder()!
            e.setComputePipelineState(pipeline); e.setBytes(&frame, length: MemoryLayout<Frame>.stride, index: 0); for (i, b) in [packedNormals, kindsBuffer, materialBuffer].enumerated() { e.setBuffer(b, offset: 0, index: i + 1) }
            e.setAccelerationStructure(world, bufferIndex: 4); e.setBuffer(sum, offset: 0, index: 5); e.setBuffer(shade, offset: 0, index: 6); e.setBuffer(packed, offset: 0, index: 7); for (i, t) in prints.enumerated() { e.setTexture(t, index: i) }
            e.dispatchThreads(MTLSize(width: side, height: side, depth: 1), threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1)); e.endEncoding(); c.commit(); c.waitUntilCompleted(); if let error = c.error { fatalError("\(error)") }
        }
        /// Straight up to a bright grey, then softly towards white, so that metal keeps its gradients.
        func encode(_ v: Float) -> Float { let x = max(0, v) * frame.look.x, k: Float = 0.55, z = x < k ? x : k + (1 - k) * (1 - exp(-(x - k) / (1 - k))); return z <= 0.0031308 ? z * 12.92 : 1.055 * pow(z, 1 / 2.4) - 0.055 }
        let light = sum.contents().bindMemory(to: SIMD4<Float>.self, capacity: side * side), dim = shade.contents().bindMemory(to: SIMD2<Float>.self, capacity: side * side)
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        for y in 0..<side { for x in 0..<side { let i = y * side + x, l = light[i] / Float(rounds), cover = min(1, l.w)
            var missing: Float = dim[i].x > 0 ? 1 - dim[i].y / dim[i].x : 0; missing = pow(max(0, missing - 0.02) / 0.98, 1.6)
            let rim = Float(min(x, y, side - 1 - x, side - 1 - y)) / Float(side), shadow = missing * frame.look.y * min(1, rim / 0.06), alpha = cover + (1 - cover) * shadow
            let c = cover > 0 ? SIMD3(encode(l.x / cover * 1.0), encode(l.y / cover), encode(l.z / cover)) * cover : SIMD3(0, 0, 0)
            for (j, v) in [c.x, c.y, c.z, alpha].enumerated() { bytes[i * 4 + j] = UInt8(max(0, min(255, (min(v, alpha) * 255).rounded()))) }
        } }
        let context = CGContext(data: &bytes, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return context.makeImage()!
    }
}
func canvas(_ n: Int) -> CGContext { let c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; c.interpolationQuality = .high; return c }
/// By halves, so that no line gets lost.
func smaller(_ image: CGImage, _ n: Int) -> CGImage { var i = image; while i.width / 2 >= n { let c = canvas(i.width / 2); c.draw(i, in: CGRect(x: 0, y: 0, width: c.width, height: c.width)); i = c.makeImage()! }; return i }
func save(_ image: CGImage, _ path: String) throws { try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: URL(filePath: path)) }

