#!/bin/zsh
set -eu
cd "${0:A:h}"
codesign --verify --strict "Matrix Rain Metal.saver"
set -o pipefail
./RainTest --thermal 2>&1 | tee Alpha4-Thermal.log
echo "PASS: Alpha 3 comparison within tolerance and animated Metal frames at 2560x1600 and 480x270"
open Frame.png
