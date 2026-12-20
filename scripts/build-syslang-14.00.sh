#!/usr/bin/env bash
# Reproduces build/syslang-zh-Hans.elf (SYSLANG_DEBUG=1 build).
# Tested with ps5-payload-dev/sdk (prebuilt, Dec 2025 / crt c733146) + LLVM 18.
# Requires: target/lib/libSceShellUIUtil.so (see sdk-stub/), xxd with -n support
# (vim-common's xxd; on hosts with a minimal xxd, wrap a Python implementation).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${PS5_PAYLOAD_SDK:?set PS5_PAYLOAD_SDK to the ps5-payload-sdk directory}"
export PATH="$PS5_PAYLOAD_SDK/bin:$PATH"
[ -f "$PS5_PAYLOAD_SDK/target/lib/libSceShellUIUtil.so" ] || {
  echo "missing $PS5_PAYLOAD_SDK/target/lib/libSceShellUIUtil.so; run sdk-stub/build-stub.sh first" >&2; exit 1; }
cd "$ROOT/source"
make LANGUAGES="zh-Hans:11" SYSLANG_DEBUG=1 \
  CXXFLAGS="-Wall -Wno-unused-command-line-argument -O0 -DSYSLANG_LOGGING=1 -g -std=c++17 -Isrc -Wno-error" \
  CFLAGS="-Wall -Wno-error -O0 -DSYSLANG_LOGGING=1 -g -Ithird_party/elfldr"
echo "built: $ROOT/source/build/syslang-zh-Hans.elf"
sha256sum "$ROOT/source/build/syslang-zh-Hans.elf"
