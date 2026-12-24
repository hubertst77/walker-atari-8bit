#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "=== Walker Atari 8-bit Automated Smoke Suite ==="
python3 tests/test_assets.py
python3 tests/test_stage1_sim.py

if [ -f build/walker.atr ]; then
  python3 tests/test_atr.py build/walker.atr --expect-engine
elif [ -f build/walker_data.atr ]; then
  python3 tests/test_atr.py build/walker_data.atr
else
  echo "[FAIL] No ATR found in build/"
  exit 1
fi

if [ -f build/walker.xex ]; then
  python3 tests/test_xex_memmap.py build/walker.xex
fi

echo "=== ALL SMOKE CHECKS PASSED ==="
