// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// The processor that the Raspberry Pi 5 and the Compute Module 5 have.

import AppKit
import SceneKit
import simd

/// The processor: its brown carrier and its lid.
func processor(_ x: Double, _ y: Double) {
    part((x - 8.45)...(x + 8.45), (y - 8.55)...(y + 8.55), 0.95, carrier, round: 0.04)
    do {    // the lid: a flange in front and behind, a soft step, and the raised middle over the whole width
        let p = NSBezierPath(), low = 1.76, high = 2.02; p.move(to: NSPoint(x: -8.3, y: 0.95))
        p.line(to: NSPoint(x: -8.3, y: low)); p.line(to: NSPoint(x: -6.7, y: low)); p.curve(to: NSPoint(x: -4.7, y: high), controlPoint1: NSPoint(x: -6.03, y: low), controlPoint2: NSPoint(x: -5.37, y: high))
        p.line(to: NSPoint(x: 4.7, y: high)); p.curve(to: NSPoint(x: 6.7, y: low), controlPoint1: NSPoint(x: 5.37, y: high), controlPoint2: NSPoint(x: 6.03, y: low)); p.line(to: NSPoint(x: 8.3, y: low)); p.line(to: NSPoint(x: 8.3, y: 0.95)); p.close()
        push(p, .right, middle: y, face: x + 8.2, depth: 16.4, round: 0.1, lid)
    }
    dot(x - 7.45, y - 7.4, 1.76, 0.95, plastic)
}
