// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// The model as a .usdz, for Quick Look and for other programs: in real size, in metres, y up, with simple surfaces.
// It is written as text here, and packed by macOS's own usdcat and usdzip.

import AppKit
import simd

private func run(_ tool: String, _ words: [String], in folder: URL) throws {
    let p = Process(); p.executableURL = URL(filePath: "/usr/bin/\(tool)"); p.arguments = words; p.currentDirectoryURL = folder; try p.run(); p.waitUntilExit()
    if p.terminationStatus != 0 { print("\(tool) failed"); exit(1) }
}
/// Corners with the same place and the same normal become one.
private struct Corner: Hashable { var place, normal: SIMD3<Int32> }
/// The outside only: a triangle whose corners run the other way round than its normals say is turned.
private func surface(_ kind: Int, to millimetres: Float, floor: Float) -> (places: [SIMD3<Float>], normals: [SIMD3<Float>], triangles: [Int32]) {
    var numbers: [Corner: Int32] = [:], places: [SIMD3<Float>] = [], turned: [SIMD3<Float>] = [], triangles: [Int32] = []
    for t in kinds.indices where Int(kinds[t]) == kind {
        var three: [Int32] = []
        for i in (t * 3)..<(t * 3 + 3) {
            let place = (positions[i] - SIMD3(0, floor, 0)) * millimetres, corner = Corner(place: SIMD3<Int32>(place * 10_000, rounding: .toNearestOrEven), normal: SIMD3<Int32>(normals[i] * 1000, rounding: .toNearestOrEven))
            if let known = numbers[corner] { three.append(known) } else { let new = Int32(places.count); numbers[corner] = new; places.append(place); turned.append(normals[i]); three.append(new) }
        }
        let (a, b, c) = (places[Int(three[0])], places[Int(three[1])], places[Int(three[2])]), across = simd_cross(b - a, c - a)
        if simd_length(across) < 1e-9 { continue }       // nothing to see
        if simd_dot(across, normals[t * 3] + normals[t * 3 + 1] + normals[t * 3 + 2]) < 0 { three.swapAt(1, 2) }
        triangles += three
    }
    return (places, turned, triangles)
}

func writeUSDZ(_ b: Board, name: String, to path: String) throws {
    let folder = URL(filePath: NSTemporaryDirectory()).appending(path: "board-usd-\(UUID().uuidString)"), files = FileManager.default
    try files.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? files.removeItem(at: folder) }
    let millimetres = Float(1 / scale), floor = positions.map(\.y).min()!
    func list(_ a: [SIMD3<Float>], _ digits: Double, _ share: Double) -> String { a.map { v in "(" + [v.x, v.y, v.z].map { "\((Double($0) * share * digits).rounded() / digits)" }.joined(separator: ", ") + ")" }.joined(separator: ", ") }
    var text = """
        #usda 1.0
        (
            defaultPrim = "\(name)"
            doc = "A model of our own. Copyright 2026 Alex Garcia, CC BY 4.0, https://github.com/pitayaOS/BoardModels"
            metersPerUnit = 1
            upAxis = "Y"
        )

        def Xform "\(name)" (
            kind = "component"
        )
        {

        """
    var used: [Int] = [], count = 0
    for kind in materials.indices {
        let s = surface(kind, to: millimetres, floor: floor); if s.triangles.isEmpty { continue }
        used.append(kind); count += s.triangles.count / 3
        let low = s.places.reduce(s.places[0], simd_min), high = s.places.reduce(s.places[0], simd_max), isPrinted = materials[kind].numbers.w >= 1, side: Float = materials[kind].numbers.w == 2 ? -1 : 1
        text += """
                def Mesh "\(materialNames[kind])" (
                    prepend apiSchemas = ["MaterialBindingAPI"]
                )
                {
                    uniform bool doubleSided = 0
                    float3[] extent = [\(list([low, high], 1e7, 0.001))]
                    int[] faceVertexCounts = [\(Array(repeating: "3", count: s.triangles.count / 3).joined(separator: ", "))]
                    int[] faceVertexIndices = [\(s.triangles.map(String.init).joined(separator: ", "))]
                    rel material:binding = </\(name)/Materials/\(materialNames[kind])>
                    normal3f[] normals = [\(list(s.normals, 1e4, 1))] (
                        interpolation = "vertex"
                    )
                    point3f[] points = [\(list(s.places, 1e7, 0.001))]
                    uniform token subdivisionScheme = "none"

            """
        if isPrinted {
            text += "            texCoord2f[] primvars:st = [\(s.places.map { "(\((side * $0.x / Float(W) + 0.5)), \(0.5 - $0.z / Float(D)))" }.joined(separator: ", "))] (\n                interpolation = \"vertex\"\n            )\n"
        }
        text += "        }\n\n"
    }
    text += "    def Scope \"Materials\"\n    {\n"
    for kind in used {
        let m = materials[kind], name_ = materialNames[kind], here = "/\(name)/Materials/\(name_)", colour = m.color, glow = min(m.numbers.z, 1)
        // Metal is only half metal here: whole metal shows nothing but its surroundings, and in Quick Look those are dark above, so every lid would be black.
        func three(_ v: SIMD4<Float>, _ share: Float) -> String { "(\(v.x * share), \(v.y * share), \(v.z * share))" }
        text += "        def Material \"\(name_)\"\n        {\n            token outputs:surface.connect = <\(here)/Surface.outputs:surface>\n\n            def Shader \"Surface\"\n            {\n                uniform token info:id = \"UsdPreviewSurface\"\n"
        if m.numbers.w >= 1 {
            text += "                color3f inputs:diffuseColor.connect = <\(here)/Printed.outputs:rgb>\n                float inputs:opacity.connect = <\(here)/Printed.outputs:a>\n                float inputs:opacityThreshold = 0.5\n                float inputs:clearcoat = 0.6\n                float inputs:clearcoatRoughness = 0.1\n                float inputs:roughness = 0.42\n"
        } else {
            text += "                color3f inputs:diffuseColor = \(three(colour, 1))\n                float inputs:roughness = \(colour.w == 1 ? max(m.numbers.x, 0.35) : m.numbers.x)\n"
            if name_ == "clear" { text += "                float inputs:opacity = 0.35\n" }
            if glow > 0 { text += "                color3f inputs:emissiveColor = \(three(colour, glow))\n" }
        }
        text += "                float inputs:metallic = \(colour.w * 0.5)\n                token outputs:surface\n            }\n"
        if m.numbers.w >= 1 {
            text += """

                            def Shader "Place"
                            {
                                uniform token info:id = "UsdPrimvarReader_float2"
                                string inputs:varname = "st"
                                float2 outputs:result
                            }

                            def Shader "Printed"
                            {
                                uniform token info:id = "UsdUVTexture"
                                asset inputs:file = @\(m.numbers.w == 2 ? "printed-below" : "printed").png@
                                token inputs:sourceColorSpace = "sRGB"
                                float2 inputs:st.connect = <\(here)/Place.outputs:result>
                                token inputs:wrapS = "clamp"
                                token inputs:wrapT = "clamp"
                                float outputs:a
                                float3 outputs:rgb
                            }

                """
        }
        text += "        }\n\n"
    }
    text += "    }\n}\n"
    try text.write(to: folder.appending(path: "model.usda"), atomically: true, encoding: .utf8)
    var packed = ["model.usdc"]
    for (number, name) in [(1, "printed.png"), (2, "printed-below.png")] where used.contains(where: { materials[$0].numbers.w == Float(number) }) {
        var pixels = printedColours(b, below: number == 2)
        let picture = pixels.withUnsafeMutableBytes { p in CGContext(data: p.baseAddress, width: tw, height: th, bitsPerComponent: 8, bytesPerRow: tw * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()! }
        try save(picture, folder.appending(path: name).path); packed.append(name)
    }
    try run("usdcat", ["-o", "model.usdc", "model.usda"], in: folder)
    let target = URL(filePath: path); try? files.removeItem(at: target)
    try run("usdzip", ["model.usdz"] + packed, in: folder)
    try files.moveItem(at: folder.appending(path: "model.usdz"), to: target)
    print("\(count) triangles in \(used.count) surfaces, \((positions.map(\.x).max()! - positions.map(\.x).min()!) * millimetres) x \((positions.map(\.z).max()! - positions.map(\.z).min()!) * millimetres) x \((positions.map(\.y).max()! - floor) * millimetres) mm")
}
