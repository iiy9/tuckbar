#!/bin/zsh
set -e
cd "${0:h}/.."
mkdir -p build/tests
clang -fobjc-arc -target arm64-apple-macosx26.0 -c Sources/Shim.m -o build/tests/Shim.o
swiftc -swift-version 5 -target arm64-apple-macosx26.0 -import-objc-header Sources/Shim.h \
  Sources/Store.swift Tests/main.swift build/tests/Shim.o -o build/tests/tests
build/tests/tests
