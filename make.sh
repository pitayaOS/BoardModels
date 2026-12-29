#!/bin/bash
# Copyright 2026 Alex Garcia
# SPDX-License-Identifier: Apache-2.0
# Makes the models of the boards from their descriptions, into build/. A board is a folder <maker>/<board> with Swift files; there is no list.
#
#   ./make.sh                                   the .usdz of every board
#   ./make.sh raspberrypi raspberrypi/pi5 ...   of all boards of a maker, or of one
#   BLENDER=<path of the program> ./make.sh ...      also their .blend files and pictures, which takes some minutes
set -euo pipefail
# macOS's own tools first: others of the same name may answer differently.
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
cd "$(dirname "$0")"
shopt -s nullglob
has_swift() { local files=("$1"/*.swift); [ ${#files[@]} -gt 0 ]; }
[ $# -gt 0 ] || set -- */
boards=()
for one in "$@"; do
    one="${one%/}"; found=0
    case "$one" in
        common|build) continue;;
        */*) if has_swift "$one"; then boards+=("$one"); found=1; fi;;
        *) for folder in "$one"/*/; do if has_swift "${folder%/}"; then boards+=("${folder%/}"); found=1; fi; done;;
    esac
    [ "$found" = 1 ] || { echo "error: no board in $one"; exit 1; }
done
for board in "${boards[@]}"; do
    maker="${board%%/*}"; name="${board##*/}"; out="build/$board"; mkdir -p "$out"
    echo "== $board"
    xcrun swiftc -swift-version 5 -O -o "$out/program" common/*.swift "$maker"/*.swift "$board"/*.swift
    "$out/program" usdz "$out/$name.usdz"
    usdchecker --arkit "$out/$name.usdz" > "$out/check.txt" 2>&1 || { cat "$out/check.txt"; exit 1; }
    [ -n "${BLENDER:-}" ] || continue
    "$out/program" model "$out/$name.board"
    gzip -9 -n -f "$out/$name.board"
    # The .blend, and the pictures with the samples of those here; one from below only if the board has an underside of its own
    for what in file large small below; do "$BLENDER" -b --factory-startup --python-exit-code 1 -P common/render_board.py -- "$out/$name.board.gz" "$out" 1024 1024 "$what"; done
    mv "$out/$name-large-1024.png" "$out/$name.png"; mv "$out/$name-small-1024.png" "$out/$name-above.png"
    [ ! -f "$out/$name-below-1024.png" ] || mv "$out/$name-below-1024.png" "$out/$name-below.png"
done
echo "in build: ${boards[*]}"
