#!/usr/bin/env bash
set -euo pipefail
test -f Shirone-Estudos.zip || { echo 'Upload Shirone-Estudos.zip to the estudos branch first.' >&2; exit 1; }
mkdir -p build-src
unzip -q Shirone-Estudos.zip -d build-src
mkdir -p build-src/shirone/public/online
cp estudos-portal/{index.html,portal.css,portal.js,config.js} build-src/shirone/public/online/
cd build-src/shirone
npm ci --no-audit --no-fund
npm run build
