#!/bin/sh
set -eu
cd "$(dirname "$0")"
cp VERSION web/VERSION
cp "$(go env GOROOT)/lib/wasm/wasm_exec.js" web/
GOOS=js GOARCH=wasm go build -buildvcs=false -trimpath -ldflags="-s -w" -o web/order.wasm .
