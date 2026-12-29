// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
// Makes the files of one board. The program is built for each board from three folders: common/, its maker's, and its own, which has the `model`. make.sh does that.
//
//   program usdz pi5.usdz                         the model for Quick Look and other programs. The name of the file is the name of the model in it
//   program model pi5.board && gzip -9 pi5.board        the model for Blender, and then:
//   Blender -b --factory-startup -P common/render_board.py -- pi5.board.gz <folder> 1024 1024 large          makes pi5-large-1024.png; the same with small, and with file a .blend
//   program icon pi5-large-1024.png pi5-small-1024.png pi5.iconset && iconutil -c icns pi5.iconset        an icon for macOS from both pictures
//   program draft common/Studio.metal draft.png [large|small|below|height,width,x,y,z,turned] [side] [rounds]          a look in some seconds, without Blender

import AppKit

let given = Array(CommandLine.arguments.dropFirst())
guard given.count > 1 else { print("usage: usdz|model|icon|draft ..., see common/main.swift"); exit(2) }
switch given[0] {
case "model": build(model); try export(model, to: given[1])
case "usdz":
    let name = URL(filePath: given[1]).deletingPathExtension().lastPathComponent
    guard name.range(of: "^[A-Za-z_][A-Za-z0-9_]*$", options: .regularExpression) != nil else { print("a model's name has only letters, digits and _, and begins with a letter: not \(name)"); exit(2) }
    build(model); try writeUSDZ(model, name: name, to: given[1])
case "icon" where given.count == 4: try icon(large: given[1], small: given[2], folder: given[3])
case "draft" where given.count > 2:
    let which = given.count > 3 ? given[3] : "large"; build(model)
    if which == "below", model.below == nil { print("this board has no underside of its own"); exit(2) }
    let studio = try Studio(model, shader: given[1], turnedOver: which == "below" ? turnOver() : 0), n = which.split(separator: ",").compactMap { Double($0) }
    let view = n.count == 6 ? View(height: n[0], width: n[1], middle: SIMD3(n[2], n[3], n[4]), turned: n[5]) : which == "small" ? model.small : which == "below" ? model.below! : model.large
    try save(studio.picture(view, side: given.count > 4 ? Int(given[4])! : 1024, rounds: given.count > 5 ? Int(given[5])! : 1500), given[2])
default: print("see common/main.swift"); exit(2)
}
