#!/bin/zsh
set -eu
cd "${0:A:h}"
codesign --verify --strict "Codefall 99.saver"
./RainTest --gallery
open "Theme Gallery"
