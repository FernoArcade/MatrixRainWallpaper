#!/bin/zsh
set -eu
cd "${0:A:h}"
codesign --verify --strict "Matrix Rain Metal.saver"
./RainTest --preview
