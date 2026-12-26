#!/usr/bin/env bash
# Local build mirroring .github/workflows/build.yml
# Requires: fpc, python3-pil. Builds MADS + Mad-Pascal into $TOOLCHAIN if missing.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOLCHAIN="${TOOLCHAIN:-$HOME/toolchain}"
MADS_DIR="$TOOLCHAIN/Mad-Assembler"
MP_DIR="$TOOLCHAIN/Mad-Pascal"
cd "$ROOT"
mkdir -p "$TOOLCHAIN" build

[ -d "$MADS_DIR" ] || git clone -q --depth 1 https://github.com/tebe6502/Mad-Assembler.git "$MADS_DIR"
[ -d "$MP_DIR" ]   || git clone -q --depth 1 https://github.com/tebe6502/Mad-Pascal.git "$MP_DIR"
[ -x "$MADS_DIR/mads" ] || (cd "$MADS_DIR" && fpc -Mdelphi -vh -O3 mads.pas >/dev/null)
[ -x "$MP_DIR/src/mp" ] || (cd "$MP_DIR/src" && fpc -Mdelphi -O3 mp.pas >/dev/null)
MADS="$MADS_DIR/mads"; MP="$MP_DIR/src/mp"

"$MADS" src/boot/bootloader.asm -o:build/bootloader.bin

# Mad-Pascal resolves {$I} relative to -ipath, so stage includes in a temp lib dir
LIB="$(mktemp -d)"; trap 'rm -rf "$LIB"' EXIT
cp -r "$MP_DIR/lib/." "$LIB/"
cp src/generated/tables.inc src/generated/stage1_assets.inc src/wsound.pas "$LIB/"
sed "s|generated/tables.inc|tables.inc|g; s|generated/stage1_assets.inc|stage1_assets.inc|g" \
  src/walker.pas > "$LIB/walker_build.pas"

"$MP" "$LIB/walker_build.pas" -o:build/walker.a65 -ipath:"$LIB" | tail -5
python3 tools/close_gap.py build/walker.a65
"$MADS" build/walker.a65 -x -l:build/walker.lst -i:"$MP_DIR/base" -i:"$LIB" -o:build/walker.xex | tail -3
python3 tools/append_panorama.py build/walker.xex
python3 tools/make_atr.py --layout ssdd --bootloader build/bootloader.bin --xex build/walker.xex --out build/walker.atr
python3 tools/make_atr.py --layout ssdd --bootloader build/bootloader.bin --xex build/walker.xex --out build/walker-test.atr --no-pictures
python3 tests/test_overlap.py
ls -l build/walker.xex build/walker.atr
