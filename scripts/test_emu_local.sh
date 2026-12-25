#!/usr/bin/env bash
# Run walker.xex / walker.atr in real atari800 (800XL PAL) under Xvfb,
# drive gameplay with xdotool and verify screenshots. Mirrors CI step.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
XEX_PLAY_SECS="${XEX_PLAY_SECS:-1.1}"

if ! command -v xvfb-run >/dev/null || ! command -v xdotool >/dev/null || ! command -v scrot >/dev/null; then
  echo "Xvfb/xdotool/scrot unavailable; using Atari800 SDL headless capture."
  exec python3 tests/test_emu_headless.py
fi

xvfb-run -a -s "-screen 0 640x480x24" bash -c '
  SDL_VIDEODRIVER=x11 atari800 -xl -pal -nosound -win-width 640 -win-height 480 build/walker.xex >build/a8_xex.log 2>&1 &
  PID=$!
  sleep 5; kill -0 $PID
  scrot -o build/xex_screen.png
  WIN=$(xdotool search --onlyvisible --name "." | head -n 1 || true)
  [ -n "$WIN" ] && xdotool windowactivate --sync "$WIN" || true
  for k in 1 2 3 4 5 6; do xdotool keydown space; sleep 0.18; xdotool keyup space; sleep 0.12; done
  xdotool keydown z; sleep '"$XEX_PLAY_SECS"'; xdotool keyup z
  for k in 1 2 3 4; do xdotool keydown space; sleep 0.18; xdotool keyup space; sleep 0.12; done
  kill -0 $PID
  scrot -o build/xex_action.png
  sleep 20; kill -0 $PID
  scrot -o build/xex_long.png
  kill $PID 2>/dev/null || true
'
xvfb-run -a -s "-screen 0 640x480x24" bash -c '
  SDL_VIDEODRIVER=x11 atari800 -xl -pal -nosound -win-width 640 -win-height 480 build/walker.atr >build/a8_atr.log 2>&1 &
  PID=$!
  sleep 6; kill -0 $PID
  scrot -o build/atr_screen.png
  kill $PID 2>/dev/null || true
'
python3 tests/verify_emu_screenshots.py build/xex_screen.png build/xex_action.png build/atr_screen.png
