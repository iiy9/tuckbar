#!/bin/zsh
# Rebuilds AppIcon.icns and the images in docs/.
set -e
cd "${0:h}/.."
mkdir -p build/render docs
clang -fobjc-arc -target arm64-apple-macosx26.0 -c Sources/Shim.m -o build/render/Shim.o
cp Tools/render.swift build/render/main.swift
swiftc -swift-version 5 -target arm64-apple-macosx26.0 -import-objc-header Sources/Shim.h \
  Sources/Store.swift Sources/PanelView.swift Sources/Mark.swift build/render/main.swift build/render/Shim.o -o build/render/render
build/render/render build/render
iconutil -c icns build/render/AppIcon.iconset -o AppIcon.icns
cp build/render/panel-*.png docs/
cp build/render/AppIcon.iconset/icon_256x256.png docs/icon.png
