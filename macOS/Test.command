#!/bin/zsh
set -eu
cd "${0:A:h}"
codesign --verify --strict "Matrix Rain Metal.saver"
./RainTest
echo "PASS: animated Metal frames at 2560x1600 and 480x270"
open Frame.png
