#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export CLANG_MODULE_CACHE_PATH="$PWD/.build/cache" SWIFT_MODULECACHE_PATH="$PWD/.build/cache"
mkdir -p .build/Poppy.iconset dist
art=(Sources/{Canvas,Pose,Face,Poppy}.swift)
if [[ "${1:-}" == test ]]; then
    swiftc -O -assert-config Debug "${art[@]}" Sources/Playground.swift Tests/main.swift -o .build/tests
    .build/tests
    exit
fi
swiftc -O "${art[@]}" Tools/main.swift -o .build/art
if [[ "${1:-}" == preview ]]; then
    .build/art --preview
    exit
fi
app=dist/Poppy.app
mkdir -p "$app/Contents/"{MacOS,Resources}
.build/art
iconutil -c icns .build/Poppy.iconset -o "$app/Contents/Resources/Poppy.icns"
cp Info.plist "$app/Contents/"
for arch in arm64 x86_64; do
    swiftc -Osize -whole-module-optimization -target "$arch-apple-macos13.0" Sources/*.swift -o ".build/Poppy-$arch"
done
lipo -create .build/Poppy-{arm64,x86_64} -output "$app/Contents/MacOS/Poppy"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent --norsrc "$app" dist/Poppy.zip
du -sh "$app" dist/Poppy.zip
