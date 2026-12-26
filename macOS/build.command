#!/bin/zsh
set -eu
cd "${0:A:h}"
out=$PWD; tmp=$(mktemp -d)
d="$tmp/Matrix Rain Metal.saver/Contents"
mkdir -p "$d/MacOS" "$d/Resources"
cp -X ../fonts/Matrix-Code.ttf ../LICENSE ../fonts/LICENSE-Rezmason-matrix.txt Rain.metal "$d/Resources/"
cat > "$d/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.fernoarcade.matrixrainmetal</string>
<key>CFBundleName</key><string>Matrix Rain Metal</string>
<key>CFBundlePackageType</key><string>BNDL</string>
<key>CFBundleExecutable</key><string>MatrixRain</string>
<key>CFBundleVersion</key><string>4</string>
<key>CFBundleShortVersionString</key><string>1.3</string>
<key>NSPrincipalClass</key><string>FAMetalRain</string>
</dict></plist>
PLIST
clang -arch arm64 -arch x86_64 -mmacosx-version-min=12.0 -O2 -fobjc-arc -bundle Saver.m -framework IOKit -framework Metal -framework MetalKit -framework QuartzCore -framework ScreenSaver -framework Cocoa -framework CoreText -framework CoreGraphics -o "$d/MacOS/MatrixRain"
chmod +x Preview.command Thermal.command Test.command
cp README.md Preview.command Thermal.command Test.command "$tmp/"
clang -O2 -fobjc-arc Test.m -framework Metal -framework Cocoa -framework ScreenSaver -o "$tmp/RainTest"
cd "$tmp"
codesign -fs - "Matrix Rain Metal.saver"
codesign --verify --strict "Matrix Rain Metal.saver"
COPYFILE_DISABLE=1 zip -qr fresh.zip "Matrix Rain Metal.saver" RainTest Test.command Thermal.command Preview.command README.md
mv fresh.zip "$out/MatrixRain-Metal-Alpha4.zip"
echo "$tmp"
