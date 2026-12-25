#!/bin/zsh
# Redraws docs/demo.gif, docs/social.png and docs/card.png with made-up data. Needs ffmpeg.
set -e
cd "${0:h}/.."
rm -rf build/demo; mkdir -p build/demo docs
cp Tools/demo.swift build/demo/main.swift
swiftc -swift-version 5 -target arm64-apple-macosx26.0 Tools/Stage.swift build/demo/main.swift -o build/demo/Tuckbar
build/demo/Tuckbar build/demo/frames
ffmpeg -v error -y -framerate 20 -i build/demo/frames/f%04d.png \
  -vf "split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" docs/demo.gif
cp build/demo/frames/still.png docs/social.png
