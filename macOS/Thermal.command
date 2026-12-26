#!/bin/zsh
set -eu
cd "${0:A:h}"
codesign --verify --strict "Codefall 99.saver"
set -o pipefail
./RainTest --thermal 2>&1 | tee Codefall99-Thermal.log
echo "PASS: Reference comparison within tolerance and animated Metal frames at 2560x1600 and 480x270"
open Frame.png
