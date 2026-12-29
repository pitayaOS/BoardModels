# Using the models

## The files

`pi5` stands for any board here.

| | |
|---|---|
| `pi5.usdz` | For looking, and for other programs. In metres, y up. On a Mac, select it in the Finder and press the space bar. The surfaces are simple colours, metal and the printed board |
| `pi5.blend` | For Blender 5.3: the board with the surfaces, the light and the camera of the pictures. One unit is a millimetre. Press F12 for a picture |
| `pi5.png`, `pi5-above.png` | 1024 x 1024, transparent, with a shadow; the second from higher up |
| `pi5-below.png` | The underside, for the Raspberry Pi 5 |
| `*.swift` | The description of the board, in millimetres |

They were made for pictures. Don't cut a case after them without measuring a real board.

## Into a scene of your own

- **In metres:** take the `.usdz`. Blender and most other programs read it.
- **In Blender, with all surfaces:** append the collection that is called like the board, for example `pi5`, and move the board by the empty of the same name. One unit is a millimetre in every file, so they fit each other. Set the unit scale of your scene to 0.001 as well: the grain of the surfaces is made for that, and would be far too coarse in a scene in metres.

## How exact they are

What is only near:

- The larger parts on the boards are where they are on a real one, to about 0.2 mm. The smallest parts are only near, and so are the heights on the Compute Module and the angle at which the keyboards lean.
- **The lines on the boards are drawn for the look.** They are not the real wiring.
- The underside of the Raspberry Pi 5 is as near as its upper side, but the heights there are estimated, and so are single parts among the hundreds of smallest ones. The undersides of the others are plain but for the two connectors of the Compute Module and the feet of the keyboards.
- Nothing is inside the chips and the cases. The sockets have their tongues and most contacts, but no springs or other small parts inside.
- The keyboards have the American layout and blank keys. The keys of the 500 can be up to about a millimetre from their real places. The 500+ shows the pins of its header, which its maker's photos show under a dark cover.

## Make them yourself

You need a Mac with Xcode. For the `.blend` files and the pictures you also need Blender 5.3.

```sh
./make.sh                       # the .usdz of every board, into build
./make.sh raspberrypi/pi5       # of one board; "raspberrypi" alone is all of that maker
BLENDER=/Applications/Blender.app/Contents/MacOS/Blender ./make.sh       # with the .blend files and the pictures
```

Blender writes the path of your user folder into a `.blend`. Think of that before you pass one on.

## Add a board

Add a folder, `<maker>/<board>`, with a Swift file that has a `model`. Nothing else has to be changed: there is no list of boards. The folder's name becomes the name of the files, so it has only letters, digits and `_`, and begins with a letter.

```swift
import AppKit

let model = Board(size: (60, 40), thickness: 1.6, foot: 1, corner: 2, holes: [(3, 3), (57, 3), (3, 37), (57, 37)], scale: 1.4,
    large: View(height: 20, width: 120, middle: SIMD3(0, 4, 0)), small: View(height: 48, width: 101, middle: SIMD3(0, 2, 0)),
    colours: Colours(below: SIMD3(0.02, 0.08, 0.28), edge: SIMD3(0.03, 0.10, 0.33), mask: SIMD3(0.02, 0.10, 0.35), pour: SIMD3(0.03, 0.13, 0.42)),
    parts: {
        sheet()                             // the board itself, with its holes
        part(20...34, 12...26, 1.2, chip)   // a box: from x to x, from y to y, how high, and its surface
        block(10, 5); block(15.08, 5)       // headers of four pins
        drop(45, 30, 4, 4, 1.5, tin)        // a dome: where, how wide and deep, how high
    },
    print: { p in p.pen(.white, 0.15); p.outline(19, 11, 16, 16) })
```

A board can also have an underside: `underside { ... }` among its parts, `printBelow` for what is printed there, and `below` for the picture. `raspberrypi/pi5/Underside.swift` shows how.

All of it is in millimetres from the upper left corner of the board, seen from above. `scale` is about 85 divided by the board's width: so every board fills its picture alike. This draws it in some seconds, without Blender:

```sh
./make.sh <maker>/<board>
build/<maker>/<board>/program draft common/Studio.metal draft.png
```

| Folder | What belongs there |
|---|---|
| `common/` | What fits any board: the studio with its light and surfaces, simple parts and sockets, the ways to the files |
| `<maker>/*.swift` | What several boards of this maker share, such as a processor or a case |
| `<maker>/<board>/` | The board, and all that only fits this one |
