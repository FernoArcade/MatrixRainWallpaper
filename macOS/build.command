#!/bin/zsh
set -eu
cd "${0:A:h}"
out=$PWD; tmp=$(mktemp -d)
d="$tmp/Codefall 99.saver/Contents"
mkdir -p "$d/MacOS" "$d/Resources"
cp -X ../fonts/Matrix-Code.ttf ../LICENSE ../fonts/LICENSE-Rezmason-matrix.txt Rain.metal "$d/Resources/"
cat > "$d/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>io.github.fernoarcade.codefall99</string>
<key>CFBundleDisplayName</key><string>CODEFALL // 99</string>
<key>CFBundleName</key><string>Codefall 99</string>
<key>CFBundlePackageType</key><string>BNDL</string>
<key>CFBundleExecutable</key><string>Codefall99</string>
<key>CFBundleVersion</key><string>1002</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>NSPrincipalClass</key><string>FACodefall99View</string>
</dict></plist>
PLIST
clang -arch arm64 -arch x86_64 -mmacosx-version-min=12.0 -O2 -fobjc-arc -bundle Saver.m -framework IOKit -framework Metal -framework MetalKit -framework QuartzCore -framework ScreenSaver -framework Cocoa -framework CoreText -framework CoreGraphics -o "$d/MacOS/Codefall99"
chmod +x Preview.command Gallery.command Thermal.command Test.command
cp README.md Start-Here.html Preview.command Gallery.command Thermal.command Test.command "$tmp/"
clang -O2 -fobjc-arc Test.m -framework Metal -framework Cocoa -framework ScreenSaver -o "$tmp/RainTest"
cd "$tmp"
codesign -fs - "Codefall 99.saver"
codesign --verify --strict "Codefall 99.saver"
COPYFILE_DISABLE=1 zip -qr fresh.zip "Codefall 99.saver" RainTest Test.command Thermal.command Gallery.command Preview.command README.md Start-Here.html
mv fresh.zip "$out/Codefall-99-1.0.0-beta.1.zip"
echo "$tmp"
