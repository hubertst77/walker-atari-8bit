#!/usr/bin/env python3
"""Measure completed game iterations using the Atari800 PAL OS clock."""

import argparse
from collections import Counter
import os
from pathlib import Path
import re
import subprocess
import tempfile


def symbol(listing, pattern):
    match = re.search(pattern, listing, re.MULTILINE)
    if not match:
        raise ValueError(f"Missing benchmark symbol in MADS listing ({pattern})")
    return int(match[1], 16)


def word(value):
    return [value & 0xFF, value >> 8]


def benchmark(listing, media, frames, scene, dense=False, wave4=False, train=False, timing=False):
    def data_symbol(name):
        return symbol(listing, rf"^[ \t]*\d+\s*= ([0-9A-F]{{4}})\s+{re.escape(name)}\s*=")

    input_call = symbol(
        listing, r"^[ \t]*\d+[ \t]+([0-9A-F]{4}) +[^\n]*?\bjsr UPDATEINPUT\b"
    )
    input_entry = symbol(listing, r"^[ \t]*\d+ +([0-9A-F]{4})\s+\.local\s+UPDATEINPUT\b")
    fire_entry = symbol(listing, r"^[ \t]*\d+ +([0-9A-F]{4})\s+\.local\s+FIREPLAYERSHOT\b")
    walk_direction = symbol(listing, r"^[ \t]*\d+\s*= ([0-9A-F]{4})\s+WALKDIR\s*=")

    # Free RAM after the dirty rectangles. Patch emulated memory only.
    # After the first breakpoint, run all measured iterations uninterrupted.
    hook = [
        0xEE, 0x90, 0x1F,  # INC $1F90
        0xAD, 0x90, 0x1F,  # LDA $1F90
        0xC9, frames + 1,  # CMP #frames+1
        0xD0, 0x01,        # BNE past the exit breakpoint
        0xEA,              # NOP at $1F72
    ]
    if timing:
        # Store the low RTCLOK byte at each iteration boundary in unused
        # RAM between buffer 0 and HUD. The final sample is read at exit.
        hook.extend([0xA8, 0xA5, 0x14, 0x99, 0x9F, 0xB6])  # TAY / LDA $14 / STA $B69F,Y
    if scene in ("idle", "fire"):
        entry = input_entry if scene == "idle" else fire_entry
        hook.extend([0x4C, *word(entry)])  # JMP existing input or shot handler
    else:
        direction = 0xFF if scene == "z" else 1
        if scene == "zfire":
            direction = 0xFF
            hook.extend([0x20, *word(fire_entry)])  # JSR shot handler
        # WALKDIR is a signed 16-bit SmallInt, so write both bytes.
        sign = 0xFF if direction == 0xFF else 0
        hook.extend([
            0xA9, direction, 0x8D, *word(walk_direction),
            0xA9, sign, 0x8D, *word(walk_direction + 1), 0x60,
        ])

    setup = []
    warmup = []
    if wave4 or train:
        # Enter the real wave-4 or train spawner in emulated RAM. The backdrop stays
        # on BERLINA to avoid including disk I/O or a screen transition.
        clear = {"adr.SOLACT": 6, "adr.TANKACT": 2, "adr.MINEACT": 3,
                 "adr.SNACT": 2, "adr.PARAACT": 3, "adr.BOMBACT": 3,
                 "adr.EXPACT": 3, "adr.PSHACT": 3, "adr.ESHACT": 4,
                 "HELIACT": 1, "CLIMBERACT": 1, "BOMBTIMER": 1,
                 "BOMBERACT": 1, "PLANEACT": 1, "TRUCKACT": 1,
                 "TOWERACT": 1, "TRAINACT": 1, "CRATEACT": 1}
        for name, count in (("PENDINGCNT", 1), ("adr.SOLRESERVED", 6), ("adr.PARARESERVED", 3)):
            if re.search(rf"^[ \t]*\d+\s*= [0-9A-F]{{4}}\s+{re.escape(name)}\s*=", listing, re.M):
                clear[name] = count
        setup = [f"c {data_symbol(name):04x} " + " ".join(["00"] * n)
                 for name, n in clear.items()]
        spawner = "SPAWNTRAIN" if train else "SPAWNWAVE"
        spawn_entry = symbol(listing, rf"^[ \t]*\d+ +([0-9A-F]{{4}})\s+\.local\s+{spawner}\b")
        for name, value in (("ZONELEG", 1), ("WAVENUM", 4), ("LEG", 1), ("NUM", 4)):
            setup.append(f"c {data_symbol(name):04x} {value:02x}")
        # Call the spawner once, then reach the next input breakpoint before timing.
        warmup = [f"c {input_call:04x} 20 {spawn_entry & 255:02x} {spawn_entry >> 8:02x}", "cont"]
        if train:
            warmup += [f"c {data_symbol('TRAININ'):04x} 00"]    # already standing
    elif dense:
        fields = {
            "adr.SOLACT": [1] * 6,
            "adr.SOLX": [8, 24, 40, 56, 72, 88],
            "adr.SOLCD": [25, 35, 45, 55, 65, 75],
            "adr.TANKACT": [1, 1], "adr.TANKX": [8, 28],
            "adr.TANKHP": [4, 4], "adr.TANKCD": [55, 85],
            "adr.SNACT": [1, 1], "adr.SNX": [44, 76],
            "adr.SNY": [68, 68], "adr.SNCD": [75, 110],
        }
        for name, values in fields.items():
            address = data_symbol(name)
            setup.append(f"c {address:04x} " + " ".join(f"{v:02x}" for v in values))
        # Synthetic scenes also go through the game's real enemy limiter.
        limit = re.search(r"^[ \t]*\d+ +([0-9A-F]{4})\s+\.local\s+LIMITACTIVEENEMIES\b", listing, re.M)
        if limit:
            entry = int(limit[1], 16)
            warmup = [f"c {input_call:04x} 20 {entry & 255:02x} {entry >> 8:02x}", "cont"]
    measured = {"soldiers": ("adr.SOLACT", 6), "tanks": ("adr.TANKACT", 2),
                "snipers": ("adr.SNACT", 2), "para": ("adr.PARAACT", 3),
                **{name.lower(): (name, 1) for name in ("HELIACT", "CLIMBERACT", "BOMBTIMER",
                   "BOMBERACT", "PLANEACT", "TRUCKACT", "TOWERACT")},
                "state": ("GAMESTATE", 1)}
    has_queue = re.search(r"^[ \t]*\d+\s*= [0-9A-F]{4}\s+PENDINGCNT\s*=", listing, re.M)
    if has_queue:
        measured["pending"] = ("PENDINGCNT", 1)
    args = [
        "atari800", "-monitor", "-xl", "-pal", "-xl-rev", "altirra",
        "-nobasic", "-nosound", "-no-autosave-config", "-turbo",
    ]
    if os.getenv("SCENE_CAPTURE"):
        args += ["-refresh","1","-screenshots",os.environ["SCENE_CAPTURE"]+"-###.png"]
    if media.suffix.lower() == ".xex":
        args.append("-run")
    args.append(str(media))

    with tempfile.TemporaryDirectory(prefix="walker-fps-") as temp:
        start = Path(temp) / "start.bin"
        end = Path(temp) / "end.bin"
        # Six iterations first: every frame buffer gets its initial full redraw.
        commands = [f"bpc {input_call:04x}", *["cont"] * 7, *setup, *warmup]
        if dense or wave4 or train:
            commands.append(f"write 0000 97ff {start}")
        commands += ["m 12 l3", "c 1f90 00",
                     "c 1f68 " + " ".join(f"{byte:02x}" for byte in hook),
                     f"c {input_call:04x} 20 68 1f", "bpc 1f72", "cont", "m 12 l3"]
        if dense or wave4 or train:
            commands.append(f"write 0000 97ff {end}")
        if timing:
            trace = Path(temp) / "trace.bin"
            commands.append(f"write b6a0 {0xb69f + frames:04x} {trace}")
        commands.append("quit")
        result = subprocess.run(
            args, input="\n".join(commands) + "\n", text=True,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=30,
            env={**os.environ, "SDL_VIDEODRIVER": "dummy"},
        )
        if timing:
            stamps = list(trace.read_bytes())
        samples = (start.read_bytes(), end.read_bytes()) if dense or wave4 or train else None
    clocks = [
        int(high + mid + low, 16)
        for high, mid, low in re.findall(r"^0012: (\w\w) (\w\w) (\w\w)", result.stdout, re.M)
    ]
    if len(clocks) != 2 or clocks[1] <= clocks[0]:
        raise RuntimeError(f"Atari800 did not reach both breakpoints\n{result.stdout}")
    ticks = clocks[1] - clocks[0]
    detail = ""
    if dense or wave4 or train:
        def summarize(data):
            if train:
                cars = data_symbol("adr.CARHP")
                hp = data[cars:cars+5]
                assert data[data_symbol("TRAINACT")] and not data[data_symbol("GAMESTATE")]
                return f"{sum(bool(v) for v in hp)} cars, {sum(hp)} HP"
            counts = {}
            for label, (name, count) in measured.items():
                address = data_symbol(name)
                values = data[address:address+count]
                counts[label] = values[0] if label in ("state", "pending") else sum(v != 0 for v in values)
            total = sum(v for k, v in counts.items() if k not in ("state", "pending"))
            return (f"{total} enemies (S/T/Sn {counts['soldiers']}/{counts['tanks']}/"
                    f"{counts['snipers']}, queued {counts.get('pending', 0)}, state {counts['state']})")
        detail = f"  start {summarize(samples[0])}; end {summarize(samples[1])}"
    if timing:
        stamps.append(clocks[1] & 255)
        gaps = Counter((b-a) & 255 for a,b in zip(stamps, stamps[1:]))
        assert len(stamps) == frames+1 and sum(n*k for n,k in gaps.items()) == ticks
        detail += f" gaps (VBL): {dict(sorted(gaps.items()))}"
    label = ('train ' if train else 'wave4 ' if wave4 else 'dense ' if dense else '') + scene
    print(f"{label:10}  {frames} frames / {ticks} PAL VBL  "
          f"{50 * frames / ticks:.2f} FPS{detail}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("listing", type=Path)
    parser.add_argument("media", type=Path)
    parser.add_argument("--frames", type=int, default=60, choices=range(1, 255), metavar="1..254")
    parser.add_argument("--timing", action="store_true", help="log RTCLOK intervals (extra 10 CPU cycles per iteration)")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--train", action="store_true", help="measure SpawnTrain with all five cars")
    group.add_argument("--wave4", action="store_true", help="measure the real leg 2 wave 4 spawner")
    options = parser.parse_args()
    listing = options.listing.read_text(errors="replace")
    if options.wave4 or options.train:
        for scene in ("fire", "z", "zfire"):
            benchmark(listing, options.media, options.frames, scene, wave4=options.wave4, train=options.train, timing=options.timing)
        return
    for scene in ("idle", "fire", "z", "x"):
        benchmark(listing, options.media, options.frames, scene, timing=options.timing)
    for scene in ("fire", "z", "zfire"):
        benchmark(listing, options.media, options.frames, scene, dense=True, timing=options.timing)


if __name__ == "__main__":
    main()
