#!/usr/bin/env bash
# Builds libSceShellUIUtil.so into the ps5-payload-sdk target lib directory.
# Requires LLVM 18 (clang + ld.lld) on PATH, e.g.:
#   export PATH="$HOME/llvm18/bin:$PATH"
# Usage: PS5_PAYLOAD_SDK=/path/to/sdk ./build-stub.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
: "${PS5_PAYLOAD_SDK:?set PS5_PAYLOAD_SDK to the ps5-payload-sdk directory}"
SDK="${PS5_PAYLOAD_SDK%/}/target"
CC_BIN="${STUB_CC:-clang}"
LD_BIN="${STUB_LD:-ld.lld}"
OUT="${OUT:-$SDK/lib/libSceShellUIUtil.so}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
"$CC_BIN" -c -ffreestanding -fno-builtin -nostdlib -fPIC -target x86_64-sie-ps5 \
  -fno-plt -fno-stack-protector -fvisibility-nodllstorageclass=default \
  -o "$TMP/stub.o" "$HERE/libSceShellUIUtil.c"
"$LD_BIN" -m elf_x86_64 -shared -soname libSceShellUIUtil.sprx -o "$OUT" "$TMP/stub.o"
echo "built $OUT"
