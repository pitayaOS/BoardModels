// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// Raspberry Pi 5, seen from the side of the HDMI sockets.

import AppKit
import SceneKit
import simd

let model = Board(size: (85, 56), thickness: 1.4, foot: 1, corner: 3, holes: [(3.5, 3.5), (61.5, 3.5), (3.5, 52.5), (61.5, 52.5)], plainHoles: [(61.5, 9.6), (3.5, 46.25)],
    large: View(height: 15, width: 120, middle: SIMD3(2.2, 9.5, 0)), small: View(height: 48, width: 101, middle: SIMD3(2.2, 3, 0)), parts: pi5Parts, print: pi5Print,
    printBelow: pi5PrintBelow, below: View(height: 48, width: 104, middle: SIMD3(-1.5, 14.5, 0)))

func pi5Parts() {
    sheet()
    // Every place below was measured in photos of a real board, to about 0.2 mm; "estimated" says where they were too coarse for that.

    for i in 0..<10 { block(32.5 - 22.86 + Double(i) * 5.08, 3.5) }
    block(61.4, 46.8)

    // Radio, memory, processor, RP1
    part(6.9...17.7, 6.75...19.9, 1.5, can, round: 0.12); part(7.15...17.45, 7.0...19.65, 0.14, can, round: 0.06, up: 1.42)
    part(25.85...40.45, 11.9...21.8, 1.0, chip, round: 0.08); dot(39.4, 12.75, 1.0, 0.75, coil)
    processor(33.05, 33.35)
    part(52.65...64.35, 15.25...27.0, 1.1, chip, round: 0.1); dot(53.35, 15.95, 1.1, 0.5, coil)

    // Network: its chip stands on a corner; crystal, two small chips
    do {
        let x = 63.86, y = 32.6, a = 2.6; part((x - a)...(x + a), (y - a)...(y + a), 0.85, chip, round: 0.08, turned: .pi/4); dot(61.2, 32.7, 0.85, 0.6, coil)
        for side in 0..<4 { for i in 0..<12 { let u = -2.2 + Double(i) * 0.4, v = a + 0.12, w = Double(side) * .pi/2 + .pi/4, px = x + u * cos(w) - v * sin(w), py = y + u * sin(w) + v * cos(w); part((px - 0.1)...(px + 0.1), (py - 0.22)...(py + 0.22), 0.16, tin, round: 0.03, turned: -w, segments: 1) } }
    }
    part(59.95...62.3, 36.55...39.85, 0.55, gold, round: 0.1); part(60.2...62.05, 36.8...39.6, 0.14, can, round: 0.06, up: 0.5); for x in [59.95, 62.3] { for y in [36.7, 39.7] { drop(x, y, 0.7, 0.8, 0.22, tin) } }
    part(67.85...70.25, 35.85...36.6, 0.8, chip, round: 0.07); legs(67.9...70.2, 35.65, 5, 0.45, 0.26); legs(67.9...70.2, 36.8, 5, 0.45, 0.26)
    part(63.35...65.7, 39.75...40.5, 0.8, chip, round: 0.07); legs(63.4...65.65, 39.55, 5, 0.45, 0.26); legs(63.4...65.65, 40.7, 5, 0.45, 0.26)

    // Power: its chip and everything around it
    part(8.15...14.2, 37.55...43.8, 0.9, chip, round: 0.08); dot(8.75, 38.2, 0.9, 0.45, coil)
    for x in [6.45, 8.98, 13.18, 15.63] { small(x, 34.0, 2.75, 1.98, 1.45, coil, along: false, end: 0.17) }
    small(11.05, 34.0, 2.1, 1.0, 0.95, body, along: false); small(5.6, 36.5, 2.15, 1.05, 0.95, body, along: true); small(16.75, 36.5, 2.15, 1.05, 0.95, body, along: true)
    for x in [8.1, 10.05, 11.95, 14.1] { small(x, 36.75, 1.15, 0.62, 0.55, body, along: true); for e in [-0.38, 0.38] { part((x + e - 0.2)...(x + e + 0.2), 35.55...36.15, 0.3, tin, round: 0.1) } }
    for (x, y) in [(5.25, 38.6), (5.25, 42.0), (16.9, 38.6), (16.9, 42.05)] { small(x, y, 2.0, 1.32, 0.95, resistor, along: true, end: 0.08) }
    for (x, y) in [(4.95, 39.9), (4.95, 40.9), (17.1, 39.9), (17.1, 40.9), (6.2, 43.3), (8.95, 44.6), (10.87, 44.6), (12.8, 44.6), (19.0, 44.3)] { small(x, y, 1.2, 0.62, 0.55, body, along: true) }
    for (x, y) in [(7.2, 39.4), (7.2, 41.3), (14.93, 39.4), (14.93, 41.3), (14.87, 44.4), (16.2, 43.75), (6.15, 44.75), (7.0, 44.75), (9.45, 46.85), (10.25, 46.85), (12.85, 46.85)] { small(x, y, 1.22, 0.6, 0.55, body, along: false) }
    for x in [8.3, 11.8, 14.25] { small(x, 46.6, 2.1, 1.12, 0.95, resistor, along: false, end: 0.08) }
    part(15.6...17.3, 45.45...47.4, 0.75, chip, round: 0.06); legs(15.7...17.2, 45.35, 3, 0.4, 0.3); legs(15.7...17.2, 47.5, 3, 0.4, 0.3)
    part(20.65...21.5, 36.25...37.6, 0.5, chip, round: 0.05); legs(20.65...21.5, 36.15, 2, 0.3, 0.22); legs(20.65...21.5, 37.7, 2, 0.3, 0.22)

    // Beside the processor: the chip for HDMI; at the header: one with six legs; at the fan: a large black part
    part(41.9...43.65, 43.6...46.0, 0.85, chip, round: 0.07); legs(41.95...43.6, 43.4, 4, 0.5, 0.24); legs(41.95...43.6, 46.2, 4, 0.5, 0.24)
    part(42.65...43.55, 40.55...41.4, 0.5, chip, round: 0.05); legs(42.65...43.55, 40.45, 2, 0.3, 0.22); legs(43.1...43.2, 41.5, 1, 0.3, 0.22)
    part(55.25...56.75, 6.75...9.4, 0.95, chip, round: 0.08); legs(54.75, 6.7...9.55, 3, 0.75, 0.42); legs(57.25, 6.7...9.55, 3, 0.75, 0.42)
    part(65.45...69.6, 8.65...15.35, 2.2, resistor, round: 0.22); part(66.4...68.7, 8.2...8.8, 0.9, tin, round: 0.15); part(66.4...68.7, 15.2...15.9, 0.9, tin, round: 0.15); part(65.5...69.55, 9.0...10.1, 0.02, coil, round: 0.005, up: 2.195, segments: 1)

    // The smallest: black resistors, and pairs of pads and capacitors between processor, RP1 and the sockets. Their groups are measured, the single part is estimated.
    for (x, y, along) in [(19.1, 8.4, false), (20.1, 8.4, false), (20.05, 12.45, false), (20.85, 12.45, false), (21.6, 12.45, false), (19.3, 42.85, true), (19.3, 43.5, true), (2.85, 33.5, false), (26, 42.9, true), (32.5, 47.2, false), (33.4, 47.2, false), (28.75, 48.5, true), (42.15, 47.4, false), (43.0, 47.4, false), (42.2, 48.5, true), (59.4, 33.9, true), (58.5, 38.3, true), (64.4, 37.4, true), (44.3, 39.7, true),
        (66.1, 17.1, true), (66.1, 17.75, true), (67.8, 18.0, true), (66.4, 19.2, true), (66.35, 20.7, true), (66.35, 21.55, true), (53.95, 28.2, false), (53.4, 9.1, true), (22.9, 28.7, true), (45.35, 48.8, true)] { small(x, y, 0.72, 0.38, 0.27, resistor, along: along, end: 0.28) }
    for (x, y) in [(23.2, 25.7), (23.2, 26.35), (23.2, 27.0), (43.0, 29.3), (52.9, 28.2), (41.2, 43.3), (53.4, 7.0), (53.4, 7.7)] { small(x, y, 0.72, 0.4, 0.36, body, along: true, end: 0.3) }
    for (x, y) in [(47.35, 23.5), (47.6, 27.0), (48.85, 28.1), (65.95, 25.7), (44.85, 28.8), (50.8, 30.1), (47.9, 31.8), (45.85, 32.6), (19.9, 26.2)] { small(x - 0.2, y - 0.2, 0.75, 0.4, 0.36, body, along: true, end: 0.32, turned: .pi/4); small(x + 0.25, y + 0.25, 0.75, 0.4, 0.36, body, along: true, end: 0.32, turned: .pi/4) }
    small(14.5, 20.95, 2.2, 1.1, 0.95, body, along: true); small(20.1, 10.95, 1.4, 0.65, 0.6, body, along: false)
    for (i, y) in [15.55, 17.05, 18.6, 20.1].enumerated() { if i == 0 { small(45.95, y, 1.45, 0.7, 0.45, resistor, along: true, end: 0.25) } else { for x in [45.45, 46.45] { drop(x, y, 0.55, 0.6, 0.12, tin) } } }
    for (x, y) in [(19.8, 46.4), (21.4, 46.4), (19.8, 47.3), (21.4, 47.3), (0.65, 13.1), (0.65, 14.6), (2.95, 13.1), (2.95, 14.6), (2.95, 7.4)] { drop(x, y, 0.5, 0.6, 0.1, tin) }

    // Button with its white knob over the edge, and the light
    part(0.5...2.85, 35.4...39.6, 0.5, steel, round: 0.1); part(0.35...2.75, 35.6...39.5, 1.5, plastic, round: 0.16, up: 0.45); part(-0.75...0.4, 36.7...38.3, 1.0, whitePlastic, round: 0.3, up: 0.65); for y in [35.2, 39.9] { drop(1.6, y, 1.9, 0.8, 0.35, tin) }; for y in [36.2, 37.5, 38.8] { drop(3.1, y, 0.7, 0.45, 0.25, tin) }
    part(0.95...1.75, 41.3...43.8, 0.55, whitePlastic, round: 0.12); part(1.1...1.6, 42.0...43.1, 0.3, greenLight, round: 0.1, up: 0.36); for y in [40.95, 44.15] { drop(1.35, y, 0.95, 0.9, 0.28, tin) }

    flat(47.0, 39.5...56.15, legsAt: 13); flat(53.2, 39.5...56.15, legsAt: 13); flat(0.8, 19.3...32.55, legsAt: 9)

    plug(16.55...20.85, 50.1...53.1, 3.4, contacts: 2, along: true); plug(29.65...34.8, 51.0...54.1, 3.4, contacts: 3, along: true); plug(65.1...68.05, 0.85...7.3, 3.6, contacts: 4, along: false)

    usbC(11.0); microHDMI(25.65); microHDMI(39.1)

    usb(2.45...15.55, plastic, dark, contacts: 0, dimples: false); usb(20.5...33.6, blue, blue, contacts: 5, dimples: true); usbBack(2.45...15.55, plastic, ribs: true); usbBack(20.5...33.6, blue, ribs: false)
    ethernet(45.95)
    pi5Underside()
}

/// Bundles of lines, drawn for the look.
func pi5Print(_ p: Printer) {
    // where the antenna is there is no copper
    p.shape(.bare, [(0.3, 12.7), (6.0, 9.1), (6.0, 18.0), (0.3, 15.4)])
    for q in [[(18.6, 6.6), (24.6, 6.6), (24.6, 9.6), (22.4, 11.8), (18.6, 11.8)], [(4.8, 28.5), (18.8, 28.5), (20.4, 30.1), (20.4, 32), (4.8, 32)], [(3.8, 41), (4, 48), (0.5, 48), (0.5, 41)], [(20.6, 38.4), (23.6, 38.4), (23.6, 45.4), (21.8, 45.4), (20.6, 44)], [(42.4, 6.5), (54, 6.5), (54, 10.6), (42.4, 10.6)],
        [(52, 29), (58.4, 29), (58.4, 37.8), (52, 37.8)], [(70.8, 16.4), (84.6, 16.4), (84.6, 19.6), (70.8, 19.6)], [(66.6, 34.6), (84.6, 34.6), (84.6, 37.2), (66.6, 37.2)], [(44.4, 34), (46.6, 34), (46.6, 38), (44.4, 38)], [(57.4, 41.6), (58.4, 41.6), (58.4, 49.6), (57.4, 49.6)], [(64.4, 41.6), (66, 41.6), (66, 55), (64.4, 55)]] { p.shape(.pour, q) }
    p.pen(.trace, 0.13)
    // loops around the memory, each a little further out, down to the processor
    for i in 0..<10 { let e = Double(i) * 0.3; for s in [-1.0, 1.0] { let q = [(5.6 + e * 0.4, 10.75 - e * 0.25), (8.0 + e, 13.2 - e * 0.2), (8.0 + e, 21.4 + e * 0.25), (6.4 + e * 0.75, 23.9 + e * 0.1)]; p.line(q.map { (33.1 + s * $0.0, $0.1) }) } }
    p.lines(26, [(26.7, 21.8), (26.7, 22.7), (27.0, 23.2), (27.0, 24.6)], 0.5, 0)
    p.lines(12, [(4.4, 21.6), (16.8, 21.6), (19.4, 24.2), (19.4, 26.6), (21.4, 28.6), (24.4, 28.6)], -0.02, 0.42)      // PCI Express to the processor
    p.lines(9, [(17.8, 17), (20.4, 14.4), (22.6, 14.4)], 0, 0.36); p.lines(8, [(18.0, 7.2), (22.4, 7.2), (24.4, 9.2)], -0.28, 0.32)
    p.lines(14, [(42, 26.2), (45.4, 26.2), (49.0, 22.6), (52.4, 22.6)], 0.12, 0.34); p.lines(16, [(42, 32.6), (43.6, 32.6), (47.6, 36.6), (47.6, 41.6)], 0.2, -0.2); p.lines(16, [(52.6, 27.4), (52.6, 30.2), (53.8, 31.4), (53.8, 41.6)], 0.2, 0)
    p.lines(14, [(56.4, 27.2), (56.4, 29.4), (60.2, 33.2)], 0.36, -0.16); p.lines(18, [(44.6, 6.2), (44.6, 9.8), (49.2, 14.4), (52.6, 14.4)], 0.5, 0.02); p.lines(10, [(64.6, 18.4), (68.4, 18.4), (70.2, 20.2)], 0, 0.36); p.lines(8, [(64.6, 24.0), (67.8, 24.0), (70.4, 26.6)], 0, 0.36); p.lines(9, [(66.6, 32.6), (70.4, 32.6)], 0, 0.3)
    p.lines(11, [(29.4, 41.9), (29.4, 43.8), (26.0, 47.2), (26.0, 49)], -0.36, 0); p.lines(11, [(37.6, 41.9), (37.6, 45.2), (39.4, 47), (39.4, 49)], -0.36, 0); p.lines(8, [(24.4, 37.6), (22.6, 37.6), (18.4, 41.8)], 0.1, 0.34); p.lines(7, [(24.4, 33.4), (21.4, 33.4), (18.6, 36.2)], 0, 0.36); p.lines(8, [(57.6, 40.4), (65.2, 40.4), (66.4, 41.6)], 0, 0.3); p.lines(7, [(64.4, 45.6), (65.2, 46.4), (65.2, 53.4)], 0.22, 0)
    p.lines(12, [(8, 6.3), (54, 6.3)], 0, 0.02); p.lines(4, [(4.5, 48.6), (4.5, 55.4), (62, 55.4)], 0.02, 0.1)
    for _ in 0..<300 { p.hole(3 + p.random() * 80, 6.5 + p.random() * 48) }
    for i in 0..<66 { p.hole(5 + Double(i) * 0.95, 55.45) }; for i in 0..<30 { p.hole(0.55, 16.8 + Double(i) * 0.6) }; for i in 0..<9 { p.hole(0.7 + Double(i) * 0.62, 12.0 - Double(i) * 0.36); p.hole(0.7 + Double(i) * 0.62, 16.1 + Double(i) * 0.3) }
    for i in 0..<18 { p.hole(23.9, 25 + Double(i) * 0.95); p.hole(42.2, 25 + Double(i) * 0.95) }; for i in 0..<5 { for j in 0..<7 { p.hole(18.2 + Double(i) * 0.45, 31.2 + Double(j) * 0.5) } }
    // pads with a hole: two beside the battery socket, two at the right of HDMI
    for (x, y) in [(17.8, 54.45), (20.3, 54.45), (44.85, 51.9), (44.85, 54.4)] { p.pad(x, y) }
    p.pen(.white, 0.15)
    for (x, y, w, h) in [(25.45, 11.05, 15.3, 11.8), (24.2, 24.45, 17.6, 17.7), (52.35, 14.85, 12.3, 12.4), (58.8, 44.1, 5.2, 5.4), (44.75, 14.6, 4.6, 6.5), (43.8, 50.7, 2.2, 5.0), (16.4, 53.35, 5.2, 2.4), (65.15, 8.0, 4.7, 8.1), (7.85, 0.75, 49.4, 5.5)] { p.outline(x, y, w, h) }
    p.lines(1, [(47.2, 6.3), (47.2, 11.4)], 0, 0); p.lines(1, [(66.2, 38.0), (66.2, 55.0), (72.2, 55.0)], 0, 0); p.lines(1, [(70.0, 3), (70.0, 15.2)], 0, 0); p.lines(1, [(70.0, 21), (70.0, 33.4)], 0, 0)
}
